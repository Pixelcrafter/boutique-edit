import SwiftUI
import Combine

/// The Roland JX-08 module: the state of the single part, sending to the device and handling of incoming
/// control changes. First version: the parameter assignment still has to be checked on the device.
final class JX08Module: ObservableObject, SynthModule {
    let id = "jx08"
    let name = "Roland JX-08"
    let shortName = "JX-08"
    let midiPortName = "JX-08"
    let sendDescription = "Send all sound parameters to the JX-08"

    private let midi: MIDIManager
    let library: SoundLibrary

    /// The channel must match the MIDI channel setting of the JX-08.
    let state = JX08State(channel: 1)

    init(midi: MIDIManager, tags: TagCatalog) {
        self.midi = midi
        self.library = SoundLibrary(moduleID: "jx08", tags: tags)
        state.sendHandler = { [weak self] cc, value in
            guard let self = self else { return }
            self.midi.sendCC(channel: self.state.channel, cc: cc, value: value)
        }
    }

    // MARK: - SynthModule

    /// The sound display shows the MIDI channel instead of a part; a click opens the channel setting.
    var partTitle: String? { "Ch \(state.channel)" }

    func makePartSettings() -> AnyView? {
        AnyView(JX08ChannelView(state: state))
    }

    var soundStores: [ParameterStore] { [state] }
    var activeStore: ParameterStore { state }

    func makeEditor() -> AnyView {
        AnyView(JX08EditorView(module: self))
    }

    func handlePitchBend(channel: Int, value: Int) {}

    func handleControlChange(channel: Int, cc: UInt8, value: Int) -> String {
        let definition = JX08ParameterMap.byCC[cc]
        if channel == state.channel, let definition = definition, definition.jx08Section != .performance {
            state.values[cc] = value
        }
        return MonitorLine.controlChange(channel: channel, cc: cc, label: definition?.label, value: value)
    }

    // MARK: - Sounds of the library (loading, saving and stepping: see `SynthModule`)

    func sendLoadedSound() {
        sendAllValues()
    }

    // MARK: - Sending

    /// Sends all sound parameters to the device, staggered so that the device can keep up.
    func sendAllValues() {
        let messages = JX08State.soundCCs.map { (cc: $0, value: state.value(for: $0)) }
        let duration = midi.sendStaggered(channel: state.channel, messages: messages)
        state.markSending(duration: duration)
    }
}
