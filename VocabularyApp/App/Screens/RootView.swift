import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if model.settings.hasCompletedOnboarding {
            TodayView()
        } else {
            LevelPickerView(mode: .onboarding)
        }
    }
}
