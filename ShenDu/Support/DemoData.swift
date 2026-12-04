#if DEBUG
import Foundation
import SwiftData

/// Sample data for trying the app out in the simulator. Never compiled into release builds.
/// Enable by launching with the arguments: -hasOnboarded YES -seedDemo YES
enum DemoData {
    static func seedIfRequested(in context: ModelContext) {
        guard UserDefaults.standard.bool(forKey: "seedDemo") else { return }
        let existing = (try? context.fetchCount(FetchDescriptor<Habit>())) ?? 0
        guard existing == 0 else { return }

        let today = Date.now.startOfDay
        let habits = Array(Suggestions.habits.prefix(4)).enumerated().map { index, suggestion in
            let habit = Habit(name: suggestion.name, symbol: suggestion.symbol, sortOrder: index)
            habit.createdAt = today.adding(days: -40)
            context.insert(habit)
            return habit
        }

        for offset in 0..<33 {
            let day = today.adding(days: -offset)
            for (index, habit) in habits.enumerated() where (offset * 7 + index * 3) % 5 < 3 && !(offset == 0 && index > 1) {
                let completion = HabitCompletion(day: day)
                context.insert(completion)
                completion.habit = habit
            }
        }

        let morning = CheckIn(day: today, kind: .morning)
        morning.mood = 4
        morning.primaryText = "Finish the draft before lunch, phone in the other room."
        morning.secondaryText = "Close the laptop and walk around the block."
        context.insert(morning)

        let yesterday = CheckIn(day: today.adding(days: -1), kind: .afternoon)
        yesterday.createdAt = Date.now.addingTimeInterval(-80_000)
        yesterday.mood = 3
        yesterday.primaryText = "Got through the hardest task first."
        yesterday.secondaryText = "Read for twenty minutes before bed."
        context.insert(yesterday)

        context.insert(RescueSession(feeling: .tempted, action: "Leave the room and change your surroundings", finishedBreathing: true))
        context.insert(RescueSession(feeling: .distracted, action: "Set a 10-minute timer and begin", finishedBreathing: true))

        Reminder.builtIns().forEach(context.insert)

        if UserDefaults.standard.bool(forKey: "seedDuplicates") {
            // Imitates a second device having created the same things, to exercise DataCleanup.
            let twin = Habit(name: "exercise ", symbol: "figure.run", sortOrder: 9)
            context.insert(twin)
            for day in [today, today.adding(days: -1)] {
                let completion = HabitCompletion(day: day)
                context.insert(completion)
                completion.habit = twin
            }
            let older = CheckIn(day: today, kind: .morning)
            older.createdAt = Date.now.addingTimeInterval(-3600)
            older.primaryText = "Older duplicate that should be removed."
            context.insert(older)
            Reminder.builtIns().forEach(context.insert)
        }
        try? context.save()
    }
}
#endif
