import SwiftUI

/// Library dialog: banks of 8 x 8 slots, search by name and tag, load, save, rename, delete and move sounds.
struct SoundLibraryView: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var part: PartState
    @Environment(\.dismiss) private var dismiss

    @State private var bankID: UUID?
    @State private var selectedIndex: Int?
    @State private var searchText = ""
    @State private var draftName = ""
    @State private var bankNameDraft = ""
    @State private var confirmOverwrite = false
    @State private var confirmDelete = false
    @State private var confirmDeleteBank = false
    @State private var renamingBank = false

    private var library: SoundLibrary { model.library }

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

    private var bankBinding: Binding<UUID> {
        Binding(
            get: { bankID ?? library.banks.first?.id ?? UUID() },
            set: { newID in
                bankID = newID
                selectedIndex = library.bank(id: newID)?.firstFreeSlot
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            bankBar
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            if isSearching {
                resultsList
            } else if let bank = currentBank {
                slotGrid(bank)
                    .padding(.horizontal, 20)
                Spacer(minLength: 0)
            } else {
                Spacer()
            }
            Divider()
            footer
        }
        .frame(width: 760, height: 690)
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
            Text("Sound Library – Part \(model.selectedPart.rawValue)")
                .font(.headline)
            Spacer()
            TextField("Search name or tag", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 240)
            Button("Done") { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(12)
    }

    private var bankBar: some View {
        HStack(spacing: 10) {
            Picker("Bank", selection: bankBinding) {
                ForEach(library.banks) { bank in
                    Text(bank.name).tag(bank.id)
                }
            }
            .frame(width: 280)
            if let bank = currentBank {
                Text("\(bank.usedCount) / \(SoundBank.capacity) used")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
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
            .frame(width: 36)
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

    private func slotGrid(_ bank: SoundBank) -> some View {
        VStack(spacing: 6) {
            ForEach(0..<8, id: \.self) { row in
                HStack(spacing: 6) {
                    ForEach(0..<8, id: \.self) { column in
                        slotCell(bank, row * 8 + column)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func slotCell(_ bank: SoundBank, _ index: Int) -> some View {
        let cell = slotCellBody(bank, index)
        if bank.slots[index] != nil {
            cell.draggable("\(index)")
        } else {
            cell
        }
    }

    private func slotCellBody(_ bank: SoundBank, _ index: Int) -> some View {
        let sound = bank.slots[index]
        let isSelected = selectedIndex == index
        let isLoaded = part.loaded?.bankID == bank.id && part.loaded?.index == index
        return VStack(alignment: .leading, spacing: 2) {
            Text(SoundBank.slotLabel(index))
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.secondary)
            Text(sound?.name ?? "")
                .font(.system(size: 11))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(width: 84, height: 56, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.secondary.opacity(sound == nil ? 0.07 : 0.22)))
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
            select(index, in: bank.id)
            load()
        }
        .onTapGesture {
            select(index, in: bank.id)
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
                    LazyVStack(spacing: 2) {
                        ForEach(hits) { hit in
                            hitRow(hit)
                        }
                    }
                    .padding(.horizontal, 20)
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
        .background(RoundedRectangle(cornerRadius: 6).fill(isSelected ? Color.accentColor.opacity(0.25) : Color.clear))
        .contentShape(Rectangle())
        .onTapGesture(count: 2) {
            select(hit.index, in: hit.bankID)
            load()
        }
        .onTapGesture {
            select(hit.index, in: hit.bankID)
        }
    }

    // MARK: - Footer

    private var slotDescription: String {
        if let bank = currentBank, let index = selectedIndex {
            return "\(bank.name) · \(SoundBank.slotLabel(index))"
        }
        return "No slot selected"
    }

    private var footer: some View {
        HStack(spacing: 10) {
            TextField("Sound name", text: $draftName)
                .textFieldStyle(.roundedBorder)
                .frame(width: 240)
            Text(slotDescription)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
            Spacer()
            Button("Delete…", role: .destructive) { confirmDelete = true }
                .disabled(selectedSound == nil)
            Button("Rename") { rename() }
                .disabled(selectedSound == nil || trimmedName.isEmpty || trimmedName == selectedSound?.name)
            Button("Save Part \(model.selectedPart.rawValue)") { save() }
                .disabled(selectedIndex == nil || trimmedName.isEmpty)
            Button("Load") { load() }
                .keyboardShortcut(.defaultAction)
                .disabled(selectedSound == nil)
        }
        .padding(12)
        .confirmationDialog("Overwrite “\(selectedSound?.name ?? "")”?",
                            isPresented: $confirmOverwrite, titleVisibility: .visible) {
            Button("Overwrite", role: .destructive) { performSave() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The slot already holds a sound. It will be replaced by the current settings of Part \(model.selectedPart.rawValue).")
        }
        .confirmationDialog("Delete “\(selectedSound?.name ?? "")”?",
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteSelected() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This cannot be undone.")
        }
    }

    // MARK: - Actions

    private func setup() {
        if let loaded = part.loaded, library.bank(id: loaded.bankID) != nil {
            bankID = loaded.bankID
            selectedIndex = loaded.index
            draftName = loaded.name
        } else {
            let first = library.banks.first
            bankID = first?.id
            selectedIndex = first?.firstFreeSlot
            draftName = "New Sound"
        }
    }

    private func select(_ index: Int, in id: UUID) {
        bankID = id
        selectedIndex = index
        if let sound = library.sound(bankID: id, index: index) {
            draftName = sound.name
        }
    }

    private func load() {
        guard let id = bankID, let index = selectedIndex, selectedSound != nil else { return }
        model.loadSound(bankID: id, index: index, part: part)
        dismiss()
    }

    private func save() {
        if selectedSound != nil {
            confirmOverwrite = true
        } else {
            performSave()
        }
    }

    private func performSave() {
        guard let id = bankID, let index = selectedIndex, !trimmedName.isEmpty else { return }
        model.saveSound(name: trimmedName, bankID: id, index: index, part: part)
    }

    private func rename() {
        guard let id = bankID, let index = selectedIndex, !trimmedName.isEmpty else { return }
        model.renameSound(bankID: id, index: index, name: trimmedName)
    }

    private func deleteSelected() {
        guard let id = bankID, let index = selectedIndex else { return }
        model.deleteSound(bankID: id, index: index)
    }

    private func newBank() {
        let id = library.addBank(named: "Bank \(library.banks.count + 1)")
        bankBinding.wrappedValue = id
    }

    private func deleteCurrentBank() {
        guard let id = bankID else { return }
        model.deleteBank(id)
        let first = library.banks.first
        bankID = first?.id
        selectedIndex = first?.firstFreeSlot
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
