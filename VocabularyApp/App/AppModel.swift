import Observation
import SwiftUI
import WidgetKit

@MainActor
@Observable
final class AppModel {
    private let store = VocabularyStore.shared
    private let notifications = NotificationScheduler()

    var settings: StudySettings {
        didSet {
            guard settings != oldValue else { return }
            settings.save()
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.dailyWord)
            Task { await notifications.reschedule(settings: settings, store: store) }
        }
    }

    /// A word opened from the widget or a notification. Overrides the current word.
    var openedWord: VocabularyWord?

    init() {
        settings = StudySettings.load()
        NotificationDelegate.shared.onOpenWord = { [weak self] id in
            self?.openWord(id: id)
        }
    }

    func currentWord(at date: Date = .now) -> VocabularyWord {
        openedWord ?? store.word(for: date, level: settings.level, interval: settings.interval)
    }

    /// Call when the app becomes active: tops up the pending notification queue.
    func refresh() async {
        await notifications.reschedule(settings: settings, store: store)
    }

    func openWord(id: String) {
        openedWord = store.word(id: id)
    }

    func completeOnboarding(level: Level) {
        settings.level = level
        settings.hasCompletedOnboarding = true
    }

    func setNotificationsEnabled(_ enabled: Bool) async {
        if enabled {
            settings.notificationsEnabled = await notifications.requestAuthorization()
        } else {
            settings.notificationsEnabled = false
        }
    }
}
