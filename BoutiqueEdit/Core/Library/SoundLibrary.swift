// SoundLibrary.swift
// Local sound library: banks of 8 x 8 slots, stored as one JSON file per bank in Application Support. Every device
// module has its own library (own folder); the tag catalog is shared by all modules (`TagCatalog`).

import Foundation
import Combine

struct Sound: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var tags: [String] = []
    /// Parameter values; only the module of the device knows their structure.
    var data: JSONValue
}

/// A bank with 8 x 8 slots; a slot is either empty (nil) or holds a sound.
struct SoundBank: Codable, Identifiable, Equatable {
    static let columns = 8
    static let capacity = 64

    var formatVersion = 2
    /// The device module the bank belongs to.
    var moduleID: String
    var id = UUID()
    var name: String
    var order: Int
    var slots: [Sound?]

    init(moduleID: String, name: String, order: Int) {
        self.moduleID = moduleID
        self.name = name
        self.order = order
        self.slots = Array(repeating: nil, count: SoundBank.capacity)
    }

    /// Roland-style slot label: row-column, e.g. "3-5".
    static func slotLabel(_ index: Int) -> String {
        "\(index / columns + 1)-\(index % columns + 1)"
    }

    var firstFreeSlot: Int? { slots.firstIndex(where: { $0 == nil }) }
}

/// The sound a part has loaded or saved last, with the values at that moment (to detect later edits).
struct LoadedSound: Equatable {
    var bankID: UUID
    var index: Int
    var name: String
    var data: JSONValue
}

struct SoundHit: Identifiable {
    let bankID: UUID
    let bankName: String
    let index: Int
    let sound: Sound
    var id: String { "\(bankID.uuidString)-\(index)" }
}

/// Catalog of all tags ever assigned, shared by the libraries of all modules, sorted alphabetically.
/// Tags stay in the catalog when no sound uses them anymore.
final class TagCatalog: ObservableObject {
    @Published private(set) var tags: [String] = []
    @Published var lastError: String?

    private let url: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = support.appendingPathComponent("BoutiqueEdit", isDirectory: true)
            .appendingPathComponent("Library", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        url = directory.appendingPathComponent("tags.json")
        guard let data = try? Data(contentsOf: url) else { return }
        do {
            tags = try JSONDecoder().decode([String].self, from: data)
        } catch {
            lastError = "Could not read tags.json: \(error.localizedDescription)"
        }
    }

    /// Adds tags to the catalog (case-insensitive, no duplicates).
    func register(_ newTags: [String]) {
        var known = Set(tags.map { $0.lowercased() })
        var added = false
        for tag in newTags {
            let trimmed = tag.trimmingCharacters(in: .whitespaces)
            if !trimmed.isEmpty && known.insert(trimmed.lowercased()).inserted {
                tags.append(trimmed)
                added = true
            }
        }
        guard added else { return }
        tags.sort { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        do {
            try encoder.encode(tags).write(to: url, options: .atomic)
        } catch {
            lastError = "Could not save the tag catalog: \(error.localizedDescription)"
        }
    }
}

/// The sounds of one device module.
final class SoundLibrary: ObservableObject {
    @Published private(set) var banks: [SoundBank] = []
    @Published var lastError: String?

    let moduleID: String
    private let tags: TagCatalog
    private let directory: URL
    private var cancellable: AnyCancellable?

    /// All tags known to the app (shared by all modules).
    var tagCatalog: [String] { tags.tags }

    init(moduleID: String, tags: TagCatalog) {
        self.moduleID = moduleID
        self.tags = tags
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = support.appendingPathComponent("BoutiqueEdit", isDirectory: true)
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent(moduleID, isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        // Tag changes (also from other modules) redraw the views of this library.
        cancellable = tags.objectWillChange.sink { [weak self] _ in self?.objectWillChange.send() }
        load()
        if banks.isEmpty {
            addBank(named: "Bank 1")
        }
        // Tags of existing sounds always belong to the catalog.
        registerTags(banks.flatMap { $0.slots.compactMap { $0 }.flatMap(\.tags) })
    }

    // MARK: - Lookup

    func bank(id: UUID) -> SoundBank? {
        banks.first(where: { $0.id == id })
    }

    func sound(bankID: UUID, index: Int) -> Sound? {
        guard let bank = bank(id: bankID), bank.slots.indices.contains(index) else { return nil }
        return bank.slots[index]
    }

    /// Case-insensitive search over names and tags; every word has to match the name or a tag.
    func search(_ query: String) -> [SoundHit] {
        let words = query.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        guard !words.isEmpty else { return [] }
        var hits: [SoundHit] = []
        for bank in banks {
            for (index, slot) in bank.slots.enumerated() {
                guard let sound = slot else { continue }
                let matches = words.allSatisfy { word in
                    sound.name.localizedCaseInsensitiveContains(word)
                        || sound.tags.contains(where: { $0.localizedCaseInsensitiveContains(word) })
                }
                if matches {
                    hits.append(SoundHit(bankID: bank.id, bankName: bank.name, index: index, sound: sound))
                }
            }
        }
        return hits
    }

    /// All occupied slots in library order (for previous/next navigation).
    func occupiedSlots() -> [(bankID: UUID, index: Int)] {
        var result: [(bankID: UUID, index: Int)] = []
        for bank in banks {
            for (index, slot) in bank.slots.enumerated() where slot != nil {
                result.append((bank.id, index))
            }
        }
        return result
    }

    // MARK: - Changes

    @discardableResult
    func addBank(named name: String) -> UUID {
        let order = (banks.map { $0.order }.max() ?? -1) + 1
        let bank = SoundBank(moduleID: moduleID, name: name, order: order)
        banks.append(bank)
        persist(bank)
        return bank.id
    }

    func renameBank(_ id: UUID, to name: String) {
        update(id) { $0.name = name }
    }

    func deleteBank(_ id: UUID) {
        guard banks.count > 1, let index = banks.firstIndex(where: { $0.id == id }) else { return }
        let bank = banks.remove(at: index)
        do {
            try FileManager.default.removeItem(at: fileURL(for: bank))
        } catch {
            lastError = "Could not delete the bank file: \(error.localizedDescription)"
        }
    }

    func setSound(_ sound: Sound?, bankID: UUID, index: Int) {
        guard (0..<SoundBank.capacity).contains(index) else { return }
        update(bankID) { $0.slots[index] = sound }
        if let sound { registerTags(sound.tags) }
    }

    func registerTags(_ newTags: [String]) {
        tags.register(newTags)
    }

    /// Swaps two slots of a bank (moves a sound to an empty slot, or exchanges two sounds).
    func swapSlots(bankID: UUID, _ a: Int, _ b: Int) {
        guard (0..<SoundBank.capacity).contains(a), (0..<SoundBank.capacity).contains(b) else { return }
        update(bankID) { $0.slots.swapAt(a, b) }
    }

    private func update(_ id: UUID, _ change: (inout SoundBank) -> Void) {
        guard let index = banks.firstIndex(where: { $0.id == id }) else { return }
        change(&banks[index])
        persist(banks[index])
    }

    // MARK: - Storage

    private func fileURL(for bank: SoundBank) -> URL {
        directory.appendingPathComponent("bank-\(bank.id.uuidString).json")
    }

    private func persist(_ bank: SoundBank) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(bank)
            try data.write(to: fileURL(for: bank), options: .atomic)
        } catch {
            lastError = "Could not save the library: \(error.localizedDescription)"
        }
    }

    private func load() {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        var loaded: [SoundBank] = []
        for file in files where file.pathExtension == "json" && file.lastPathComponent.hasPrefix("bank-") {
            do {
                var bank = try JSONDecoder().decode(SoundBank.self, from: Data(contentsOf: file))
                if bank.slots.count < SoundBank.capacity {
                    bank.slots += Array(repeating: nil, count: SoundBank.capacity - bank.slots.count)
                } else if bank.slots.count > SoundBank.capacity {
                    bank.slots = Array(bank.slots.prefix(SoundBank.capacity))
                }
                loaded.append(bank)
            } catch {
                lastError = "Could not read \(file.lastPathComponent): \(error.localizedDescription)"
            }
        }
        banks = loaded.sorted { ($0.order, $0.name) < ($1.order, $1.name) }
    }
}
