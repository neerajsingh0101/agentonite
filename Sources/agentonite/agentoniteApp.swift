import SwiftUI
import AppKit

/// Without a real .app bundle (e.g. plain `swift run`), macOS launches the
/// process as an accessory and never shows the window. Forcing a regular
/// activation policy and activating brings the UI to the foreground.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct agentoniteApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var config: AppConfig? = ConfigStore.load()
    @StateObject private var updater = UpdaterController()

    var body: some Scene {
        WindowGroup("agentonite") {
            if let config {
                ContentView(config: config)
            } else {
                OnboardingView { newConfig in
                    config = newConfig
                }
            }
        }
        .defaultSize(width: 940, height: 640)
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates...") {
                    updater.checkForUpdates()
                }
            }
        }
    }
}
