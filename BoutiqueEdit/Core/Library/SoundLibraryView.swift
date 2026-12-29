import SwiftUI
import AppKit

/// Library dialog: banks of 8 x 8 slots and search by name and tag on the left; on the right the active sound and the
/// name and tags of the selected slot with save, load and delete. Sounds can be moved by dragging.
struct SoundLibraryView: View {
    @EnvironmentObject var model: AppModel
    /// The module whose sounds are loaded and saved.
    let module: any SynthModule
    @ObservedObject var part: ParameterStore
    @Environment(\.dismiss) private var dismiss

    @State private var bankID: UUID?
    @State private var selectedIndex: Int?
    @State private var searchText = ""
    @State private var draftName = ""
    @State private var draftTags: [String] = []
    @State private var tagInput = ""
    @FocusState private var tagFieldFocused: Bool
    /// Highlighted row of the suggestion list (keyboard), and whether Escape has hidden the list.
    @State private var suggestionIndex: Int?
    @State private var suggestionsHidden = false
    /// Switch of bank or slot that waits for the answer to the "discard changes" question.
    @State private var pendingSwitch: Switch?
    @State private var confirmDiscard = false

    private enum Switch {
        case slot(bankID: UUID, index: Int, thenLoad: Bool)
        case bank(UUID)
    }
    @State private var bankNameDraft = ""
    @State private var confirmOverwrite = false
    @State private var confirmDelete = false
    @State private var confirmDeleteBank = false
    @State private var renamingBank = false

    private var library: SoundLibrary { module.library }

    private var currentBank: SoundBank? {
        guard let id = bankID else { return nil }
        return library.bank(id: id)
    }

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var selectedSound: Sound? {
        guard let bank = currentBank, let index = selectedIndex, bank.slots.indices.contains(index) else { return nil }
        return bank.slots[index]
    }

    private var trimmedName: String {
        draftName.trimmingCharacters(in: .whitespaces)
    }

    /// Name used when saving: the text field, or "Untitled" if it is empty.
    private var saveName: String {
        trimmedName.isEmpty ? "Untitled" : trimmedName
    }

    private var bankBinding: Binding<UUID> {
        Binding(
            get: { bankID ?? library.banks.first?.id ?? UUID() },
            set: { newID in requestSwitch(.bank(newID)) }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            HStack(spacing: 0) {
                VStack(spacing: 0) {
                    if !isSearching {
                        bankBar
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                    }
                    if isSearching {
                        resultsList
                    } else if let bank = currentBank {
                        slotGrid(bank)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 20)
                    } else {
                        Spacer()
                    }
                }
                Divider()
                sidePanel
                    .frame(width: 220)
            }
        }
        .frame(width: 1120, height: 640)
        .onAppear { setup() }
        .alert("Library", isPresented: Binding(
            get: { library.lastError != nil },
            set: { _ in library.lastError = nil }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(library.lastError ?? "")
        }
    }

    // MARK: - Header and banks

    private var header: some View {
        HStack(spacing: 12) {
            TextField("Search name or tag", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 240)
            Spacer()
            Button("Done") { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var bankBar: some View {
        HStack(spacing: 10) {
            Picker("Bank", selection: bankBinding) {
                ForEach(library.banks) { bank in
                    Text(bank.name).tag(bank.id)
                }
            }
            .labelsHidden()
            .fixedSize()
            Menu {
                Button("New Bank") { newBank() }
                Button("Rename Bank…") {
                    bankNameDraft = currentBank?.name ?? ""
                    renamingBank = true
                }
                Button("Delete Bank…", role: .destructive) { confirmDeleteBank = true }
                    .disabled(library.banks.count <= 1)
            } label: {
                Image(systemName: "ellipsis.circle")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            Spacer()
        }
        .alert("Rename Bank", isPresented: $renamingBank) {
            TextField("Name", text: $bankNameDraft)
            Button("Rename") {
                let name = bankNameDraft.trimmingCharacters(in: .whitespaces)
                if let id = bankID, !name.isEmpty { library.renameBank(id, to: name) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Delete bank “\(currentBank?.name ?? "")” with all of its sounds?",
                            isPresented: $confirmDeleteBank, titleVisibility: .visible) {
            Button("Delete Bank", role: .destructive) { deleteCurrentBank() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    // MARK: - Slot grid

    /// The 8 x 8 grid; the cells share the available width and height equally.
    private func slotGrid(_ bank: SoundBank) -> some View {
        let spacing: CGFloat = 6
        let count = CGFloat(SoundBank.columns)
        return GeometryReader { geo in
            let cell = CGSize(width: max(0, (geo.size.width - spacing * (count - 1)) / count),
                              height: max(0, (geo.size.height - spacing * (count - 1)) / count))
            VStack(spacing: spacing) {
                ForEach(0..<SoundBank.columns, id: \.self) { row in
                    HStack(spacing: spacing) {
                        ForEach(0..<SoundBank.columns, id: \.self) { column in
                            slotCell(bank, row * SoundBank.columns + column, size: cell)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotCell(_ bank: SoundBank, _ index: Int, size: CGSize) -> some View {
        let cell = slotCellBody(bank, index, size: size)
        if bank.slots[index] != nil {
            cell.draggable("\(index)")
        } else {
            cell
        }
    }

    private func slotCellBody(_ bank: SoundBank, _ index: Int, size: CGSize) -> some View {
        let sound = bank.slots[index]
        let isSelected = selectedIndex == index
        let isLoaded = part.loaded?.bankID == bank.id && part.loaded?.index == index
        return VStack(alignment: .leading, spacing: 2) {
            Text(SoundBank.slotLabel(index))
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(sound == nil ? AnyShapeStyle(.secondary) : AnyShapeStyle(SoundDisplay.inkColor.opacity(0.6)))
            Text(sound?.name ?? "")
                .font(.system(size: 11))
                .foregroundStyle(SoundDisplay.inkColor)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        // Slots with a sound look like the sound display: light blue with a soft inner shadow.
        .background(sound == nil ? Color.secondary.opacity(0.07) : SoundDisplay.screenColor)
        .overlay {
            if sound != nil {
                Rectangle()
                    .strokeBorder(Color.black.opacity(0.10), lineWidth: 4)
                    .blur(radius: 4)
                    .allowsHitTesting(false)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
        )
        .overlay(alignment: .topTrailing) {
            if isLoaded {
                Circle()
                    .fill(Color.green)
                    .frame(width: 8, height: 8)
                    .padding(5)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            requestSwitch(.slot(bankID: bank.id, index: index, thenLoad: true))
        }
        .onTapGesture {
            requestSwitch(.slot(bankID: bank.id, index: index, thenLoad: false))
        }
        .dropDestination(for: String.self) { items, _ in
            handleDrop(items, to: index, in: bank)
        }
    }

    // MARK: - Search results

    private var resultsList: some View {
        let hits = library.search(searchText)
        return Group {
            if hits.isEmpty {
                Text("No sounds found")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(hits) { hit in
                            hitRow(hit)
                            Divider()
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                }
            }
        }
    }

    private func hitRow(_ hit: SoundHit) -> some View {
        let isSelected = hit.bankID == bankID && hit.index == selectedIndex
        return HStack(spacing: 10) {
            Text(hit.sound.name)
                .fontWeight(.semibold)
            if !hit.sound.tags.isEmpty {
                Text(hit.sound.tags.joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(hit.bankName) · \(SoundBank.slotLabel(hit.index))")
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(isSelected ? Color.accentColor.opacity(0.25) : Color.clear)
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            requestSwitch(.slot(bankID: hit.bankID, index: hit.index, thenLoad: true))
        }
        .onTapGesture {
            requestSwitch(.slot(bankID: hit.bankID, index: hit.index, thenLoad: false))
        }
    }

    // MARK: - Side panel

    /// Right column: active sound, name field of the selected slot, tags, save, load and (at the bottom) delete.
    private var sidePanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Active Sound")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(part.loaded?.name ?? "Untitled")
                    .font(.headline)
                    .lineLimit(2)
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text(selectedIndex.map { "Selected Slot \(SoundBank.slotLabel($0))" } ?? "No slot selected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Sound name", text: $draftName)
                    .textFieldStyle(.roundedBorder)
                    .disabled(selectedIndex == nil)
            }

            tagEditor
                .zIndex(1)

            Button {
                save()
            } label: {
                Text("Save to selected Slot")
                    .frame(maxWidth: .infinity)
            }
            .disabled(selectedIndex == nil)

            Divider()

            Button {
                load()
            } label: {
                Text("Load")
                    .frame(maxWidth: .infinity)
            }
            .keyboardShortcut(.defaultAction)
            .disabled(selectedSound == nil)

            Spacer(minLength: 0)

            Button("Delete…", role: .destructive) { confirmDelete = true }
                .disabled(selectedSound == nil)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .confirmationDialog("Discard unsaved changes?", isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button("Discard Changes", role: .destructive) {
                if let target = pendingSwitch { perform(target) }
                pendingSwitch = nil
            }
            Button("Cancel", role: .cancel) { pendingSwitch = nil }
        } message: {
            Text("The name or tags of the selected slot were changed but not saved.")
        }
        .confirmationDialog("Overwrite “\(selectedSound?.name ?? "")”?",
                            isPresented: $confirmOverwrite, titleVisibility: .visible) {
            Button("Overwrite", role: .destructive) { performSave() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The slot already holds a sound. It will be replaced.")
        }
        .confirmationDialog("Delete “\(selectedSound?.name ?? "")”?",
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteSelected() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    /// Tags of the selected slot: input field with autocomplete from the tag catalog (Return or comma adds a tag) and
/// removable chips. Saved with the sound.
    private var tagEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Tags")
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("Add tag", text: $tagInput)
                .textFieldStyle(.roundedBorder)
                .onSubmit { submitTag() }
                .onChange(of: tagInput) { _, value in
                    suggestionIndex = nil
                    suggestionsHidden = false
                    if value.contains(",") { addTags() }
                }
                .onKeyPress(.downArrow) { moveSuggestion(by: 1) }
                .onKeyPress(.upArrow) { moveSuggestion(by: -1) }
                .onKeyPress(.escape) {
                    guard showsSuggestions else { return .ignored }
                    suggestionsHidden = true
                    suggestionIndex = nil
                    return .handled
                }
                .focused($tagFieldFocused)
                .disabled(selectedIndex == nil)
                // Dropdown overlaying the content below the field.
                .overlay(alignment: .topLeading) {
                    if showsSuggestions {
                        suggestionList.offset(y: 26)
                    }
                }
                .zIndex(1)
            TagFlowLayout(spacing: 4) {
                ForEach(draftTags, id: \.self) { tag in
                    TagChip(text: tag) { draftTags.removeAll { $0 == tag } }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .topLeading)
            .padding(6)
            .background(RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(0.07)))
        }
    }

    /// Autocomplete below the input field: catalog tags that are not set yet and contain the typed text (tags starting
    /// with it first). Only offered once at least three characters are typed.
    private var tagSuggestions: [String] {
        let query = tagInput.trimmingCharacters(in: .whitespaces)
        guard selectedIndex != nil, query.count >= 3 else { return [] }
        let set = Set(draftTags.map { $0.lowercased() })
        let candidates = library.tagCatalog.filter { tag in
            !set.contains(tag.lowercased()) && tag.localizedCaseInsensitiveContains(query)
        }
        let prefixed = candidates.filter { $0.range(of: query, options: [.caseInsensitive, .anchored]) != nil }
        let others = candidates.filter { !prefixed.contains($0) }
        return Array((prefixed + others).prefix(5))
    }

    private var showsSuggestions: Bool {
        tagFieldFocused && !suggestionsHidden && !tagSuggestions.isEmpty
    }

    /// Arrow keys move the highlight through the suggestion list (up from the first row leaves the list).
    private func moveSuggestion(by step: Int) -> KeyPress.Result {
        guard showsSuggestions else { return .ignored }
        let count = tagSuggestions.count
        let next = (suggestionIndex ?? (step > 0 ? -1 : count)) + step
        suggestionIndex = (0..<count).contains(next) ? next : nil
        return .handled
    }

    /// Return: takes the highlighted suggestion, otherwise the typed text.
    private func submitTag() {
        let suggestions = tagSuggestions
        if let index = suggestionIndex, suggestions.indices.contains(index) {
            pickSuggestion(suggestions[index])
        } else {
            addTags()
        }
        tagFieldFocused = true
    }

    private func pickSuggestion(_ tag: String) {
        addTag(tag)
        tagInput = ""
        tagFieldFocused = true
    }

    private var suggestionList: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(tagSuggestions.enumerated()), id: \.element) { row, tag in
                Button {
                    pickSuggestion(tag)
                } label: {
                    Text(tag)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(suggestionIndex == row ? Color.accentColor.opacity(0.35) : Color.clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .background(RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .windowBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1))
        .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
    }

    /// Adds the typed text as tag(s); commas separate several tags, duplicates are ignored.
    private func addTags() {
        for part in tagInput.split(separator: ",") {
            addTag(part.trimmingCharacters(in: .whitespaces))
        }
        tagInput = ""
    }

    private func addTag(_ tag: String) {
        guard !tag.isEmpty, !draftTags.contains(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) else { return }
        draftTags.append(tag)
    }

    // MARK: - Actions

    /// Starts on the slot of the sound loaded in the part, otherwise on the first free slot of the first bank.
    private func setup() {
        if let loaded = part.loaded, library.bank(id: loaded.bankID) != nil {
            select(loaded.index, in: loaded.bankID)
        } else {
            selectBank(library.banks.first?.id)
        }
    }

    /// Selects a bank and its first free slot.
    private func selectBank(_ id: UUID?) {
        bankID = id
        selectedIndex = id.flatMap { library.bank(id: $0)?.firstFreeSlot }
        syncDraftName()
    }

    /// Name and tags a slot starts with in the editor: those of its sound; for an empty slot those of the active sound
    /// ("Untitled" and no tags if there is none).
    private var slotDefaults: (name: String, tags: [String]) {
        let source = selectedSound ?? part.loaded.flatMap { library.sound(bankID: $0.bankID, index: $0.index) }
        return (selectedSound?.name ?? part.loaded?.name ?? "Untitled", source?.tags ?? [])
    }

    /// True if name or tags were edited since the slot was selected or last saved.
    private var hasUnsavedChanges: Bool {
        guard selectedIndex != nil else { return false }
        let defaults = slotDefaults
        return saveName != defaults.name || draftTags != defaults.tags
            || !tagInput.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Fills the name field and the tags with the defaults of the selected slot.
    private func syncDraftName() {
        let defaults = slotDefaults
        draftName = defaults.name
        draftTags = defaults.tags
        tagInput = ""
    }

    /// Switches bank or slot; asks first if there are unsaved changes.
    private func requestSwitch(_ target: Switch) {
        if case .slot(let id, let index, _) = target, id == bankID, index == selectedIndex {
            if case .slot(_, _, true) = target { load() }
            return
        }
        if hasUnsavedChanges {
            pendingSwitch = target
            confirmDiscard = true
        } else {
            perform(target)
        }
    }

    private func perform(_ target: Switch) {
        switch target {
        case .slot(let id, let index, let thenLoad):
            select(index, in: id)
            if thenLoad { load() }
        case .bank(let id):
            selectBank(id)
        }
    }

    private func select(_ index: Int, in id: UUID) {
        bankID = id
        selectedIndex = index
        syncDraftName()
    }

    private func load() {
        guard let id = bankID, let index = selectedIndex, selectedSound != nil else { return }
        module.loadSound(bankID: id, index: index)
        dismiss()
    }

    private func save() {
        // Saving back to the slot the active sound came from needs no confirmation.
        let isActiveSlot = part.loaded?.bankID == bankID && part.loaded?.index == selectedIndex
        if selectedSound != nil && !isActiveSlot {
            confirmOverwrite = true
        } else {
            performSave()
        }
    }

    private func performSave() {
        guard let id = bankID, let index = selectedIndex else { return }
        addTags()
        module.saveSound(name: saveName, tags: draftTags, bankID: id, index: index)
    }

    private func deleteSelected() {
        guard let id = bankID, let index = selectedIndex else { return }
        model.deleteSound(bankID: id, index: index)
        syncDraftName()
    }

    private func newBank() {
        let id = library.addBank(named: "Bank \(library.banks.count + 1)")
        bankBinding.wrappedValue = id
    }

    private func deleteCurrentBank() {
        guard let id = bankID else { return }
        model.deleteBank(id)
        selectBank(library.banks.first?.id)
    }

    private func handleDrop(_ items: [String], to target: Int, in bank: SoundBank) -> Bool {
        guard let item = items.first, let source = Int(item),
              (0..<SoundBank.capacity).contains(source), source != target,
              bank.slots[source] != nil else { return false }
        model.moveSound(bankID: bank.id, from: source, to: target)
        selectedIndex = target
        return true
    }
}
