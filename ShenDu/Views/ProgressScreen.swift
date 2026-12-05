import SwiftUI
import SwiftData

struct ProgressScreen: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query private var completions: [HabitCompletion]
    @Query(sort: \CheckIn.createdAt, order: .reverse) private var checkIns: [CheckIn]
    @Query private var sessions: [RescueSession]
    @Query private var reflections: [Reflection]

    private let calendar = Calendar.current
    private var today: Date { Date.now.startOfDay }

    var body: some View {
        Screen(title: "Progress") {
            HStack(spacing: 12) {
                StatTile(value: daysShownUp, label: daysShownUp == 1 ? "day you showed up" : "days you showed up")
                StatTile(value: completionsThisWeek, label: "habits done in the last 7 days")
                StatTile(value: sessions.count, label: sessions.count == 1 ? "pause taken" : "pauses taken")
            }

            Columns {
                calendarCard
            } right: {
                if !habits.isEmpty {
                    habitsCard
                }
                if !checkIns.isEmpty {
                    journalCard
                }
            }
        }
    }

    // MARK: Numbers

    /// Every day with a check-in, a completed habit or a reflection. A total, not a streak, so a quiet day never erases anything.
    private var daysShownUp: Int {
        Set(checkIns.map(\.day)).union(completions.map(\.day)).union(reflections.map(\.createdAt.startOfDay)).count
    }

    private var completionsThisWeek: Int {
        let start = today.adding(days: -6)
        return completions.filter { $0.day >= start && $0.habit != nil }.count
    }

    private var completionsByDay: [Date: Int] {
        completions.reduce(into: [:]) { counts, completion in
            if completion.habit != nil { counts[completion.day, default: 0] += 1 }
        }
    }

    /// Share of the habits that existed on that day which were completed. Nil when there were none.
    private func fraction(for day: Date, counts: [Date: Int]) -> Double? {
        let active = habits.filter { $0.createdAt.startOfDay <= day }.count
        guard active > 0 else { return nil }
        return min(1, Double(counts[day] ?? 0) / Double(active))
    }

    // MARK: Calendar

    private var calendarCard: some View {
        let counts = completionsByDay
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let firstDay = weekStart.adding(days: -28)
        let days = (0..<35).map { firstDay.adding(days: $0) }
        let symbols = calendar.veryShortWeekdaySymbols
        let headers = (0..<7).map { symbols[($0 + calendar.firstWeekday - 1) % 7] }
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

        return VStack(alignment: .leading, spacing: 12) {
            Text("Last five weeks")
                .font(.headline)

            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(Array(headers.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                ForEach(days, id: \.self) { day in
                    dayCell(day, fraction: fraction(for: day, counts: counts))
                }
            }

            HStack(spacing: 6) {
                Text("Fewer")
                ForEach([0.0, 0.34, 0.67, 1.0], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(cellColor(level))
                        .frame(width: 14, height: 14)
                }
                Text("More habits done")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .card()
    }

    private func dayCell(_ day: Date, fraction: Double?) -> some View {
        let isFuture = day > today
        let value = fraction ?? 0
        return RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(isFuture ? Color.clear : cellColor(value))
            .aspectRatio(1, contentMode: .fit)
            .frame(maxHeight: 72)
            .overlay {
                Text(day.formatted(.dateTime.day()))
                    .font(.caption2)
                    .foregroundStyle(isFuture ? Color.secondary.opacity(0.4) : (value > 0.5 ? Color.white : Color.primary.opacity(0.7)))
            }
            .overlay {
                if day == today {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Theme.accent, lineWidth: 2)
                }
            }
            .accessibilityLabel("\(day.formatted(date: .abbreviated, time: .omitted)), \(Int(value * 100)) percent of habits done")
    }

    private func cellColor(_ fraction: Double) -> Color {
        fraction <= 0 ? Theme.accent.opacity(0.1) : Theme.accent.opacity(0.3 + 0.7 * fraction)
    }

    // MARK: Habits

    private var habitsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Consistency")
                .font(.headline)
            ForEach(habits) { habit in
                let window = min(30, max(1, (calendar.dateComponents([.day], from: habit.createdAt.startOfDay, to: today).day ?? 0) + 1))
                let start = today.adding(days: -(window - 1))
                let done = (habit.completions ?? []).filter { $0.day >= start && $0.day <= today }.count

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label(habit.name, systemImage: habit.symbol)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                            .layoutPriority(1)
                        Spacer()
                        Text(window == 1 ? (done > 0 ? "Done today" : "Starting today") : "\(done) of \(window) days")
                            .lineLimit(1)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.accent.opacity(0.12))
                            Capsule().fill(Theme.accent)
                                .frame(width: proxy.size.width * Double(done) / Double(window))
                        }
                    }
                    .frame(height: 8)
                }
            }
        }
        .card()
    }

    // MARK: Journal

    private var journalCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Recent check-ins")
                .font(.headline)
            ForEach(checkIns.prefix(8)) { entry in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: Mood.symbol(entry.mood))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 26)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(entry.day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())) · \(entry.kind == .morning ? "Morning" : "Afternoon")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(entry.primaryText.isEmpty ? "Feeling \(Mood.label(entry.mood).lowercased())" : entry.primaryText)
                            .font(.subheadline)
                        if !entry.secondaryText.isEmpty {
                            Text(entry.secondaryText)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .card()
    }
}

private struct StatTile: View {
    let value: Int
    let label: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(value)")
                .font(.system(.title, design: .rounded).weight(.semibold))
                .foregroundStyle(Theme.accent)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
