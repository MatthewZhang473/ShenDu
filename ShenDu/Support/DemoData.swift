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

        let work = ReflectionFolder(name: "Work", parent: nil)
        let myself = ReflectionFolder(name: "Myself", parent: nil)
        let evenings = ReflectionFolder(name: "Evenings", parent: myself)
        [work, myself, evenings].forEach(context.insert)

        let reflections: [(hoursAgo: Double, pinned: Bool, folder: ReflectionFolder?, title: String, keywords: String, text: String)] = [
            (3, false, work, "The reward I never agreed to", "phone, focus",
             "Noticed that the urge to check my phone is strongest right after I finish something hard."),
            (30, false, nil, "", "",
             "Skipped the run and felt flat all day. Not guilt, just flat. Worth remembering the next time it feels optional."),
            (24 * 9, false, evenings, "Decide before dinner", "evenings, planning",
             "The evenings go well when I decide before dinner what the evening is for."),
            (24 * 48, true, myself, "What the test really is", "boredom, values",
             "Being alone is not the test. Being bored is. When I am bored and unobserved, that is when I find out what I actually value."),
            (24 * 75, false, nil, "", "trust",
             "Started this to stop wasting time. I think what I really want is to trust myself again."),
        ]
        for item in reflections {
            let reflection = Reflection(text: item.text)
            reflection.title = item.title
            reflection.keywords = item.keywords
            reflection.createdAt = Date.now.addingTimeInterval(-item.hoursAgo * 3_600)
            reflection.updatedAt = reflection.createdAt
            reflection.isPinned = item.pinned
            context.insert(reflection)
            reflection.folder = item.folder
        }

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
