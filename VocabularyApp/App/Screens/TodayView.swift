import SwiftUI

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var showsSettings = false

    var body: some View {
        NavigationStack {
            // Re-evaluates every minute so a new interval shows a new word.
            TimelineView(.everyMinute) { context in
                ScrollView {
                    WordCardView(word: model.currentWord(at: context.date))
                        .padding()
                }
            }
            .navigationTitle("Word of the moment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(model.settings.level.title)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.tint.opacity(0.15), in: .capsule)
                        .accessibilityLabel("Level \(model.settings.level.title)")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") {
                        showsSettings = true
                    }
                }
            }
            .sheet(isPresented: $showsSettings) {
                SettingsView()
            }
        }
    }
}

#Preview {
    TodayView().environment(AppModel())
}
