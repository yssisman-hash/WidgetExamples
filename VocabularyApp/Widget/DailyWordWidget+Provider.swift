import WidgetKit

extension DailyWordWidget {
    struct Provider: AppIntentTimelineProvider {
        private let store = VocabularyStore.shared
        /// Entries per timeline. WidgetKit asks for a new timeline after the last one.
        private let entryCount = 12

        func placeholder(in context: Context) -> Entry {
            .placeholder
        }

        func snapshot(for configuration: DailyWordConfigurationIntent, in context: Context) async -> Entry {
            if context.isPreview { return .placeholder }
            let settings = StudySettings.load()
            let level = configuration.level ?? settings.level
            return Entry(date: .now, word: store.word(for: .now, level: level, interval: settings.interval))
        }

        func timeline(for configuration: DailyWordConfigurationIntent, in context: Context) async -> Timeline<Entry> {
            // Settings live in the App Group (see Shared/AppGroup.swift).
            let settings = StudySettings.load()
            let level = configuration.level ?? settings.level
            let interval = settings.interval
            let firstSlot = store.slotStart(for: .now, interval: interval)

            let entries = (0..<entryCount).map { index in
                let slotDate = firstSlot.addingTimeInterval(Double(index) * interval.seconds)
                // The first entry is "now" so the widget doesn't show a past date.
                let entryDate = index == 0 ? Date.now : slotDate
                return Entry(date: entryDate,
                             word: store.word(for: slotDate, level: level, interval: interval))
            }
            return Timeline(entries: entries, policy: .atEnd)
        }
    }
}
