import SwiftUI

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            Form {
                Section("Level") {
                    Picker("Level", selection: $model.settings.level) {
                        ForEach(Level.allCases) { level in
                            Text("\(level.title) · \(level.subtitle)").tag(level)
                        }
                    }
                }

                Section {
                    Picker("New word", selection: $model.settings.interval) {
                        ForEach(WordInterval.allCases) { interval in
                            Text(interval.title).tag(interval)
                        }
                    }
                } header: {
                    Text("Widget and notifications")
                } footer: {
                    Text("The widget may update a little later than this. iOS decides the exact time to save battery.")
                }

                Section {
                    Toggle("Notifications", isOn: Binding(
                        get: { model.settings.notificationsEnabled },
                        set: { newValue in Task { await model.setNotificationsEnabled(newValue) } }
                    ))
                    if model.settings.notificationsEnabled {
                        Stepper("From \(model.settings.startHour):00",
                                value: $model.settings.startHour, in: 0...model.settings.endHour - 1)
                        Stepper("Until \(model.settings.endHour):00",
                                value: $model.settings.endHour, in: model.settings.startHour + 1...23)
                    }
                } footer: {
                    Text("You'll only get word notifications between these hours.")
                }

                Section("About the word data") {
                    // Required attribution: Open English WordNet is CC BY 4.0 and
                    // derived from Princeton WordNet. See Tools/data/SOURCES.md.
                    Text("Definitions, examples and pronunciations are partly based on Open English WordNet (CC BY 4.0) by the Open English WordNet team, which is derived from Princeton WordNet (© Princeton University).")
                        .font(.footnote)
                    Link("Open English WordNet",
                         destination: URL(string: "https://en-word.net")!)
                    Link("CC BY 4.0 license",
                         destination: URL(string: "https://creativecommons.org/licenses/by/4.0/")!)
                    Link("WordNet license",
                         destination: URL(string: "https://wordnet.princeton.edu/license-and-commercial-use")!)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView().environment(AppModel())
}
