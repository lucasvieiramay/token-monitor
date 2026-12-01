import AppKit
import SwiftUI
import UsageCore

/// `TokenMonitor --demo`: fake accounts and numbers, with the popover and the menu bar
/// label shown in regular windows. Used to take the README screenshots without real data.
enum Demo {
    static let isEnabled = CommandLine.arguments.contains("--demo")

    private static let acme = Account(name: "Acme", configDir: "~/.claude-acme")
    private static let freela = Account(name: "Freelance", configDir: "~/.claude-freelance")
    private static let estudos = Account(name: "Research", configDir: "~/.claude-research")

    @MainActor
    static func makeStore() -> UsageStore {
        let suite = "local.tokenmonitor.demo"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        defaults.set(try? JSONEncoder().encode([acme, freela, estudos]), forKey: "accounts")
        defaults.set(acme.id.uuidString, forKey: "displayedAccountID")
        defaults.set("fiveHour", forKey: "metric")
        return UsageStore(fetcher: UsageFetcher(reader: Reader(), client: Client()), defaults: defaults)
    }

    @MainActor
    static func showWindows(store: UsageStore) {
        NSApp.setActivationPolicy(.regular)
        show(PopoverView(store: store), title: "Token Monitor Demo Popover", at: NSPoint(x: 200, y: 200))
        let label = MenuBarLabel(store: store)
            .font(.system(size: 13))
            .fixedSize()
            .padding(.horizontal, 10)
            .frame(height: 24)
        show(label, title: "Token Monitor Demo Label", at: NSPoint(x: 600, y: 600))
        NSApp.activate(ignoringOtherApps: true)
    }

    @MainActor
    private static func show(_ view: some View, title: String, at origin: NSPoint) {
        let hosting = NSHostingView(rootView: view)
        hosting.safeAreaRegions = []
        let window = NSWindow(contentRect: NSRect(origin: origin, size: hosting.fittingSize),
                              styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        window.title = title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        for button in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] {
            window.standardWindowButton(button)?.isHidden = true
        }
        let effect = NSVisualEffectView()
        effect.material = .popover
        effect.state = .active
        hosting.translatesAutoresizingMaskIntoConstraints = false
        effect.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.leadingAnchor.constraint(equalTo: effect.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: effect.trailingAnchor),
            hosting.topAnchor.constraint(equalTo: effect.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: effect.bottomAnchor),
        ])
        window.contentView = effect
        window.makeKeyAndOrderFront(nil)
    }

    private struct Reader: CredentialReading {
        func readCredential(service: String) async throws -> OAuthCredential {
            if service == Demo.estudos.keychainService {
                return OAuthCredential(accessToken: service, expiresAt: Date(timeIntervalSinceNow: -60))
            }
            return OAuthCredential(accessToken: service, expiresAt: nil)
        }
    }

    private struct Client: UsageFetching {
        func fetchUsage(accessToken: String) async throws -> UsageSnapshot {
            func w(_ p: Double, _ minutes: Double) -> UsageWindow {
                UsageWindow(utilization: p, resetsAt: Date(timeIntervalSinceNow: minutes * 60))
            }
            let days = 24.0 * 60
            if accessToken == Demo.acme.keychainService {
                return UsageSnapshot(fiveHour: w(84, 133), sevenDay: w(63, 3 * days + 250),
                                     perModel: [ModelLimit(name: "Opus", window: w(41, 3 * days + 250)),
                                                ModelLimit(name: "Sonnet", window: w(12, 3 * days + 250))],
                                     fetchedAt: Date())
            }
            return UsageSnapshot(fiveHour: w(23, 38), sevenDay: w(96, 20 * 60), perModel: [], fetchedAt: Date())
        }
    }
}
