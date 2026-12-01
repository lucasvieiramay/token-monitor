import SwiftUI
import UsageCore

@main
struct TokenMonitorApp: App {
    // No @State: in the macOS 27 SDK it is a macro (SwiftUIMacros) that only ships with Xcode.
    // The App is created once and UsageStore is @Observable, so a `let` is enough.
    private let store: UsageStore

    init() {
        if Demo.isEnabled {
            let store = Demo.makeStore()
            self.store = store
            DispatchQueue.main.async { Demo.showWindows(store: store) }
        } else {
            store = UsageStore()
        }
    }

    var body: some Scene {
        MenuBarExtra {
            PopoverView(store: store)
        } label: {
            MenuBarLabel(store: store)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    let store: UsageStore

    var body: some View {
        let percent = store.menuBarPercent
        HStack(spacing: 4) {
            Image(nsImage: RingImage.make(percent: percent))
            Text(percent.map { "\(Int($0.rounded()))%" } ?? "–")
        }
    }
}
