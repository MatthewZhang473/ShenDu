import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query private var checkIns: [CheckIn]

    @State private var today = Date.now.startOfDay
    @State private var activeCheckIn: CheckInKind?
    @State private var showRescue = false

    var body: some View {
        Screen(title: greeting) {
            header

            Columns {
                ForEach(CheckInKind.allCases) { kind in
                    checkInCard(kind)
                }
            } right: {
                habitsCard
                rescueButton
            }
        }
        .sheet(item: $activeCheckIn) { kind in
            CheckInView(kind: kind, day: today)
        }
        .fullScreenCover(isPresented: $showRescue) {
            RescueFlowView()
        }
        #if DEBUG
        .onAppear {
            // Launch argument "-open rescue" or "-open checkin" jumps straight to that screen.
            switch UserDefaults.standard.string(forKey: "open") {
            case "rescue": showRescue = true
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
                showRescue = true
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
            Text(quote.text)
                .font(.system(.body, design: .serif))
                .lineSpacing(3)
            if let source = quote.source {
                Text(source)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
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
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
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
