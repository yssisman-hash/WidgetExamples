import WidgetKit

extension DailyWordWidget {
    struct Entry: TimelineEntry {
        let date: Date
        let word: VocabularyWord
    }
}

extension DailyWordWidget.Entry {
    static var placeholder: Self {
        .init(date: .now, word: .sample)
    }
}
