import Foundation

/// Shared constants used by both the app and the widget extension.
/// Change `identifier` to your own App Group (and update both .entitlements files).
enum AppGroup {
    static let identifier = "group.com.example.vocabulary"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}

enum WidgetKind {
    static let dailyWord = "DailyWordWidget"
}

enum DeepLink {
    static let scheme = "vocabulary"

    /// vocabulary://word/<id>
    static func url(forWordID id: String) -> URL {
        URL(string: "\(scheme)://word/\(id)")!
    }

    static func wordID(from url: URL) -> String? {
        guard url.scheme == scheme, url.host == "word" else { return nil }
        return url.pathComponents.dropFirst().first
    }
}
