import Foundation
import SwiftData

/// Merges records that mean the same thing.
///
/// With iCloud sync, two devices can each create "the same" item before they have heard from each
/// other (for example both running onboarding). This folds those twins together so nothing shows twice.
enum DataCleanup {
    static func mergeDuplicates(in context: ModelContext) {
        // Habits with the same name: keep the oldest and move the others' history onto it.
        let habits = (try? context.fetch(FetchDescriptor<Habit>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        var keptHabits: [String: Habit] = [:]
        for habit in habits {
            let key = habit.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty else { continue }
            if let kept = keptHabits[key] {
                for completion in habit.completions ?? [] { completion.habit = kept }
                habit.completions = []
                context.delete(habit)
            } else {
                keptHabits[key] = habit
            }
        }

        // The same habit ticked twice for one day.
        struct CompletionKey: Hashable { let habit: PersistentIdentifier; let day: Date }
        var seenCompletions = Set<CompletionKey>()
        for completion in (try? context.fetch(FetchDescriptor<HabitCompletion>())) ?? [] {
            guard let habit = completion.habit else { continue }
            if !seenCompletions.insert(CompletionKey(habit: habit.persistentModelID, day: completion.day)).inserted {
                context.delete(completion)
            }
        }

        // Two check-ins of the same kind on one day: keep the most recent.
        struct CheckInKey: Hashable { let day: Date; let kind: String }
        var seenCheckIns = Set<CheckInKey>()
        let checkIns = (try? context.fetch(FetchDescriptor<CheckIn>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)]))) ?? []
        for checkIn in checkIns where !seenCheckIns.insert(CheckInKey(day: checkIn.day, kind: checkIn.kindRaw)).inserted {
            context.delete(checkIn)
        }

        // Reminders sharing an identifier (the two built-in ones use fixed identifiers).
        var seenReminders = Set<String>()
        let reminders = (try? context.fetch(FetchDescriptor<Reminder>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        for reminder in reminders where !seenReminders.insert(reminder.uid).inserted {
            context.delete(reminder)
        }

        // Only one profile: keep the most recently edited.
        let profiles = (try? context.fetch(FetchDescriptor<Profile>(sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]))) ?? []
        profiles.dropFirst().forEach(context.delete)

        if context.hasChanges { try? context.save() }
    }
}
