import SwiftUI

@main
struct UsageWidgetApp: App {
    var body: some Scene {
        MenuBarExtra("Claude", systemImage: "circle") { Text("…") }
    }
}
