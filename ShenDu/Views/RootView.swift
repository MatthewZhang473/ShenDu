import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false

    @Environment(\.modelContext) private var context
    /// 0 Today, 1 Rescue, 2 Progress, 3 Settings. The launch argument "-startTab 2" opens a specific tab.
    @State private var tab = UserDefaults.standard.integer(forKey: "startTab")

    var body: some View {
        if hasOnboarded {
            TabView(selection: $tab) {
                Tab("Today", systemImage: "sun.horizon", value: 0) { TodayView() }
                Tab("Rescue", systemImage: "lifepreserver", value: 1) { RescueHomeView() }
                Tab("Progress", systemImage: "chart.bar", value: 2) { ProgressScreen() }
                Tab("Settings", systemImage: "gearshape", value: 3) { SettingsView() }
            }
            #if DEBUG
            .onAppear { DemoData.seedIfRequested(in: context) }
            #endif
        } else {
            OnboardingView { hasOnboarded = true }
        }
    }
}

/// First-launch screen: explains the idea and lets you pick a few starting habits.
struct OnboardingView: View {
    var onFinish: () -> Void

    @Environment(\.modelContext) private var context
    @State private var selected: Set<String> = ["Deep work block", "Exercise", "In bed by 11"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("慎独")
                        .font(.system(size: 64, weight: .semibold, design: .serif))
                        .foregroundStyle(Theme.accent)
                    Text("ShenDu")
                        .font(.title2.weight(.medium))
                    Text("An old idea: be the same person when no one is watching. This is a quiet place to set intentions, keep good habits, and find your footing when you wobble.")
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 40)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Pick a few habits to start with")
                        .font(.headline)
                    Text("Fewer is better. You can change these any time.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
                        ForEach(Suggestions.habits) { habit in
                            let isOn = selected.contains(habit.name)
                            Button {
                                if isOn { selected.remove(habit.name) } else { selected.insert(habit.name) }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: habit.symbol)
                                        .frame(width: 22, height: 22)
                                    Text(habit.name)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 12)
                                .foregroundStyle(isOn ? .white : .primary)
                                .background(isOn ? Theme.accent : Theme.card,
                                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                VStack(spacing: 10) {
                    Button("Begin", action: finish)
                        .buttonStyle(PrimaryButtonStyle())
                    Text("Next, iOS will ask to allow notifications for your two daily check-in reminders. Everything you write stays on this device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
    }

    private func finish() {
        let chosen = Suggestions.habits.filter { selected.contains($0.name) }
        for (index, habit) in chosen.enumerated() {
            context.insert(Habit(name: habit.name, symbol: habit.symbol, sortOrder: index))
        }

        let reminders = [
            Reminder(title: "Good morning", message: "Take a minute to set your intention for today.",
                     hour: 8, minute: 0, isBuiltIn: true, sortOrder: 0),
            Reminder(title: "Afternoon check-in", message: "Pause and see how the day is going.",
                     hour: 16, minute: 30, isBuiltIn: true, sortOrder: 1),
        ]
        reminders.forEach(context.insert)
        try? context.save()

        let snapshots = reminders.map(\.snapshot)
        Task { await NotificationManager.sync(snapshots) }
        onFinish()
    }
}
