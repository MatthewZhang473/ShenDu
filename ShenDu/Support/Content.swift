import Foundation

// All the words the app says live here, so the tone is easy to adjust in one place.

struct Quote {
    let text: String
    let source: String?
}

/// The line from the Doctrine of the Mean that the app is named after.
enum Motto {
    static let text = "莫见乎隐，莫显乎微，故君子慎其独也。"
    static let source = "《中庸》 · Be watchful over yourself, most of all when alone."
}

enum Credits {
    /// The pond recording is licensed CC BY 3.0, which asks for this credit to be shown.
    static let sounds = "Breathing sounds: “Pond at dusk” by Glaneur de sons (CC BY 3.0). Ocean and forest recordings are in the public domain. All from Wikimedia Commons."
}

enum Quotes {
    static let all: [Quote] = [
        Quote(text: "莫见乎隐，莫显乎微，故君子慎其独也。\nNothing is more visible than what is hidden. So be watchful, even when alone.",
              source: "中庸 · Doctrine of the Mean"),
        Quote(text: "千里之行，始于足下。\nA journey of a thousand miles begins beneath your feet.",
              source: "道德经 · Dao De Jing"),
        Quote(text: "Who you are when no one is watching is who you are becoming.", source: nil),
        Quote(text: "You don't need a perfect day. You need the next good choice.", source: nil),
        Quote(text: "A slip is a moment, not a verdict. Begin again.", source: nil),
        Quote(text: "Small, quiet, repeated. That is how change happens.", source: nil),
        Quote(text: "Attention is the most valuable thing you own. Spend it on purpose.", source: nil),
    ]

    static func forDay(_ day: Date) -> Quote {
        let index = Calendar.current.ordinality(of: .day, in: .era, for: day) ?? 0
        return all[index % all.count]
    }
}

struct SuggestedHabit: Identifiable, Hashable {
    let name: String
    let symbol: String
    var id: String { name }
}

enum Suggestions {
    static let habits: [SuggestedHabit] = [
        SuggestedHabit(name: "Deep work block", symbol: "target"),
        SuggestedHabit(name: "Exercise", symbol: "figure.run"),
        SuggestedHabit(name: "Read 20 minutes", symbol: "book"),
        SuggestedHabit(name: "Meditate", symbol: "leaf"),
        SuggestedHabit(name: "In bed by 11", symbol: "moon.zzz"),
        SuggestedHabit(name: "No phone in bed", symbol: "iphone.slash"),
        SuggestedHabit(name: "Walk outside", symbol: "figure.walk"),
        SuggestedHabit(name: "Journal", symbol: "pencil.line"),
    ]

    static let symbols = [
        "leaf", "target", "figure.run", "figure.walk", "dumbbell", "book", "pencil.line",
        "moon.zzz", "sunrise", "iphone.slash", "drop", "fork.knife", "heart",
        "brain.head.profile", "music.note",
    ]
}

struct RescueAction: Identifiable, Hashable {
    let title: String
    let symbol: String
    var id: String { title }
}

enum RescueFeeling: String, CaseIterable, Identifiable {
    case tempted, distracted, unmotivated, restless

    var id: String { rawValue }

    var title: String {
        switch self {
        case .tempted: "Tempted"
        case .distracted: "Distracted"
        case .unmotivated: "Unmotivated"
        case .restless: "Restless or stressed"
        }
    }

    var shortTitle: String {
        self == .restless ? "Restless" : title
    }

    var symbol: String {
        switch self {
        case .tempted: "flame"
        case .distracted: "arrow.triangle.branch"
        case .unmotivated: "battery.25percent"
        case .restless: "wind"
        }
    }

    var message: String {
        switch self {
        case .tempted:
            "Urges rise, peak, and pass, usually within about fifteen minutes. You don't have to fight it. Just don't feed it."
        case .distracted:
            "Attention wanders. That's what minds do. Gently bringing it back is the whole practice."
        case .unmotivated:
            "Motivation usually follows action, not the other way round. Start so small it feels almost silly."
        case .restless:
            "That energy is real, and it will settle. Give it somewhere kind to go."
        }
    }

    var actions: [RescueAction] {
        switch self {
        case .tempted: [
            RescueAction(title: "Leave the room and change your surroundings", symbol: "figure.walk"),
            RescueAction(title: "Put your phone in another room for 20 minutes", symbol: "iphone.slash"),
            RescueAction(title: "Splash cold water on your face", symbol: "drop"),
            RescueAction(title: "Do 15 push-ups or squats", symbol: "dumbbell"),
            RescueAction(title: "Message or call someone you trust", symbol: "bubble.left"),
        ]
        case .distracted: [
            RescueAction(title: "Close every tab and app you don't need", symbol: "xmark.square"),
            RescueAction(title: "Write down the one next step, then do only that", symbol: "pencil.line"),
            RescueAction(title: "Set a 10-minute timer and begin", symbol: "timer"),
            RescueAction(title: "Put your phone face-down, out of reach", symbol: "iphone.slash"),
            RescueAction(title: "Stand up, stretch, and drink some water", symbol: "drop"),
        ]
        case .unmotivated: [
            RescueAction(title: "Do just two minutes of the task", symbol: "timer"),
            RescueAction(title: "Shrink the first step until it's easy", symbol: "leaf"),
            RescueAction(title: "Walk outside for five minutes", symbol: "figure.walk"),
            RescueAction(title: "Tidy your desk for a fresh start", symbol: "sparkles"),
            RescueAction(title: "Reread your reasons, slowly", symbol: "heart"),
        ]
        case .restless: [
            RescueAction(title: "Take ten more slow breaths", symbol: "wind"),
            RescueAction(title: "Go for a walk, outdoors if you can", symbol: "figure.walk"),
            RescueAction(title: "Write down everything on your mind", symbol: "pencil.line"),
            RescueAction(title: "Stretch your neck and shoulders", symbol: "figure.cooldown"),
            RescueAction(title: "Make a cup of tea and drink it slowly", symbol: "cup.and.saucer"),
        ]
        }
    }
}

/// Shown faintly in an empty reflection, as a way in. One is picked at random each time.
enum ReflectionPrompts {
    static let all = [
        "What's on your mind?",
        "What did you notice about yourself today?",
        "What would you like to remember about this moment?",
        "What are you avoiding, and what is it protecting you from?",
        "What went better than you expected?",
        "Who were you when no one was watching?",
    ]
}
