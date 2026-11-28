import UserNotifications

/// Schedules local notifications for the upcoming word slots.
///
/// iOS keeps at most 64 pending notifications per app, so we schedule the next
/// batch and top it up every time the app is opened or settings change.
struct NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    private let maxPending = 60

    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    func reschedule(settings: StudySettings, store: VocabularyStore, from now: Date = .now) async {
        center.removeAllPendingNotificationRequests()
        guard settings.notificationsEnabled else { return }

        let calendar = Calendar.current
        var fireDate = store.slotStart(for: now, interval: settings.interval)
        var scheduled = 0
        var guardCounter = 0

        while scheduled < maxPending, guardCounter < 2_000 {
            guardCounter += 1
            fireDate = fireDate.addingTimeInterval(settings.interval.seconds)
            let hour = calendar.component(.hour, from: fireDate)
            guard hour >= settings.startHour, hour <= settings.endHour else { continue }

            let word = store.word(for: fireDate, level: settings.level, interval: settings.interval)
            let content = UNMutableNotificationContent()
            content.title = [word.word, word.ipaInParentheses].compactMap { $0 }.joined(separator: " ")
            content.body = word.definition ?? word.meaningTR ?? ""
            content.sound = .default
            content.userInfo = ["wordID": word.id]

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: "word-\(Int(fireDate.timeIntervalSince1970))",
                                                content: content, trigger: trigger)
            try? await center.add(request)
            scheduled += 1
        }
    }
}

/// Routes a notification tap to the matching word card.
final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    static let shared = NotificationDelegate()

    var onOpenWord: (@MainActor (String) -> Void)?

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        guard let id = response.notification.request.content.userInfo["wordID"] as? String else { return }
        await MainActor.run { onOpenWord?(id) }
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
