import SwiftUI
import SwiftData

/// The Rescue tab: a calm landing page with one obvious button.
struct RescueHomeView: View {
    @Query(sort: \RescueSession.date, order: .reverse) private var sessions: [RescueSession]
    @State private var launch: RescueLaunch?

    var body: some View {
        Screen(title: "Rescue") {
            Text("Distracted, flat, or tempted? Come here first. No judgment, just a pause and one small next step.")
                .foregroundStyle(.secondary)

            Columns {
                Button {
                    launch = RescueLaunch(feeling: nil)
                } label: {
                    VStack(spacing: 10) {
                        Image(systemName: "lifepreserver")
                            .font(.system(size: 44))
                        Text("I need a moment")
                            .font(.title3.weight(.semibold))
                        Text("About two minutes")
                            .font(.subheadline)
                            .opacity(0.85)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .background(Theme.warm, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)

                feelingsCard
            } right: {
                ReasonsCard()

                if !sessions.isEmpty {
                    recentCard
                }
            }
        }
        .fullScreenCover(item: $launch) { launch in
            RescueFlowView(feeling: launch.feeling)
        }
    }

    /// Shortcut: start from a feeling and go straight to breathing.
    private var feelingsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Or start from how you feel")
                .font(.headline)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(RescueFeeling.allCases) { feeling in
                    Button {
                        launch = RescueLaunch(feeling: feeling)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: feeling.symbol)
                                .foregroundStyle(Theme.warm)
                                .frame(width: 24)
                            Text(feeling.shortTitle)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 14)
                        .background(Theme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Recent pauses")
                .font(.headline)
            ForEach(sessions.prefix(4)) { session in
                let feeling = RescueFeeling(rawValue: session.feelingRaw)
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: feeling?.symbol ?? "lifepreserver")
                        .foregroundStyle(Theme.warm)
                        .frame(width: 26)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(session.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())) · \(feeling?.shortTitle ?? "Pause")")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(session.action)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            Text(sessions.count == 1
                 ? "You've paused here once. That counts."
                 : "You've paused here \(sessions.count) times. Each one counts.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .card()
    }
}

/// What to open the Rescue flow with. A nil feeling starts at "What's going on?".
struct RescueLaunch: Identifiable {
    let id = UUID()
    let feeling: RescueFeeling?
}

/// The user's own "why", written in Settings.
struct ReasonsCard: View {
    @Query(sort: \Profile.updatedAt, order: .reverse) private var profiles: [Profile]

    var body: some View {
        let reasons = profiles.first?.reasons ?? ""
        VStack(alignment: .leading, spacing: 8) {
            Label("Why I'm doing this", systemImage: "heart")
                .font(.headline)
            if reasons.isEmpty {
                Text("Write a few words to your future self in Settings. They'll be shown here, and whenever you need them.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(reasons)
                    .font(.system(.body, design: .serif))
                    .lineSpacing(3)
            }
        }
        .card()
    }
}

/// Name the feeling → breathe → choose one action.
struct RescueFlowView: View {
    private enum Step { case feeling, breathe, act, done }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \Profile.updatedAt, order: .reverse) private var profiles: [Profile]
    private var reasons: String { profiles.first?.reasons ?? "" }

    @State private var step: Step
    @State private var feeling: RescueFeeling
    @State private var finishedBreathing = false
    @State private var chosen: RescueAction?

    /// Pass a feeling to skip the first question and go straight to breathing.
    init(feeling: RescueFeeling? = nil) {
        _feeling = State(initialValue: feeling ?? .tempted)
        _step = State(initialValue: feeling == nil ? .feeling : .breathe)
    }

    var body: some View {
        ZStack {
            Theme.rescueGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .padding(10)
                            .background(.white.opacity(0.15), in: Circle())
                    }
                    .accessibilityLabel("Close")
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)

                Group {
                    switch step {
                    case .feeling: feelingStep
                    case .breathe: breatheStep
                    case .act: actStep
                    case .done: doneStep
                    }
                }
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity)
            }
            .foregroundStyle(.white)
        }
    }

    private func go(to next: Step) {
        withAnimation(.easeInOut(duration: 0.4)) { step = next }
    }

    // MARK: Steps

    private var feelingStep: some View {
        VStack(spacing: 28) {
            Spacer()
            VStack(spacing: 10) {
                Text("You're here.\nThat's already a good choice.")
                    .font(.system(.title, design: .serif).weight(.semibold))
                    .multilineTextAlignment(.center)
                Text("What's going on right now?")
                    .opacity(0.8)
            }
            VStack(spacing: 10) {
                ForEach(RescueFeeling.allCases) { option in
                    Button {
                        feeling = option
                        go(to: .breathe)
                    } label: {
                        rowLabel(option.title, symbol: option.symbol)
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 24)
    }

    private var breatheStep: some View {
        VStack(spacing: 24) {
            Spacer()
            BreathingView {
                finishedBreathing = true
                go(to: .act)
            }
            Spacer()
            Button("Skip") { go(to: .act) }
                .opacity(0.7)
                .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
    }

    private var actStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(feeling.message)
                    .font(.system(.title3, design: .serif))
                    .lineSpacing(4)

                if !reasons.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Why you're doing this", systemImage: "heart")
                            .font(.subheadline.weight(.semibold))
                            .opacity(0.8)
                        Text(reasons)
                            .font(.system(.body, design: .serif))
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Text("Pick one thing to do right now")
                    .font(.headline)
                    .padding(.top, 4)

                VStack(spacing: 10) {
                    ForEach(feeling.actions) { action in
                        Button {
                            chosen = action
                            context.insert(RescueSession(feeling: feeling, action: action.title,
                                                         finishedBreathing: finishedBreathing))
                            try? context.save()
                            go(to: .done)
                        } label: {
                            rowLabel(action.title, symbol: action.symbol)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(24)
        }
    }

    private var doneStep: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "checkmark.circle")
                .font(.system(size: 64, weight: .light))
            Text("Go and do it now")
                .font(.system(.title, design: .serif).weight(.semibold))
            if let chosen {
                Text(chosen.title)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            Text("Well done for pausing. Whatever happens next, you can always come back here.")
                .multilineTextAlignment(.center)
                .opacity(0.8)
            Spacer()
            Button("I'm on it") { dismiss() }
                .buttonStyle(PrimaryButtonStyle(color: .white.opacity(0.2)))
            Button("Breathe once more") {
                go(to: .breathe)
            }
            .opacity(0.7)
            .padding(.bottom, 24)
        }
        .padding(.horizontal, 24)
        .sensoryFeedback(.success, trigger: step)
    }

    private func rowLabel(_ title: String, symbol: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 30)
            Text(title)
                .font(.body.weight(.medium))
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .contentShape(Rectangle())
    }
}

/// A guided breathing circle: in for 4, hold for 2, out for 6, four times (about 50 seconds).
/// A recording of the sea, a forest or a pond plays underneath, rising a little with each in-breath.
struct BreathingView: View {
    var cycles = 4
    var onFinish: () -> Void

    @AppStorage("breathSound") private var sound = BreathSound.ocean
    @State private var player = BreathSoundPlayer()
    @State private var scale: CGFloat = 0.55
    @State private var label = "Get comfortable"
    @State private var cycle = 0

    var body: some View {
        VStack(spacing: 36) {
            ZStack {
                Circle()
                    .fill(.white.opacity(0.08))
                Circle()
                    .fill(.white.opacity(0.22))
                    .scaleEffect(scale)
                Text(label)
                    .font(.system(.title2, design: .serif).weight(.medium))
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.5), value: label)
            }
            .frame(width: 260, height: 260)

            Text(cycle == 0 ? " " : "Breath \(cycle) of \(cycles)")
                .font(.subheadline)
                .opacity(0.7)

            soundMenu
        }
        .sensoryFeedback(.impact(weight: .light), trigger: label)
        .task { await run() }
        .onAppear { player.play(sound) }
        .onChange(of: sound) { player.play(sound) }
        .onDisappear { player.stop() }
    }

    /// The choice is remembered for next time.
    private var soundMenu: some View {
        Menu {
            Picker("Sound", selection: $sound) {
                ForEach(BreathSound.allCases) { option in
                    Label(option.title, systemImage: option.symbol).tag(option)
                }
            }
        } label: {
            Label(sound.title, systemImage: sound.symbol)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.white.opacity(0.12), in: Capsule())
        }
        .accessibilityLabel("Sound: \(sound.title)")
    }

    private func run() async {
        guard await pause(1.5) else { return }
        for index in 1...cycles {
            cycle = index
            label = "Breathe in"
            withAnimation(.easeInOut(duration: 4)) { scale = 1 }
            player.breathe(to: 1, over: 4)
            guard await pause(4) else { return }

            label = "Hold"
            guard await pause(2) else { return }

            label = "Breathe out"
            withAnimation(.easeInOut(duration: 6)) { scale = 0.55 }
            player.breathe(to: 0, over: 6)
            guard await pause(6) else { return }
        }
        onFinish()
    }

    /// Returns false if the view went away while waiting.
    private func pause(_ seconds: Double) async -> Bool {
        (try? await Task.sleep(for: .seconds(seconds))) != nil
    }
}
