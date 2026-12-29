import SwiftUI
import Combine

/// The Roland JD-08 module: state of the two parts, sending to the device (staggered, because the JD-08 needs
/// time after some messages) and handling of incoming control changes.
final class JD08Module: ObservableObject, SynthModule {
    let id = "jd08"
    let name = JD08Device.name
    let shortName = JD08Device.shortName
    let midiPortName = "JD-08"
    let sendDescription = "Send Wavegenerator, Filter, Amplifier and LFO 1/2 of all four tones plus Solo, Legato, Unison and Portamento to the JD-08"

    private let midi: MIDIManager
    let library: SoundLibrary

    /// Channels correspond to the device settings CH.A / CH.B and must match the JD-08.
    let partA = PartState(channel: 1)
    let partB = PartState(channel: 2)

    @Published var selectedPart: PartID = .a

    init(midi: MIDIManager, tags: TagCatalog) {
        self.midi = midi
        self.library = SoundLibrary(moduleID: "jd08", tags: tags)
        for part in [partA, partB] {
            part.sendHandler = { [weak self, weak part] cc, value in
                guard let self = self, let part = part else { return }
                self.midi.sendCC(channel: part.channel, cc: cc, value: value)
            }
        }
    }

    var currentPart: PartState {
        selectedPart == .a ? partA : partB
    }

    // MARK: - SynthModule

    var partTitle: String? { "Part \(selectedPart.rawValue)" }

    func makePartSettings() -> AnyView? {
        AnyView(PartsView(partA: partA, partB: partB))
    }

    var soundStores: [ParameterStore] { [partA, partB] }

    func makeEditor() -> AnyView {
        AnyView(JD08EditorView(module: self))
    }

    func handlePitchBend(channel: Int, value: Int) {
        if partA.channel == channel {
            partA.pitchBend = value
        } else if partB.channel == channel {
            partB.pitchBend = value
        }
    }

    func handleControlChange(channel: Int, cc: UInt8, value: Int) -> String {
        // The device sends some parameters (e.g. Waveform, CC 72) as encoder values instead of absolute values:
        // they show up in the monitor but do not change the control state.
        let ignoreValue = JD08ParameterMap.byCC[cc]?.ignoreIncoming == true
        let partName: String
        if partA.channel == channel {
            apply(cc: cc, value: value, to: partA, ignoreValue: ignoreValue)
            partName = "A"
        } else if partB.channel == channel {
            apply(cc: cc, value: value, to: partB, ignoreValue: ignoreValue)
            partName = "B"
        } else {
            partName = "-"
        }

        let label = JD08ParameterMap.byCC[cc]?.label ?? "unknown"
        let paddedLabel = label.padding(toLength: 28, withPad: " ", startingAt: 0)
        return "Ch \(channel)  Part \(partName)  CC \(cc)  \(paddedLabel) = \(value)"
    }

    // MARK: - Sounds of the library (for the active part)

    /// Loads a sound into the part and sends all of its values to the device.
    func loadSound(bankID: UUID, index: Int) {
        let part = currentPart
        guard let sound = library.sound(bankID: bankID, index: index),
              let data = sound.data.decoded(SoundData.self) else { return }
        part.apply(data)
        part.loaded = LoadedSound(bankID: bankID, index: index, name: sound.name, data: sound.data)
        sendAllValues(part: part, full: true)
    }

    /// Saves the current settings of the part with name and tags to a slot (an existing sound there keeps its id).
    func saveSound(name: String, tags: [String], bankID: UUID, index: Int) {
        let part = currentPart
        let existing = library.sound(bankID: bankID, index: index)
        guard let data = JSONValue(encoding: part.soundData()) else { return }
        let sound = Sound(id: existing?.id ?? UUID(), name: name, tags: tags, data: data)
        library.setSound(sound, bankID: bankID, index: index)
        part.loaded = LoadedSound(bankID: bankID, index: index, name: name, data: data)
    }

    /// Loads the previous (-1) or next (+1) sound of the library; wraps around at the ends.
    func stepSound(_ delta: Int) {
        let part = currentPart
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
        loadSound(bankID: slots[position].bankID, index: slots[position].index)
    }

    func sendAllValues() {
        sendAllValues(part: currentPart)
    }

    // MARK: - Values and sending

    /// Sets a parameter value in the app state and sends it to the device.
    func setValue(_ value: Int, for cc: UInt8, part: PartState) {
        part.commit(value, for: cc)
    }

    /// Sends pitch bend as a 14-bit value (0...16383, 8192 = center).
    func setPitchBend(_ value: Int, part: PartState) {
        let clamped = max(0, min(16383, value))
        part.pitchBend = clamped
        midi.sendPitchBend(channel: part.channel, value: clamped)
    }

    /// Selects the tone to edit (CC 112, single bit A=1, B=2, C=4, D=8).
    func selectTone(_ tone: Int, part: PartState) {
        guard (0...3).contains(tone) else { return }
        part.activeTone = tone
        midi.sendCC(channel: part.channel, cc: JD08CC.Part.activeTone, value: 1 << tone)
    }

    /// Turns a layer on/off (CC 111, bit mask).
    func toggleLayer(_ tone: Int, part: PartState) {
        guard (0...3).contains(tone) else { return }
        part.layerMask ^= (1 << tone)
        midi.sendCC(channel: part.channel, cc: JD08CC.Part.layer, value: part.layerMask)
    }

    /// "Send to JD": sends all values of wavegenerator, filter, amplifier and LFO 1/2 for all four tones
    /// plus Solo, Legato, Unison and Portamento to the device (staggered). Effects, layers and controller values
    /// are left untouched; afterwards the previously active tone is selected again.
    /// With `full` (loading a library sound) all part-level values of the sound and the layer mask are sent as well.
    func sendAllValues(part: PartState, full: Bool = false) {
        let channel = part.channel
        let original = part.activeTone
        var messages: [(cc: UInt8, value: Int)] = []
        for tone in 0..<4 {
            messages.append((JD08CC.Part.activeTone, 1 << tone))
            for cc in PartState.toneSoundCCs {
                messages.append((cc, part.value(for: cc, tone: tone)))
            }
        }
        let partCCs = full
            ? PartState.partSoundCCs
            : JD08CC.partValuesToSend.filter { JD08ParameterMap.byCC[$0]?.canReceive == true }
        for cc in partCCs {
            messages.append((cc, part.value(for: cc)))
        }
        if full {
            messages.append((JD08CC.Part.layer, part.layerMask))
        }
        messages.append((JD08CC.Part.activeTone, 1 << original))
        var delay = 0.0
        for message in messages {
            let at = delay
            DispatchQueue.main.asyncAfter(deadline: .now() + at) { [weak self] in
                self?.midi.sendCC(channel: channel, cc: message.cc, value: message.value)
            }
            // Leave some room after a tone selection so the device can switch.
            delay += Self.pause(after: message.cc)
        }
        markSending(part, duration: delay)
    }

    /// Marks the part as "sending" for the given time (the display shows a progress bar meanwhile).
    private func markSending(_ part: PartState, duration: Double) {
        let activity = SendActivity(start: Date(), duration: max(duration, 0.1))
        part.sending = activity
        DispatchQueue.main.asyncAfter(deadline: .now() + activity.duration + 0.05) { [weak part] in
            if part?.sending?.id == activity.id { part?.sending = nil }
        }
    }

    /// Time to leave after a message before the next one, so that the device can keep up. Selecting a tone and
    /// especially loading a new waveform take the JD-08 a moment; messages arriving meanwhile can get lost.
    private static func pause(after cc: UInt8) -> Double {
        switch cc {
        case JD08CC.Part.activeTone: return 0.05
        case JD08CC.Wavegenerator.waveform: return 0.15
        default: return 0.006
        }
    }

    /// Copies all sound parameters of the active tone to the target tone, selects the target tone and turns
    /// it on (layer). Effects and controllers apply to the whole part and are neither copied nor sent.
    /// The device has no copy function via MIDI: select the target tone (CC 112), send all values staggered,
    /// then turn on the layer of the target tone (CC 111).
    func copyActiveTone(to target: Int, part: PartState) {
        guard (0...3).contains(target), target != part.activeTone else { return }
        let channel = part.channel
        let items: [(cc: UInt8, value: Int)] = JD08ParameterMap.all
            .filter { $0.jd08Section != .controller && $0.jd08Section != .fx && $0.canReceive && $0.cc != JD08CC.Part.layer && $0.cc != JD08CC.Part.activeTone }
            .map { ($0.cc, part.value(for: $0.cc)) }
            .sorted { $0.cc < $1.cc }
        // App state: the target tone takes over all values of the source tone and becomes the active tone.
        var copy: [UInt8: Int] = [:]
        for item in items { copy[item.cc] = item.value }
        part.toneValues[target] = copy
        part.activeTone = target
        let layerChanged = (part.layerMask >> target) & 1 == 0
        part.layerMask |= (1 << target)
        let layerMask = part.layerMask
        // Device
        midi.sendCC(channel: channel, cc: JD08CC.Part.activeTone, value: 1 << target)
        var delay = Self.pause(after: JD08CC.Part.activeTone)
        for item in items {
            let at = delay
            DispatchQueue.main.asyncAfter(deadline: .now() + at) { [weak self] in
                self?.midi.sendCC(channel: channel, cc: item.cc, value: item.value)
            }
            delay += Self.pause(after: item.cc)
        }
        if layerChanged {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.03) { [weak self] in
                self?.midi.sendCC(channel: channel, cc: JD08CC.Part.layer, value: layerMask)
            }
            delay += 0.03
        }
        markSending(part, duration: delay)
    }

    /// Applies a status change from the device (CC 111/112) or a sound value for the active tone.
    private func apply(cc: UInt8, value: Int, to part: PartState, ignoreValue: Bool) {
        switch cc {
        case JD08CC.Part.layer:
            part.layerMask = value & 15
        case JD08CC.Part.activeTone:
            let bits = value & 15
            if bits != 0 {
                var tone = 0
                while (bits >> tone) & 1 == 0 { tone += 1 }
                part.activeTone = tone
            }
        default:
            if !ignoreValue { part.setValue(value, for: cc) }
        }
    }
}
