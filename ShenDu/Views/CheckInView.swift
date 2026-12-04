import SwiftUI
import SwiftData

/// The morning or afternoon check-in form. Opening it again on the same day edits the earlier entry.
struct CheckInView: View {
    let kind: CheckInKind
    let day: Date

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]
    @Query private var checkIns: [CheckIn]

    @State private var mood = 3
    @State private var primaryText = ""
    @State private var secondaryText = ""
    @State private var loaded = false

    private var existing: CheckIn? {
        checkIns.first { $0.day == day && $0.kind == kind }
    }

    private var morningIntention: String? {
        let text = checkIns.first { $0.day == day && $0.kind == .morning }?.primaryText ?? ""
        return text.isEmpty ? nil : text
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    section(kind == .morning ? "How are you starting the day?" : "How are you feeling?") {
                        moodPicker
                    }

                    switch kind {
                    case .morning:
                        section("What matters most today?") {
                            field("One clear intention", text: $primaryText)
                        }
                        section("If I get pulled off course, I will…") {
                            field("e.g. put the phone away and take a walk", text: $secondaryText)
                        }
                    case .afternoon:
                        if let morningIntention {
                            section("This morning you intended") {
                                Text(morningIntention)
                                    .font(.system(.body, design: .serif))
                            }
                        }
                        if !habits.isEmpty {
                            section("What have you done so far?") {
                                HabitChecklist(habits: habits, day: day)
                            }
                        }
                        section("Something that went well") {
                            field("However small", text: $primaryText)
                        }
                        section("One small thing for the rest of today") {
                            field("Keep it light and doable", text: $secondaryText)
                        }
                    }

                    Button("Save", action: save)
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.top, 4)
                }
                .padding(20)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                if let existing {
                    mood = existing.mood
                    primaryText = existing.primaryText
                    secondaryText = existing.secondaryText
                }
            }
        }
    }

    private var moodPicker: some View {
        HStack(spacing: 6) {
            ForEach(1...5, id: \.self) { value in
                let isOn = mood == value
                Button {
                    mood = value
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: Mood.symbol(value))
                            .font(.title2)
                            .frame(height: 28)
                        Text(Mood.label(value))
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .foregroundStyle(isOn ? .white : .secondary)
                    .background(isOn ? Theme.accent : Color.clear,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Mood.label(value))
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: mood)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            content()
        }
        .card()
    }

    private func field(_ prompt: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text, axis: .vertical)
            .lineLimit(2...6)
    }

    private func save() {
        let entry = existing ?? {
            let new = CheckIn(day: day, kind: kind)
            context.insert(new)
            return new
        }()
        entry.mood = mood
        entry.primaryText = primaryText.trimmingCharacters(in: .whitespacesAndNewlines)
        entry.secondaryText = secondaryText.trimmingCharacters(in: .whitespacesAndNewlines)
        try? context.save()
        dismiss()
    }
}
