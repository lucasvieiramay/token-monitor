import SwiftUI
import UsageCore

@main
struct TokenMonitorApp: App {
    // Sem @State: no SDK do macOS 27 ele é uma macro (SwiftUIMacros), que só vem com o Xcode.
    // O App é criado uma única vez, e o UsageStore é @Observable, então `let` basta.
    private let store = UsageStore()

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
