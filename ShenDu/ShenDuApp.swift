import SwiftUI
import SwiftData

@main
struct ShenDuApp: App {
    init() {
        NotificationManager.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .tint(Theme.accent)
                // Light appearance only for now; remove this line to follow the system setting.
                .preferredColorScheme(.light)
        }
        // All data is stored on-device with SwiftData.
        .modelContainer(for: [Habit.self, HabitCompletion.self, CheckIn.self, RescueSession.self, Reminder.self, Profile.self, Reflection.self, ReflectionFolder.self])
    }
}
