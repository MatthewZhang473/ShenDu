import Foundation
import UserNotifications

/// Schedules the daily reminders as local notifications (no server involved).
enum NotificationManager {
    private static let foregroundDelegate = ForegroundDelegate()

    /// `ShenDu/Sounds/reminder.wav`. iOS plays its own default sound if the file is missing.
    private static let sound = UNNotificationSound(named: UNNotificationSoundName("reminder.wav"))

    static func configure() {
        UNUserNotificationCenter.current().delegate = foregroundDelegate
    }

    static func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    /// Replaces everything scheduled with the given reminders.
    /// Asks for permission the first time there is something to schedule.
    static func sync(_ reminders: [ReminderSnapshot]) async {
        let center = UNUserNotificationCenter.current()
        let enabled = reminders.filter(\.isEnabled)

        if !enabled.isEmpty, await authorizationStatus() == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .sound])
        }

        center.removeAllPendingNotificationRequests()
        for reminder in enabled {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.message
            content.sound = sound

            var time = DateComponents()
            time.hour = reminder.hour
            time.minute = reminder.minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: time, repeats: true)

            try? await center.add(UNNotificationRequest(identifier: reminder.uid, content: content, trigger: trigger))
        }
    }
}

/// Lets reminders appear as banners even while the app is open.
private final class ForegroundDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}
