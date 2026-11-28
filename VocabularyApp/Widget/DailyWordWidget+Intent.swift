import AppIntents
import WidgetKit

/// "Edit Widget" options. Leaving Level empty follows the level chosen in the app.
struct DailyWordConfigurationIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Word of the moment"
    static let description = IntentDescription("Shows a new English word at your chosen interval.")

    @Parameter(title: "Level", description: "Leave empty to use the level you picked in the app.")
    var level: Level?

    init() {}

    init(level: Level?) {
        self.level = level
    }
}
