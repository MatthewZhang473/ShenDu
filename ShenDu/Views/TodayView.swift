import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query private var checkIns: [CheckIn]

    @State private var today = Date.now.startOfDay
    @State private var activeCheckIn: CheckInKind?
    @State private var rescue: RescueLaunch?

    /// iPad: there is room for more than the essentials, and the sidebar already
    /// carries the quote and the Rescue button.
    private var isPad: Bool { sizeClass == .regular }

    var body: some View {
        Screen(title: greeting) {
            header

            Columns {
                ForEach(CheckInKind.allCases) { kind in
                    checkInCard(kind)
                }
                if isPad { weekCard }
            } right: {
                habitsCard
                if isPad { ReasonsCard() } else { rescueButton }
            }
        }
        .sheet(item: $activeCheckIn) { kind in
            CheckInView(kind: kind, day: today)
        }
        .fullScreenCover(item: $rescue) { launch in
            RescueFlowView(feeling: launch.feeling)
        }
        #if DEBUG
        .onAppear {
            // Launch argument "-open rescue", "-open breathe" or "-open checkin" jumps straight to that screen.
            switch UserDefaults.standard.string(forKey: "open") {
            case "rescue": rescue = RescueLaunch(feeling: nil)
            case "breathe": rescue = RescueLaunch(feeling: .restless)
            case "checkin": activeCheckIn = .afternoon
            default: break
            }
        }
        #endif
        .onChange(of: scenePhase) {
            // Roll over to the new day if the app was left open overnight.
            if scenePhase == .active { today = Date.now.startOfDay }
        }
    }

    private var rescueButton: some View {
            Button {
                rescue = RescueLaunch(feeling: nil)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "lifepreserver")
                        .font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Need a moment?")
                            .font(.headline)
                        Text("Pause, breathe, and pick one small action.")
                            .font(.subheadline)
                            .opacity(0.9)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                }
                .foregroundStyle(.white)
                .padding(16)
                .background(Theme.warm, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
    }

    private var greeting: String {
        switch Calendar.current.component(.hour, from: .now) {
        case ..<12: "Good morning"
        case ..<18: "Good afternoon"
        default: "Good evening"
        }
    }

    private var header: some View {
        let quote = Quotes.forDay(today)
        return VStack(alignment: .leading, spacing: 8) {
            Text(today.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            if !isPad {
                Text(quote.text)
                    .font(.system(.body, design: .serif))
                    .lineSpacing(3)
                if let source = quote.source {
                    Text(source)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func checkInCard(_ kind: CheckInKind) -> some View {
        let done = checkIns.first { $0.day == today && $0.kind == kind }
        return Button {
            activeCheckIn = kind
        } label: {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: kind.symbol)
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 4) {
                    Text(kind.title)
                        .font(.headline)
                    if let done {
                        Text(done.primaryText.isEmpty ? "Feeling \(Mood.label(done.mood).lowercased())" : done.primaryText)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(isPad ? nil : 2)
                            .multilineTextAlignment(.leading)
                        if isPad, !done.secondaryText.isEmpty {
                            Text(done.secondaryText)
                                .font(.subheadline)
                                .foregroundStyle(.tertiary)
                                .multilineTextAlignment(.leading)
                        }
                    } else {
                        Text(kind.invitation)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                if done != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.accent)
                } else {
                    Text("Start")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Theme.accent, in: Capsule())
                }
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    /// Monday-to-Sunday rings showing how much of each day's habits got done.
    private var weekCard: some View {
        let calendar = Calendar.current
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let days = (0..<7).map { weekStart.adding(days: $0) }
        let doneCounts = days.map { day in habits.filter { $0.isDone(on: day) }.count }
        let total = doneCounts.reduce(0, +)

        return VStack(alignment: .leading, spacing: 16) {
            Text("This week")
                .font(.headline)
            HStack(spacing: 6) {
                ForEach(Array(days.enumerated()), id: \.offset) { index, day in
                    let isFuture = day > today
                    let fraction = habits.isEmpty ? 0 : Double(doneCounts[index]) / Double(habits.count)
                    VStack(spacing: 8) {
                        Text(day.formatted(.dateTime.weekday(.narrow)))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        ZStack {
                            Circle()
                                .stroke(Theme.accent.opacity(isFuture ? 0.07 : 0.15), lineWidth: 5)
                            Circle()
                                .trim(from: 0, to: fraction)
                                .stroke(Theme.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            Text(day.formatted(.dateTime.day()))
                                .font(.footnote.weight(day == today ? .bold : .regular))
                                .foregroundStyle(day == today ? Theme.accent : (isFuture ? Color.secondary.opacity(0.5) : Color.primary))
                        }
                        .frame(maxWidth: 48)
                        .aspectRatio(1, contentMode: .fit)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(day.formatted(.dateTime.weekday(.wide))), \(doneCounts[index]) of \(habits.count) habits done")
                }
            }
            Text(total == 0
                 ? "A fresh week. Start with one small thing."
                 : "\(total) \(total == 1 ? "habit" : "habits") done so far this week.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private var habitsCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Today's habits")
                .font(.headline)
                .padding(.bottom, 4)
            if habits.isEmpty {
                Text("No habits yet. Add one or two in Settings.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                HabitChecklist(habits: habits, day: today)
            }
        }
        .card()
    }
}

/// Tappable list of habits for a given day. Shared by Today and the afternoon check-in.
struct HabitChecklist: View {
    let habits: [Habit]
    let day: Date
    @Environment(\.modelContext) private var context

    var body: some View {
        VStack(spacing: 0) {
            ForEach(habits) { habit in
                let done = habit.isDone(on: day)
                Button {
                    withAnimation(.snappy) { habit.toggle(on: day, in: context) }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: done ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(done ? Theme.accent : Color.secondary.opacity(0.5))
                        Image(systemName: habit.symbol)
                            .foregroundStyle(.secondary)
                            .frame(width: 24)
                        Text(habit.name)
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .padding(.vertical, 9)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.success, trigger: done) { _, new in new }
            }
        }
    }
}
