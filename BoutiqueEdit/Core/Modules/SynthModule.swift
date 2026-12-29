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

    /// The whole editor: header area (with the shared `SoundDisplay`) and the pages.
    func makeEditor() -> AnyView

    /// Handles a control change from the device and returns the text for the MIDI monitor.
    func handleControlChange(channel: Int, cc: UInt8, value: Int) -> String
    func handlePitchBend(channel: Int, value: Int)

    /// Sound handling for the active part (sound display and library dialog).
    func loadSound(bankID: UUID, index: Int)
    func saveSound(name: String, tags: [String], bankID: UUID, index: Int)
    func stepSound(_ delta: Int)
    func sendAllValues()
}
