import SwiftUI

struct LevelPickerView: View {
    enum Mode { case onboarding, settings }

    let mode: Mode
    @Environment(AppModel.self) private var model
    @State private var selection: Level = .a2

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Level.allCases) { level in
                        Button {
                            selection = level
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(level.title).font(.headline)
                                    Text(level.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                if selection == level {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.tint)
                                }
                            }
                            .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection == level ? .isSelected : [])
                    }
                } footer: {
                    Text("You can change your level any time in Settings.")
                }
            }
            .navigationTitle("Choose your level")
            .safeAreaInset(edge: .bottom) {
                if mode == .onboarding {
                    Button {
                        model.completeOnboarding(level: selection)
                    } label: {
                        Text("Start learning").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .padding()
                }
            }
            .onAppear { selection = model.settings.level }
            .onChange(of: selection) {
                if mode == .settings { model.settings.level = selection }
            }
        }
    }
}

#Preview {
    LevelPickerView(mode: .onboarding).environment(AppModel())
}
