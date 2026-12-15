import SeitonCore
import SwiftUI

/// Quits when the last window closes; otherwise a relaunch only re-activates a windowless process.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct SeitonApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    // App is initialised once per process, so a plain stored model is enough.
    private let model: AppModel = {
        let desktop = ProcessInfo.processInfo.environment["SEITON_DESKTOP"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        return AppModel(desktop: desktop, extractor: SystemTextExtractor(),
                        dictionaryStore: DictionaryStore(), logStore: MoveLogStore())
    }()

    var body: some Scene {
        WindowGroup("Seiton") {
            ContentView(model: model)
        }
        .defaultSize(width: 860, height: 540)
        Settings {
            DictionarySettingsView(model: model)
        }
    }
}
