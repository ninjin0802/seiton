import SeitonCore
import SwiftUI

@main
struct SeitonApp: App {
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
