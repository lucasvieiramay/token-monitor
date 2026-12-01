import SwiftUI
import UsageCore

struct PopoverView: View {
    @Bindable var store: UsageStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if store.isEditingAccounts || store.accounts.isEmpty {
                AccountEditor(store: store)
            } else {
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(store.accounts) { account in
                            AccountCard(account: account, status: store.status(for: account),
                                        isDisplayed: account.id == store.displayedAccount?.id)
                        }
                    }
                }
                .frame(maxHeight: 620)
                .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            footer
        }
        .padding(14)
        .frame(width: 330)
        .onAppear {
            store.launchAtLogin = LaunchAtLogin.isEnabled
            store.refreshIfStale()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Claude Usage").font(.headline)
            Picker("Menu bar", selection: $store.metric) {
                ForEach(Metric.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            if store.accounts.count > 1 {
                Picker("Account", selection: Binding(
                    get: { store.displayedAccount?.id },
                    set: { store.displayedAccountID = $0 })) {
                    ForEach(store.accounts) { Text($0.name).tag(Optional($0.id)) }
                }
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    Text(store.lastRefresh.map { "Updated " + AgeFormatter.describe(since: $0, now: context.date) } ?? "Not updated yet")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    Task { await store.refresh() }
                } label: {
                    if store.isRefreshing { ProgressView().controlSize(.small) }
                    else { Image(systemName: "arrow.clockwise") }
                }
                .buttonStyle(.borderless)
                .help("Refresh now")
                .disabled(store.isRefreshing)
                Button(store.isEditingAccounts ? "Done" : "Accounts") { store.isEditingAccounts.toggle() }
                    .buttonStyle(.borderless)
                    .disabled(store.accounts.isEmpty)
            }
            HStack {
                Toggle("Launch at login", isOn: $store.launchAtLogin)
                    .toggleStyle(.checkbox)
                    .font(.caption)
                    .onChange(of: store.launchAtLogin) { _, value in LaunchAtLogin.set(value) }
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.borderless)
                    .font(.caption)
            }
        }
    }
}

struct AccountCard: View {
    let account: Account
    let status: AccountStatus?
    let isDisplayed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(account.name).font(.subheadline.weight(.semibold))
                if isDisplayed {
                    Image(systemName: "menubar.rectangle").foregroundStyle(.secondary).help("Shown in the menu bar")
                }
                Spacer()
            }
            if let failure = status?.failure {
                Label(failure.message, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let snapshot = status?.snapshot {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    VStack(alignment: .leading, spacing: 8) {
                        UsageRow(title: "5-hour window", window: snapshot.fiveHour, now: context.date)
                        UsageRow(title: "Week", window: snapshot.sevenDay, now: context.date)
                        ForEach(snapshot.perModel) { limit in
                            UsageRow(title: "Week · \(limit.name)", window: limit.window, now: context.date)
                        }
                    }
                }
            } else if status?.failure == nil {
                ProgressView().controlSize(.small)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
    }
}

struct UsageRow: View {
    let title: String
    let window: UsageWindow?
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(title).font(.caption)
                Spacer()
                Text(window.map { "\(Int($0.utilization.rounded()))%" } ?? "–")
                    .font(.caption.monospacedDigit().weight(.semibold))
            }
            UsageBar(percent: window?.utilization ?? 0)
            if let text = ResetFormatter.describe(window?.resetsAt, now: now) {
                Text(text).font(.caption2).foregroundStyle(.secondary)
            }
        }
    }
}

/// Hand-drawn bar: the macOS ProgressView loses its tint when the window is not active.
struct UsageBar: View {
    let percent: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(UsageLevel(percent: percent).color)
                    .frame(width: geo.size.width * min(max(percent, 0), 100) / 100)
            }
        }
        .frame(height: 5)
    }
}
