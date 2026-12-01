import Foundation
import Observation
import UsageCore

enum Metric: String, CaseIterable, Identifiable {
    case fiveHour, sevenDay
    var id: String { rawValue }
    var label: String { self == .fiveHour ? "5h" : "Semana" }
}

@MainActor
@Observable
final class UsageStore {
    static let refreshInterval: TimeInterval = 300
    static let staleAfter: TimeInterval = 60

    var accounts: [Account] { didSet { save() } }
    var displayedAccountID: UUID? { didSet { save() } }
    var metric: Metric { didSet { save() } }
    private(set) var statuses: [UUID: AccountStatus] = [:]
    private(set) var lastRefresh: Date?
    private(set) var isRefreshing = false
    var draftName = ""
    var draftDir = ""
    // Estado de UI do popover (fica aqui porque @State exige o Xcode no SDK do macOS 27).
    var isEditingAccounts = false
    var launchAtLogin = LaunchAtLogin.isEnabled

    @ObservationIgnored private var retryAfter: [UUID: Date] = [:]
    @ObservationIgnored private let fetcher: UsageFetcher
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var loop: Task<Void, Never>?

    init(fetcher: UsageFetcher = .live, defaults: UserDefaults = .standard) {
        self.fetcher = fetcher
        self.defaults = defaults
        self.accounts = (defaults.data(forKey: Keys.accounts)).flatMap { try? JSONDecoder().decode([Account].self, from: $0) } ?? []
        self.displayedAccountID = defaults.string(forKey: Keys.displayed).flatMap(UUID.init)
        self.metric = defaults.string(forKey: Keys.metric).flatMap(Metric.init) ?? .fiveHour
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                try? await Task.sleep(for: .seconds(Self.refreshInterval))
            }
        }
    }

    var displayedAccount: Account? {
        accounts.first { $0.id == displayedAccountID } ?? accounts.first
    }

    var menuBarPercent: Double? {
        guard let account = displayedAccount, let snap = statuses[account.id]?.snapshot else { return nil }
        return (metric == .fiveHour ? snap.fiveHour : snap.sevenDay)?.utilization
    }

    func status(for account: Account) -> AccountStatus? { statuses[account.id] }

    func refreshIfStale() {
        guard lastRefresh.map({ Date().timeIntervalSince($0) > Self.staleAfter }) ?? true else { return }
        Task { await refresh() }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false; lastRefresh = Date() }

        let now = Date()
        let targets = accounts.filter { (retryAfter[$0.id] ?? .distantPast) <= now }
        let fetcher = self.fetcher
        let results = await withTaskGroup(of: (UUID, Result<UsageSnapshot, AccountFailure>).self) { group in
            for account in targets {
                group.addTask { (account.id, await fetcher.fetch(account: account, now: now)) }
            }
            var collected: [(UUID, Result<UsageSnapshot, AccountFailure>)] = []
            for await item in group { collected.append(item) }
            return collected
        }

        for (id, result) in results where accounts.contains(where: { $0.id == id }) {
            statuses[id] = (statuses[id] ?? AccountStatus()).applying(result)
            if case .failure(.rateLimited(let until)) = result { retryAfter[id] = until }
            else { retryAfter[id] = nil }
        }
    }

    // MARK: - Contas

    var canAddDraft: Bool {
        !draftName.trimmingCharacters(in: .whitespaces).isEmpty && !draftDir.trimmingCharacters(in: .whitespaces).isEmpty
    }

    func addDraftAccount() {
        guard canAddDraft else { return }
        accounts.append(Account(name: draftName.trimmingCharacters(in: .whitespaces), configDir: draftDir))
        draftName = ""
        draftDir = ""
        Task { await refresh() }
    }

    func rename(_ id: UUID, to name: String) {
        guard let i = accounts.firstIndex(where: { $0.id == id }) else { return }
        accounts[i].name = name
    }

    func remove(_ id: UUID) {
        accounts.removeAll { $0.id == id }
        statuses[id] = nil
        retryAfter[id] = nil
        if displayedAccountID == id { displayedAccountID = nil }
    }

    func move(_ id: UUID, by offset: Int) {
        guard let i = accounts.firstIndex(where: { $0.id == id }) else { return }
        let j = i + offset
        guard accounts.indices.contains(j) else { return }
        accounts.swapAt(i, j)
    }

    // MARK: - Persistência

    private enum Keys {
        static let accounts = "accounts"
        static let displayed = "displayedAccountID"
        static let metric = "metric"
    }

    private func save() {
        defaults.set(try? JSONEncoder().encode(accounts), forKey: Keys.accounts)
        defaults.set(displayedAccountID?.uuidString, forKey: Keys.displayed)
        defaults.set(metric.rawValue, forKey: Keys.metric)
    }
}
