// AppModel+Library.swift
// Loading, saving and managing sounds of the library for a part.

import Foundation

extension AppModel {
    private var allParts: [PartState] { [partA, partB] }

    /// Loads a sound into the part and sends all of its values to the device.
    func loadSound(bankID: UUID, index: Int, part: PartState) {
        guard let sound = library.sound(bankID: bankID, index: index) else { return }
        part.apply(sound.data)
        part.loaded = LoadedSound(bankID: bankID, index: index, name: sound.name, data: part.soundData())
        sendAllValues(part: part, full: true)
    }

    /// Saves the current settings of the part to a slot (an existing sound there keeps its id and tags).
    func saveSound(name: String, bankID: UUID, index: Int, part: PartState) {
        let existing = library.sound(bankID: bankID, index: index)
        let data = part.soundData()
        let sound = Sound(id: existing?.id ?? UUID(), name: name, tags: existing?.tags ?? [], data: data)
        library.setSound(sound, bankID: bankID, index: index)
        part.loaded = LoadedSound(bankID: bankID, index: index, name: name, data: data)
    }

    func renameSound(bankID: UUID, index: Int, name: String) {
        guard var sound = library.sound(bankID: bankID, index: index) else { return }
        sound.name = name
        library.setSound(sound, bankID: bankID, index: index)
        for part in allParts where part.loaded?.bankID == bankID && part.loaded?.index == index {
            part.loaded?.name = name
        }
    }

    func deleteSound(bankID: UUID, index: Int) {
        library.setSound(nil, bankID: bankID, index: index)
        for part in allParts where part.loaded?.bankID == bankID && part.loaded?.index == index {
            part.loaded = nil
        }
    }

    /// Moves a sound to another slot of the same bank; an occupied target is exchanged.
    func moveSound(bankID: UUID, from source: Int, to target: Int) {
        library.swapSlots(bankID: bankID, source, target)
        for part in allParts {
            guard let loaded = part.loaded, loaded.bankID == bankID else { continue }
            if loaded.index == source {
                part.loaded?.index = target
            } else if loaded.index == target {
                part.loaded?.index = source
            }
        }
    }

    func deleteBank(_ id: UUID) {
        library.deleteBank(id)
        for part in allParts where part.loaded?.bankID == id {
            part.loaded = nil
        }
    }

    /// Loads the previous (-1) or next (+1) sound of the library; wraps around at the ends.
    func stepSound(_ delta: Int, part: PartState) {
        let slots = library.occupiedSlots()
        guard !slots.isEmpty else { return }
        var position: Int
        if let loaded = part.loaded,
           let current = slots.firstIndex(where: { $0.bankID == loaded.bankID && $0.index == loaded.index }) {
            position = current + delta
        } else {
            position = delta > 0 ? 0 : slots.count - 1
        }
        position = (position % slots.count + slots.count) % slots.count
        loadSound(bankID: slots[position].bankID, index: slots[position].index, part: part)
    }
}
