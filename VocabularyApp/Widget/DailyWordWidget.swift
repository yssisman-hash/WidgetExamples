import SwiftUI
import WidgetKit

// Pattern from WidgetExamples/Widgets/IntentWidget: AppIntentConfiguration +
// AppIntentTimelineProvider, split into +Intent (DailyWordConfigurationIntent) / +Provider / +Entry / +EntryView.
struct DailyWordWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: WidgetKind.dailyWord,
            intent: DailyWordConfigurationIntent.self,
            provider: Provider()
        ) { entry in
            EntryView(entry: entry)
        }
        .configurationDisplayName("Word of the moment")
        .description("Learn a new English word at the interval you choose in the app.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

#Preview(as: .systemMedium) {
    DailyWordWidget()
} timeline: {
    DailyWordWidget.Entry.placeholder
}

#Preview(as: .systemSmall) {
    DailyWordWidget()
} timeline: {
    DailyWordWidget.Entry.placeholder
}
