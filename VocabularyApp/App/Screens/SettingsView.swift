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
