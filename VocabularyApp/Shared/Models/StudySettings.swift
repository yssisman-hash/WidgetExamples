import Foundation

/// How often a new word appears in the widget and notifications.
enum WordInterval: Int, Codable, CaseIterable, Identifiable, Sendable {
    case everyHour = 60
    case every3Hours = 180
    case every6Hours = 360
    case daily = 1440

    var id: Int { rawValue }
    var seconds: TimeInterval { TimeInterval(rawValue * 60) }

    var title: String {
        switch self {
        case .everyHour: "Every hour"
        case .every3Hours: "Every 3 hours"
        case .every6Hours: "Every 6 hours"
        case .daily: "Once a day"
        }
    }
}

/// User choices, stored in the App Group so the widget reads the same values.
struct StudySettings: Codable, Equatable, Sendable {
    var level: Level = .a2
    var interval: WordInterval = .every3Hours
    var notificationsEnabled = false
    /// Quiet hours: no notifications before `startHour` or after `endHour` (24h clock).
    var startHour = 9
    var endHour = 21
    var hasCompletedOnboarding = false

    private static let key = "studySettings"

    static func load(from defaults: UserDefaults = AppGroup.defaults) -> StudySettings {
        guard let data = defaults.data(forKey: key),
              let settings = try? JSONDecoder().decode(StudySettings.self, from: data)
        else { return StudySettings() }
        return settings
    }

    func save(to defaults: UserDefaults = AppGroup.defaults) {
        if let data = try? JSONEncoder().encode(self) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
