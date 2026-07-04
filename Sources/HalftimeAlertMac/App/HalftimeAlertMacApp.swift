import SwiftUI

@main
struct HalftimeAlertMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = MatchMonitorStore(notifier: DesktopNotifier())

    var body: some Scene {
        WindowGroup("Halftime Alerts", id: "main") {
            ContentView(store: store)
                .frame(minWidth: 980, minHeight: 620)
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("检查半场提醒") {
                    Task {
                        await store.checkAllMatches()
                    }
                }
                .keyboardShortcut("r", modifiers: [.command])
            }
        }

        Settings {
            SettingsView()
                .frame(width: 430)
                .padding(20)
        }
    }
}
