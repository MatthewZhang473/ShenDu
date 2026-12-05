import SwiftUI
import SwiftData

/// The Reflect tab: write a thought down whenever one comes.
///
/// Kept simple on purpose. The page shows what you pinned and what you wrote this week;
/// everything else lives in its folder (or under Unfiled) and can be found by searching.
struct ReflectView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Reflection.createdAt, order: .reverse) private var reflections: [Reflection]
    @Query(sort: \ReflectionFolder.name) private var folders: [ReflectionFolder]

    @State private var target: ReflectionTarget?
    @State private var search = ""
    @State private var namingFolder = false
    @State private var newFolderName = ""
    @State private var weekStart = ReflectView.currentWeekStart()

    private var query: String { search.trimmingCharacters(in: .whitespaces) }
    private var topFolders: [ReflectionFolder] { folders.filter { $0.parent == nil } }
    private var unfiledCount: Int { reflections.filter { $0.folder == nil }.count }

    private static func currentWeekStart() -> Date {
        Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.start ?? Date.now.startOfDay
    }

    var body: some View {
        Screen(title: "Reflect") {
            if query.isEmpty {
                Columns {
                    writeButton
                    pinnedSection
                    thisWeekSection
                } right: {
                    foldersCard
                }
            } else {
                searchResults
            }
        }
        .searchable(text: $search, prompt: "Search titles, text and keywords")
        .sheet(item: $target) { target in
            ReflectionEditor(reflection: target.reflection, startingFolder: target.folder)
        }
        .alert("New folder", isPresented: $namingFolder) {
            TextField("Name", text: $newFolderName)
            Button("Create") { addFolder() }
            Button("Cancel", role: .cancel) {}
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { weekStart = Self.currentWeekStart() }
        }
        #if DEBUG
        .task {
            // Launch argument "-open reflect" (with "-startTab 4") opens a blank reflection.
            if UserDefaults.standard.string(forKey: "open") == "reflect" { target = ReflectionTarget(reflection: nil) }
        }
        #endif
    }

    // MARK: Sections

    private var writeButton: some View {
        Button {
            target = ReflectionTarget(reflection: nil)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.and.pencil")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Write a reflection")
                        .font(.headline)
                    Text("A line or a page. Whatever is on your mind.")
                        .font(.subheadline)
                        .opacity(0.9)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(16)
            .background(Theme.accent, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var pinnedSection: some View {
        let pinned = reflections.filter(\.isPinned)
        if !pinned.isEmpty {
            SectionTitle(text: "Pinned", symbol: "pin.fill")
            ForEach(pinned) { reflection in
                ReflectionCard(reflection: reflection) { target = ReflectionTarget(reflection: reflection) }
            }
        }
    }

    /// Pinned reflections already sit above, so they are not repeated here.
    @ViewBuilder private var thisWeekSection: some View {
        let recent = reflections.filter { $0.createdAt >= weekStart && !$0.isPinned }
        SectionTitle(text: "This week", symbol: nil)
        if recent.isEmpty {
            Text(reflections.isEmpty
                 ? "When something strikes you, write it down. It will be kept here with its date."
                 : "Nothing written this week yet.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            ForEach(recent) { reflection in
                ReflectionCard(reflection: reflection) { target = ReflectionTarget(reflection: reflection) }
            }
        }
    }

    private var foldersCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Folders")
                .font(.headline)
                .padding(.bottom, 4)

            ForEach(topFolders) { folder in
                NavigationLink {
                    ReflectionFolderView(folder: folder)
                } label: {
                    FolderRow(name: folder.name, symbol: "folder", count: folder.totalCount)
                }
                .buttonStyle(.plain)
            }
            if unfiledCount > 0 {
                NavigationLink {
                    ReflectionFolderView(folder: nil)
                } label: {
                    FolderRow(name: "Unfiled", symbol: "tray", count: unfiledCount)
                }
                .buttonStyle(.plain)
            }

            Button("New folder", systemImage: "folder.badge.plus") {
                newFolderName = ""
                namingFolder = true
            }
            .font(.subheadline.weight(.medium))
            .padding(.top, 8)

            if topFolders.isEmpty {
                Text("Folders are where older reflections live. Each folder can hold one more level of folders inside it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
        }
        .card()
    }

    @ViewBuilder private var searchResults: some View {
        let matches = reflections.filter { $0.matches(query) }
        if matches.isEmpty {
            Text("No reflections mention “\(query)”.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        ForEach(matches) { reflection in
            ReflectionCard(reflection: reflection) { target = ReflectionTarget(reflection: reflection) }
        }
    }

    private func addFolder() {
        let name = newFolderName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        context.insert(ReflectionFolder(name: name, parent: nil))
    }
}

// MARK: - A folder's contents

/// One folder: the folders inside it (top-level folders only) and its reflections, newest first.
/// A nil folder shows the reflections that have not been filed anywhere.
struct ReflectionFolderView: View {
    let folder: ReflectionFolder?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Reflection.createdAt, order: .reverse) private var reflections: [Reflection]

    @State private var target: ReflectionTarget?
    @State private var namingSubfolder = false
    @State private var renaming = false
    @State private var confirmingDelete = false
    @State private var name = ""

    private var canHoldFolders: Bool { folder != nil && folder?.parent == nil }

    var body: some View {
        let entries = reflections.filter { $0.folder === folder }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let folder, canHoldFolders {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(folder.sortedSubfolders) { subfolder in
                            NavigationLink {
                                ReflectionFolderView(folder: subfolder)
                            } label: {
                                FolderRow(name: subfolder.name, symbol: "folder", count: subfolder.totalCount)
                            }
                            .buttonStyle(.plain)
                        }
                        Button("New folder inside \(folder.name)", systemImage: "folder.badge.plus") {
                            name = ""
                            namingSubfolder = true
                        }
                        .font(.subheadline.weight(.medium))
                        .padding(.top, folder.sortedSubfolders.isEmpty ? 0 : 8)
                    }
                    .card()
                }

                if entries.isEmpty {
                    Text(folder == nil ? "Everything has been filed." : "No reflections in this folder yet.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ForEach(entries) { reflection in
                    ReflectionCard(reflection: reflection, showsFolder: false) {
                        target = ReflectionTarget(reflection: reflection)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
        .navigationTitle(folder?.name ?? "Unfiled")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                if folder != nil {
                    Menu("Folder options", systemImage: "ellipsis.circle") {
                        Button("Rename", systemImage: "pencil") {
                            name = folder?.name ?? ""
                            renaming = true
                        }
                        Button("Delete folder", systemImage: "trash", role: .destructive) {
                            confirmingDelete = true
                        }
                    }
                }
                Button("Write a reflection", systemImage: "square.and.pencil") {
                    target = ReflectionTarget(reflection: nil, folder: folder)
                }
            }
        }
        .sheet(item: $target) { target in
            ReflectionEditor(reflection: target.reflection, startingFolder: target.folder)
        }
        .alert("New folder", isPresented: $namingSubfolder) {
            TextField("Name", text: $name)
            Button("Create") {
                let trimmed = name.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty, let folder { context.insert(ReflectionFolder(name: trimmed, parent: folder)) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Rename folder", isPresented: $renaming) {
            TextField("Name", text: $name)
            Button("Save") {
                let trimmed = name.trimmingCharacters(in: .whitespaces)
                if !trimmed.isEmpty { folder?.name = trimmed }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete this folder?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete folder", role: .destructive) {
                if let folder {
                    folder.delete(from: context)
                    dismiss()
                }
            }
        } message: {
            Text("Its reflections are kept and moved to Unfiled.")
        }
    }
}

// MARK: - Pieces

private struct SectionTitle: View {
    let text: String
    let symbol: String?

    var body: some View {
        HStack(spacing: 6) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.caption)
            }
            Text(text)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(.secondary)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FolderRow: View {
    let name: String
    let symbol: String
    let count: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
                .frame(width: 26)
            Text(name)
                .lineLimit(1)
            Spacer(minLength: 8)
            Text("\(count)")
                .foregroundStyle(.secondary)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

/// One reflection in a list. Tap to open; long-press to pin, move or delete.
struct ReflectionCard: View {
    let reflection: Reflection
    var showsFolder = true
    var onOpen: () -> Void

    @Environment(\.modelContext) private var context

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    if reflection.title.isEmpty {
                        dateLine
                    } else {
                        Text(reflection.title)
                            .font(.headline)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 8)
                    if reflection.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.warm)
                            .accessibilityLabel("Pinned")
                    }
                }
                if !reflection.title.isEmpty { dateLine }

                Text(reflection.text)
                    .font(.system(.body, design: .serif))
                    .lineSpacing(3)
                    .lineLimit(6)
                    .multilineTextAlignment(.leading)

                if !reflection.keywordList.isEmpty {
                    Text(reflection.keywordList.map { "#\($0)" }.joined(separator: "  "))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(Theme.accent)
                        .multilineTextAlignment(.leading)
                }
            }
            .foregroundStyle(.primary)
            .card()
            .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(reflection.isPinned ? "Unpin" : "Pin to top",
                   systemImage: reflection.isPinned ? "pin.slash" : "pin") {
                reflection.isPinned.toggle()
            }
            Menu("Move to folder", systemImage: "folder") {
                FolderChoices(current: reflection.folder) { reflection.folder = $0 }
            }
            Button("Edit", systemImage: "pencil", action: onOpen)
            Button("Delete", systemImage: "trash", role: .destructive) {
                context.delete(reflection)
            }
        }
    }

    private var dateLine: some View {
        let date = reflection.createdAt.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
        let place = showsFolder ? reflection.folder.map { " · \($0.path)" } ?? "" : ""
        return Text(date + place)
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
    }
}

/// Menu items for choosing a folder: none, each top-level folder, and the folders inside them.
struct FolderChoices: View {
    let current: ReflectionFolder?
    var choose: (ReflectionFolder?) -> Void

    @Query(sort: \ReflectionFolder.name) private var folders: [ReflectionFolder]

    var body: some View {
        Button {
            choose(nil)
        } label: {
            if current == nil { Label("No folder", systemImage: "checkmark") } else { Text("No folder") }
        }
        ForEach(folders.filter { $0.parent == nil }) { folder in
            item(folder)
            ForEach(folder.sortedSubfolders) { subfolder in
                item(subfolder)
            }
        }
    }

    private func item(_ folder: ReflectionFolder) -> some View {
        Button {
            choose(folder)
        } label: {
            if current === folder { Label(folder.path, systemImage: "checkmark") } else { Text(folder.path) }
        }
    }
}

/// What the editor was opened for. A nil reflection means a new one, filed in `folder` to start with.
struct ReflectionTarget: Identifiable {
    let id = UUID()
    let reflection: Reflection?
    var folder: ReflectionFolder?
}

// MARK: - Editor

/// Write a new reflection, or reread, change or delete an earlier one.
struct ReflectionEditor: View {
    let reflection: Reflection?
    var startingFolder: ReflectionFolder?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var text = ""
    @State private var keywords = ""
    @State private var folder: ReflectionFolder?
    @State private var isPinned = false
    @State private var loaded = false
    @State private var confirmingDelete = false
    @State private var namingFolder = false
    @State private var newFolderName = ""
    @State private var prompt = ReflectionPrompts.all.randomElement() ?? ""
    @FocusState private var writing: Bool

    private var trimmedText: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespaces) }
    private var tidiedKeywords: String { Reflection.keywords(from: keywords).joined(separator: ", ") }

    private var hasChanges: Bool {
        guard let reflection else { return !trimmedText.isEmpty || !trimmedTitle.isEmpty }
        return trimmedText != reflection.text || trimmedTitle != reflection.title
            || tidiedKeywords != reflection.keywords || folder !== reflection.folder || isPinned != reflection.isPinned
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Text((reflection?.createdAt ?? .now).formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute()))
                    if isPinned {
                        Image(systemName: "pin.fill")
                            .foregroundStyle(Theme.warm)
                            .accessibilityLabel("Pinned")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 5)

                TextField("Title (optional)", text: $title)
                    .font(.title3.weight(.semibold))
                    .padding(.horizontal, 5)
                    .submitLabel(.next)
                    .onSubmit { writing = true }

                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(prompt)
                            .font(.system(.body, design: .serif))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                    }
                    TextEditor(text: $text)
                        .font(.system(.body, design: .serif))
                        .lineSpacing(4)
                        .scrollContentBackground(.hidden)
                        .focused($writing)
                }

                VStack(spacing: 0) {
                    HStack(spacing: 12) {
                        Image(systemName: "folder")
                            .foregroundStyle(Theme.accent)
                            .frame(width: 24)
                        Menu {
                            FolderChoices(current: folder) { folder = $0 }
                            Divider()
                            Button("New folder…", systemImage: "folder.badge.plus") {
                                newFolderName = ""
                                namingFolder = true
                            }
                        } label: {
                            HStack {
                                Text(folder?.path ?? "No folder")
                                    .foregroundStyle(folder == nil ? .secondary : .primary)
                                    .lineLimit(1)
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.footnote)
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.vertical, 12)

                    Divider()

                    HStack(spacing: 12) {
                        Image(systemName: "number")
                            .foregroundStyle(Theme.accent)
                            .frame(width: 24)
                        TextField("Keywords, separated by commas", text: $keywords)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    .padding(.vertical, 12)
                }
                .padding(.horizontal, 14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
            .background(Theme.background)
            .navigationTitle(reflection == nil ? "New reflection" : "Reflection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Menu("More", systemImage: "ellipsis.circle") {
                        Button(isPinned ? "Unpin" : "Pin to top", systemImage: isPinned ? "pin.slash" : "pin") {
                            isPinned.toggle()
                        }
                        if reflection != nil {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                confirmingDelete = true
                            }
                        }
                    }
                    Button("Save", action: save)
                        .fontWeight(.semibold)
                        .disabled(trimmedText.isEmpty && trimmedTitle.isEmpty)
                }
            }
            .confirmationDialog("Delete this reflection?", isPresented: $confirmingDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    if let reflection { context.delete(reflection) }
                    dismiss()
                }
            }
            .alert("New folder", isPresented: $namingFolder) {
                TextField("Name", text: $newFolderName)
                Button("Create") {
                    let name = newFolderName.trimmingCharacters(in: .whitespaces)
                    guard !name.isEmpty else { return }
                    let new = ReflectionFolder(name: name, parent: nil)
                    context.insert(new)
                    folder = new
                }
                Button("Cancel", role: .cancel) {}
            }
        }
        // Swiping the sheet away must not lose what was written.
        .interactiveDismissDisabled(hasChanges)
        .onAppear {
            guard !loaded else { return }
            loaded = true
            title = reflection?.title ?? ""
            text = reflection?.text ?? ""
            keywords = reflection?.keywords ?? ""
            folder = reflection?.folder ?? startingFolder
            isPinned = reflection?.isPinned ?? false
            writing = reflection == nil
        }
    }

    private func save() {
        let entry = reflection ?? {
            let new = Reflection(text: "")
            context.insert(new)
            return new
        }()
        if entry.text != trimmedText || entry.title != trimmedTitle {
            entry.updatedAt = .now
        }
        entry.title = trimmedTitle
        entry.text = trimmedText
        entry.keywords = tidiedKeywords
        entry.folder = folder
        entry.isPinned = isPinned
        try? context.save()
        dismiss()
    }
}
