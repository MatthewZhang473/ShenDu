import SwiftUI
import SwiftData
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @Query(sort: \Reminder.sortOrder) private var reminders: [Reminder]
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query(sort: \Profile.updatedAt, order: .reverse) private var profiles: [Profile]

    @State private var notificationsDenied = false

    private var reasons: Binding<String> {
        Binding {
            profiles.first?.reasons ?? ""
        } set: { newValue in
            let profile = profiles.first ?? {
                let new = Profile()
                context.insert(new)
                return new
            }()
            profile.reasons = newValue
            profile.updatedAt = .now
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(reminders) { reminder in
                        ReminderRow(reminder: reminder)
                            .deleteDisabled(reminder.isBuiltIn)
                    }
                    .onDelete { offsets in
                        offsets.map { reminders[$0] }.forEach(context.delete)
                    }
                    Button("Add a reminder", systemImage: "plus") {
                        let next = (reminders.map(\.sortOrder).max() ?? 0) + 1
                        context.insert(Reminder(title: "", message: "", hour: 21, minute: 0,
                                                isBuiltIn: false, sortOrder: next))
                    }
                } header: {
                    Text("Reminders")
                } footer: {
                    if notificationsDenied {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Notifications are turned off for this app, so reminders can't be delivered.")
                            Button("Open iOS Settings") {
                                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                                    openURL(url)
                                }
                            }
                            .font(.footnote.weight(.semibold))
                        }
                    } else {
                        Text("Reminders repeat every day. Swipe a reminder you added to delete it.")
                    }
                }

                Section {
                    NavigationLink {
                        HabitsEditor()
                    } label: {
                        LabeledContent("Habits", value: "\(habits.count)")
                    }
                } header: {
                    Text("Habits")
                }

                Section {
                    TextField("A few words to your future self", text: reasons, axis: .vertical)
                        .lineLimit(3...8)
                } header: {
                    Text("Why I'm doing this")
                } footer: {
                    Text("Shown in Rescue, when you need reminding.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Logo(size: 52)
                            Text("ShenDu")
                                .font(.system(.title2, design: .serif).weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        .accessibilityElement(children: .combine)
                        Text("莫见乎隐，莫显乎微，故君子慎其独也。")
                            .font(.system(.body, design: .serif))
                        Text("《中庸》 · Be watchful over yourself, most of all when alone.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("About")
                } footer: {
                    Text(Credits.sounds)
                }

                Text("v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
            .background(Theme.background)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Settings")
        }
        // Scheduling itself happens in RootView; this only keeps the "turned off" hint current.
        .task(id: scenePhase) { await refreshPermission() }
    }

    private func refreshPermission() async {
        notificationsDenied = await NotificationManager.authorizationStatus() == .denied
    }
}

private struct ReminderRow: View {
    @Bindable var reminder: Reminder

    private var time: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminder.hour, minute: reminder.minute, second: 0, of: .now) ?? .now
        } set: { newValue in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            reminder.hour = parts.hour ?? reminder.hour
            reminder.minute = parts.minute ?? reminder.minute
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $reminder.isEnabled) {
                if reminder.isBuiltIn {
                    Text(reminder.title)
                } else {
                    TextField("Reminder name", text: $reminder.title)
                }
            }
            if reminder.isEnabled {
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// Add, rename, reorder and remove habits.
struct HabitsEditor: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    @State private var newName = ""
    @State private var newSymbol = "leaf"

    var body: some View {
        Form {
            Section {
                ForEach(habits) { habit in
                    HabitEditorRow(habit: habit)
                }
                .onDelete { offsets in
                    offsets.map { habits[$0] }.forEach(context.delete)
                }
                .onMove { source, destination in
                    var ordered = habits
                    ordered.move(fromOffsets: source, toOffset: destination)
                    for (index, habit) in ordered.enumerated() { habit.sortOrder = index }
                }
            } footer: {
                Text("Removing a habit also removes its history. A short list you actually keep beats a long one.")
            }

            Section("Add a habit") {
                HStack {
                    SymbolMenu(symbol: $newSymbol)
                    TextField("Name", text: $newName)
                        .onSubmit(add)
                }
                Button("Add", action: add)
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .scrollContentBackground(.hidden)
        .frame(maxWidth: 700)
        .frame(maxWidth: .infinity)
        .background(Theme.background)
        .navigationTitle("Habits")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
    }

    private func add() {
        let name = newName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let next = (habits.map(\.sortOrder).max() ?? -1) + 1
        context.insert(Habit(name: name, symbol: newSymbol, sortOrder: next))
        newName = ""
    }
}

private struct HabitEditorRow: View {
    @Bindable var habit: Habit

    var body: some View {
        HStack {
            SymbolMenu(symbol: $habit.symbol)
            TextField("Name", text: $habit.name)
        }
    }
}

private struct SymbolMenu: View {
    @Binding var symbol: String

    var body: some View {
        Menu {
            Picker("Icon", selection: $symbol) {
                ForEach(Suggestions.symbols, id: \.self) { name in
                    Image(systemName: name).tag(name)
                }
            }
            .pickerStyle(.palette)
        } label: {
            Image(systemName: symbol)
                .frame(width: 30, height: 30)
                .foregroundStyle(Theme.accent)
        }
        .accessibilityLabel("Choose icon")
    }
}
