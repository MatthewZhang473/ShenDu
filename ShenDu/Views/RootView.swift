import SwiftUI
import SwiftData

struct RootView: View {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Query private var habits: [Habit]
    @Query(sort: \Reminder.sortOrder) private var reminders: [Reminder]
    /// 0 Today, 1 Rescue, 2 Progress, 3 Settings. The launch argument "-startTab 2" opens a specific tab.
    @State private var tab = UserDefaults.standard.integer(forKey: "startTab")

    private static let sidebarWidth: CGFloat = 280

    @ViewBuilder private var tabContent: some View {
        switch tab {
        case 1: RescueHomeView()
        case 2: ProgressScreen()
        case 3: SettingsView()
        default: TodayView()
        }
    }

    var body: some View {
        Group {
            if hasOnboarded {
                if sizeClass == .regular {
                    // iPad: a permanent sidebar with the content beside it.
                    GeometryReader { proxy in
                        HStack(spacing: 0) {
                            SidebarView(tab: $tab)
                                .frame(width: Self.sidebarWidth)
                            tabContent
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .environment(\.isWideLayout, proxy.size.width - Self.sidebarWidth >= 760)
                        }
                    }
                } else {
                    // iPhone (or a narrow iPad split view): the standard tab bar.
                    TabView(selection: $tab) {
                        Tab("Today", systemImage: "sun.horizon", value: 0) { TodayView() }
                        Tab("Rescue", systemImage: "lifepreserver", value: 1) { RescueHomeView() }
                        Tab("Progress", systemImage: "chart.bar", value: 2) { ProgressScreen() }
                        Tab("Settings", systemImage: "gearshape", value: 3) { SettingsView() }
                    }
                }
            } else {
                OnboardingView { hasOnboarded = true }
            }
        }
        .modifier(LargerTextOnWideScreens())
        // A task (rather than onChange) so this runs after the first screen is drawn;
        // changing data while the screens are still being set up can leave them stale.
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            #if DEBUG
            if hasOnboarded { DemoData.seedIfRequested(in: context) }
            #endif
            DataCleanup.mergeDuplicates(in: context)
        }
        // If habits already exist (for example synced from another device), skip the welcome screen.
        .onChange(of: habits.isEmpty, initial: true) {
            if !habits.isEmpty { hasOnboarded = true }
        }
        // Keep this device's notifications matching the reminders, wherever they were edited.
        .onChange(of: reminders.map(\.signature), initial: true) {
            #if DEBUG
            // "-noNotifications YES" keeps the permission prompt out of the way for screenshots.
            if UserDefaults.standard.bool(forKey: "noNotifications") { return }
            #endif
            let snapshots = reminders.map(\.snapshot)
            Task { await NotificationManager.sync(snapshots) }
        }
    }
}

/// iPad navigation: brand, the four sections, the day's quote, and Rescue always within reach.
struct SidebarView: View {
    @Binding var tab: Int
    @State private var showRescue = false

    private let items: [(id: Int, title: String, symbol: String)] = [
        (0, "Today", "sun.horizon"),
        (1, "Rescue", "lifepreserver"),
        (2, "Progress", "chart.bar"),
        (3, "Settings", "gearshape"),
    ]

    var body: some View {
        let quote = Quotes.forDay(.now)
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                Text("慎独")
                    .font(.system(size: 40, weight: .semibold, design: .serif))
                    .foregroundStyle(Theme.accent)
                Text("ShenDu")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.top, 20)
            .padding(.bottom, 28)

            VStack(spacing: 6) {
                ForEach(items, id: \.id) { item in
                    let selected = tab == item.id
                    Button {
                        tab = item.id
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.symbol)
                                .frame(width: 28)
                            Text(item.title)
                            Spacer()
                        }
                        .font(.body.weight(selected ? .semibold : .regular))
                        .foregroundStyle(selected ? Theme.accent : Color.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(selected ? Theme.accent.opacity(0.13) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }

            Spacer(minLength: 24)

            VStack(alignment: .leading, spacing: 6) {
                Text(quote.text)
                    .font(.system(.subheadline, design: .serif))
                    .lineSpacing(3)
                if let source = quote.source {
                    Text(source)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 20)

            Button {
                showRescue = true
            } label: {
                Label("Need a moment?", systemImage: "lifepreserver")
            }
            .buttonStyle(PrimaryButtonStyle(color: Theme.warm))
        }
        .padding(16)
        .frame(maxHeight: .infinity)
        .background(Theme.sidebar.ignoresSafeArea())
        .fullScreenCover(isPresented: $showRescue) {
            RescueFlowView()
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
                    Text(Motto.text)
                        .font(.system(.title3, design: .serif))
                        .padding(.top, 8)
                    Text(Motto.source)
                        .font(.subheadline)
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
        let existingNames = Set(((try? context.fetch(FetchDescriptor<Habit>())) ?? []).map { $0.name.lowercased() })
        let chosen = Suggestions.habits.filter { selected.contains($0.name) && !existingNames.contains($0.name.lowercased()) }
        for (index, habit) in chosen.enumerated() {
            context.insert(Habit(name: habit.name, symbol: habit.symbol, sortOrder: index))
        }

        let existingReminders = Set(((try? context.fetch(FetchDescriptor<Reminder>())) ?? []).map(\.uid))
        for reminder in Reminder.builtIns() where !existingReminders.contains(reminder.uid) {
            context.insert(reminder)
        }
        try? context.save()
        onFinish()
    }
}
