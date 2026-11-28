import SwiftUI

@main
struct VocabularyApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .onOpenURL { url in
                    // Widget taps and notification taps land here.
                    if let id = DeepLink.wordID(from: url) {
                        model.openWord(id: id)
                    }
                }
                .onChange(of: scenePhase) {
                    if scenePhase == .active {
                        Task { await model.refresh() }
                    }
                }
        }
    }
}
