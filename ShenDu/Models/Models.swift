import Foundation
import SwiftData

// MARK: - Habits

@Model
final class Habit {
    var name: String = ""
    var symbol: String = "leaf"
    var createdAt: Date = Date.now
    var sortOrder: Int = 0
    @Relationship(deleteRule: .cascade, inverse: \HabitCompletion.habit)
    var completions: [HabitCompletion]? = []

    init(name: String, symbol: String, sortOrder: Int) {
        self.name = name
        self.symbol = symbol
        self.sortOrder = sortOrder
    }

    func isDone(on day: Date) -> Bool {
        let day = day.startOfDay
        return (completions ?? []).contains { $0.day == day }
    }

    func toggle(on day: Date, in context: ModelContext) {
        let day = day.startOfDay
        if let existing = (completions ?? []).first(where: { $0.day == day }) {
            completions?.removeAll { $0 === existing }
            context.delete(existing)
        } else {
            let completion = HabitCompletion(day: day)
            context.insert(completion)
            completion.habit = self
        }
        try? context.save()
    }
}

/// One record per habit per day it was completed.
@Model
final class HabitCompletion {
    var day: Date = Date.now
    var habit: Habit?

    init(day: Date) {
        self.day = day
    }
}

// MARK: - Check-ins

enum CheckInKind: String, Codable, Identifiable, CaseIterable {
    case morning, afternoon

    var id: String { rawValue }

    var title: String {
        switch self {
        case .morning: "Morning check-in"
        case .afternoon: "Afternoon check-in"
        }
    }

    var symbol: String {
        switch self {
        case .morning: "sunrise"
        case .afternoon: "sun.haze"
        }
    }

    var invitation: String {
        switch self {
        case .morning: "Set an intention for today"
        case .afternoon: "Pause and see how the day is going"
        }
    }
}

@Model
final class CheckIn {
    var day: Date = Date.now
    var kindRaw: String = CheckInKind.morning.rawValue
    var createdAt: Date = Date.now
    /// 1 (rough) ... 5 (great)
    var mood: Int = 3
    /// Morning: the intention. Afternoon: something that went well.
    var primaryText: String = ""
    /// Morning: the "if I get pulled off course" plan. Afternoon: one small next step.
    var secondaryText: String = ""

    var kind: CheckInKind { CheckInKind(rawValue: kindRaw) ?? .morning }

    init(day: Date, kind: CheckInKind) {
        self.day = day
        self.kindRaw = kind.rawValue
    }
}

// MARK: - Rescue

@Model
final class RescueSession {
    var date: Date = Date.now
    var feelingRaw: String = ""
    var action: String = ""
    var finishedBreathing: Bool = false

    init(feeling: RescueFeeling, action: String, finishedBreathing: Bool) {
        self.feelingRaw = feeling.rawValue
        self.action = action
        self.finishedBreathing = finishedBreathing
    }
}

// MARK: - Reflections

/// A thought written down whenever it comes. Not tied to a day or a schedule.
@Model
final class Reflection {
    var title: String = ""
    var text: String = ""
    /// Comma-separated, already tidied (see `keywords(from:)`).
    var keywords: String = ""
    /// Pinned reflections stay at the top of the Reflect tab.
    var isPinned: Bool = false
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    var folder: ReflectionFolder?

    init(text: String) {
        self.text = text
    }

    var keywordList: [String] { Self.keywords(from: keywords) }

    /// Splits what was typed into clean keywords: commas (Western or Chinese) separate them,
    /// a leading # is dropped, and repeats are removed.
    static func keywords(from typed: String) -> [String] {
        var seen = Set<String>()
        return typed
            .split(whereSeparator: { ",，、;；\n".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "#")) }
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }

    func matches(_ query: String) -> Bool {
        [title, text, keywords, folder?.path ?? ""].contains { $0.localizedCaseInsensitiveContains(query) }
    }
}

/// A folder for reflections. Folders go two levels deep: a top-level folder can hold
/// folders, and those hold only reflections.
@Model
final class ReflectionFolder {
    var name: String = ""
    var createdAt: Date = Date.now
    var parent: ReflectionFolder?
    @Relationship(deleteRule: .cascade, inverse: \ReflectionFolder.parent)
    var subfolders: [ReflectionFolder]? = []
    @Relationship(deleteRule: .nullify, inverse: \Reflection.folder)
    var reflections: [Reflection]? = []

    init(name: String, parent: ReflectionFolder?) {
        self.name = name
        self.parent = parent
    }

    /// "Work › Meetings" for a folder inside another, otherwise just the name.
    var path: String { parent.map { "\($0.name) › \(name)" } ?? name }

    var sortedSubfolders: [ReflectionFolder] {
        (subfolders ?? []).sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    /// Reflections here and in the folders inside.
    var totalCount: Int {
        (reflections ?? []).count + (subfolders ?? []).reduce(0) { $0 + ($1.reflections ?? []).count }
    }

    /// Removes the folder and the folders inside it. Their reflections are kept, unfiled.
    func delete(from context: ModelContext) {
        for folder in [self] + (subfolders ?? []) {
            for reflection in folder.reflections ?? [] { reflection.folder = nil }
        }
        context.delete(self)
    }
}

// MARK: - Profile

/// Personal text that should follow the user between devices.
@Model
final class Profile {
    var reasons: String = ""
    var updatedAt: Date = Date.now

    init() {}
}

// MARK: - Reminders

@Model
final class Reminder {
    var uid: String = UUID().uuidString
    var title: String = ""
    var message: String = ""
    var hour: Int = 8
    var minute: Int = 0
    var isEnabled: Bool = true
    /// Built-in reminders (the two check-ins) can't be deleted or renamed.
    var isBuiltIn: Bool = false
    var sortOrder: Int = 0

    init(uid: String = UUID().uuidString, title: String, message: String, hour: Int, minute: Int, isBuiltIn: Bool, sortOrder: Int) {
        self.uid = uid
        self.title = title
        self.message = message
        self.hour = hour
        self.minute = minute
        self.isBuiltIn = isBuiltIn
        self.sortOrder = sortOrder
    }

    /// Changes whenever something that affects scheduling changes.
    var signature: String { "\(uid)|\(title)|\(hour)|\(minute)|\(isEnabled)" }

    static func builtIns() -> [Reminder] {
        [
            Reminder(uid: "checkin.morning", title: "Good morning",
                     message: "Take a minute to set your intention for today.",
                     hour: 8, minute: 0, isBuiltIn: true, sortOrder: 0),
            Reminder(uid: "checkin.afternoon", title: "Afternoon check-in",
                     message: "Pause and see how the day is going.",
                     hour: 16, minute: 30, isBuiltIn: true, sortOrder: 1),
        ]
    }

    var snapshot: ReminderSnapshot {
        ReminderSnapshot(
            uid: uid,
            title: title.isEmpty ? "Reminder" : title,
            message: message.isEmpty ? "A gentle nudge from 慎独." : message,
            hour: hour, minute: minute, isEnabled: isEnabled)
    }
}

/// A plain value copy of a reminder that is safe to hand to background work.
struct ReminderSnapshot: Sendable {
    let uid: String
    let title: String
    let message: String
    let hour: Int
    let minute: Int
    let isEnabled: Bool
}
