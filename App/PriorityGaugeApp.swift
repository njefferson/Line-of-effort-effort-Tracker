import SwiftUI

@main
struct PriorityGaugeApp: App {
    @StateObject private var store = Store.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .preferredColorScheme(.dark)   // presets assume a dark field (R13)
                .onChange(of: scenePhase) { _, phase in
                    // Pick up changes the widget made while we were backgrounded (R25).
                    if phase == .active { store.reload() }
                }
        }
    }
}
