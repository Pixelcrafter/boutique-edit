import SwiftUI

/// A device module: everything the shared app needs to host the editor of one synthesizer. Modules are built in;
/// the app creates them at start (see `AppModel`) and shows the editor of the active one.
///
/// Shared by all modules: MIDI connection, sound library with tags, MIDI monitor, sound display and the look of the
/// controls. Specific to a module: parameters, state, editor pages and the rest of the header area.
protocol SynthModule: AnyObject {
    /// Stable identifier, also used for storage ("jd08").
    var id: String { get }
    /// Name in the sidebar ("Roland JD-08").
    var name: String { get }
    /// Short name in the title bar of the sound display ("JD-08").
    var shortName: String { get }
    /// Part of the MIDI port names by which the device is recognized.
    var midiPortName: String { get }
    /// Text of the sound display help for the send button.
    var sendDescription: String { get }

    /// The sounds of this device (own banks, shared tag catalog).
    var library: SoundLibrary { get }

    /// Title of the part/slot selection in the sound display (nil: the device has no parts).
    var partTitle: String? { get }
    /// Content of the popover behind the part title.
    func makePartSettings() -> AnyView?
    /// Parameter stores that can hold a loaded library sound (one per part).
    var soundStores: [ParameterStore] { get }
    /// The store of the part that sound display and library work on.
    var activeStore: ParameterStore { get }

    /// The whole editor: header area (with the shared `SoundDisplay`) and the pages.
    func makeEditor() -> AnyView

    /// Handles a control change from the device and returns the text for the MIDI monitor.
    func handleControlChange(channel: Int, cc: UInt8, value: Int) -> String
    func handlePitchBend(channel: Int, value: Int)

    /// Sound handling for the active part (sound display and library dialog). The defaults below work on
    /// `activeStore` (its `soundJSON` / `applySoundJSON`) and need no module code.
    func loadSound(bankID: UUID, index: Int)
    func saveSound(name: String, tags: [String], bankID: UUID, index: Int)
    func stepSound(_ delta: Int)
    /// Sends the sound that was just loaded into the active store to the device.
    func sendLoadedSound()
    /// Sends all sound parameters of the active part to the device.
    func sendAllValues()
}

extension SynthModule {
    /// Loads a sound into the active store and sends its values to the device.
    func loadSound(bankID: UUID, index: Int) {
        let store = activeStore
        guard let sound = library.sound(bankID: bankID, index: index),
              store.applySoundJSON(sound.data) else { return }
        store.loaded = LoadedSound(bankID: bankID, index: index, name: sound.name, data: sound.data)
        sendLoadedSound()
    }

    /// Saves the current settings with name and tags to a slot (an existing sound there keeps its id).
    func saveSound(name: String, tags: [String], bankID: UUID, index: Int) {
        let store = activeStore
        let existing = library.sound(bankID: bankID, index: index)
        guard let data = store.soundJSON() else { return }
        let sound = Sound(id: existing?.id ?? UUID(), name: name, tags: tags, data: data)
        library.setSound(sound, bankID: bankID, index: index)
        store.loaded = LoadedSound(bankID: bankID, index: index, name: name, data: data)
    }

    /// Loads the previous (-1) or next (+1) sound of the library; wraps around at the ends.
    func stepSound(_ delta: Int) {
        let slots = library.occupiedSlots()
        guard !slots.isEmpty else { return }
        var position: Int
        if let loaded = activeStore.loaded,
           let current = slots.firstIndex(where: { $0.bankID == loaded.bankID && $0.index == loaded.index }) {
            position = current + delta
        } else {
            position = delta > 0 ? 0 : slots.count - 1
        }
        position = (position % slots.count + slots.count) % slots.count
        loadSound(bankID: slots[position].bankID, index: slots[position].index)
    }
}
