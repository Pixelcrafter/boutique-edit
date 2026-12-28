import Foundation
import Combine

enum PartID: String, CaseIterable, Identifiable {
    case a = "A"
    case b = "B"
    var id: String { rawValue }
}

/// A running transfer of values to the device (for the progress display).
struct SendActivity: Equatable {
    let id = UUID()
    let start: Date
    let duration: Double
}

/// Control state of a part: one value set per tone (A-D) (CC number -> 0...127), plus layer mask and MIDI channel.
/// On the device, the sound CCs act on the active tone; `values` therefore always shows the value set of the active tone.
final class PartState: ObservableObject {
    @Published var toneValues: [[UInt8: Int]] = Array(repeating: [:], count: 4)
    /// Active (currently edited) tone: 0 = A ... 3 = D.
    @Published var activeTone: Int = 0
    /// Values of the controller and effects sections: they apply per part, independent of the tone.
    /// Pitch bend position, 14 bit: 0...16383 (8192 = center).
    @Published var pitchBend: Int = 8192
    @Published var partValues: [UInt8: Int] = [:]
    /// Layer bit mask (CC 111): A = 1, B = 2, C = 4, D = 8.
    @Published var layerMask: Int = 15
    @Published var channel: Int
    /// Sound of the library that was loaded or saved last (nil: none).
    @Published var loaded: LoadedSound?
    /// Set while values are being sent to the device (nil: idle).
    @Published var sending: SendActivity?

    init(channel: Int) {
        self.channel = channel
    }

    /// Values of the active tone.
    var values: [UInt8: Int] {
        get { toneValues[activeTone] }
        set { toneValues[activeTone] = newValue }
    }

    /// Controller and effect parameters act on the whole part (patch), all others on the active tone.
    static func isPartLevel(_ cc: UInt8) -> Bool {
        let section = JD08ParameterMap.byCC[cc]?.section
        return section == .controller || section == .fx
    }

    func setValue(_ value: Int, for cc: UInt8) {
        if Self.isPartLevel(cc) {
            partValues[cc] = value
        } else {
            toneValues[activeTone][cc] = value
        }
    }

    /// Tone parameters that belong to a sound (and that "Send to JD" sends).
    static let toneSoundCCs: [UInt8] = {
        let sections: Set<JD08Section> = [.pitch, .filter, .amp, .lfo]
        return JD08ParameterMap.all
            .filter { sections.contains($0.section) && $0.canReceive && !$0.isDisabled && !$0.isMomentary }
            .map { $0.cc }
            .sorted()
    }()

    /// Part-level parameters that belong to a sound: controller and effects, without layer and active tone
    /// (stored separately) and without performance controls (mod wheel, expression, pedals).
    static let partSoundCCs: [UInt8] = {
        let excluded: Set<UInt8> = [JD08CC.Part.layer, JD08CC.Part.activeTone, JD08CC.Part.modWheel, JD08CC.Part.expression]
        return JD08ParameterMap.all
            .filter { PartState.isPartLevel($0.cc) && $0.canReceive && !$0.isDisabled && !$0.isMomentary && !excluded.contains($0.cc) }
            // Parameters that depend on a switch (Portamento Time) go after it so the device does not ignore them.
            .sorted { lhs, rhs in
                let l = lhs.requiresCC != nil, r = rhs.requiresCC != nil
                return l == r ? lhs.cc < rhs.cc : !l
            }
            .map { $0.cc }
    }()

    /// All values of the sound (defaults filled in), as stored in the library.
    func soundData() -> SoundData {
        var tones: [[String: Int]] = []
        for tone in 0..<4 {
            var values: [String: Int] = [:]
            for cc in Self.toneSoundCCs { values[String(cc)] = value(for: cc, tone: tone) }
            tones.append(values)
        }
        var part: [String: Int] = [:]
        for cc in Self.partSoundCCs { part[String(cc)] = value(for: cc) }
        return SoundData(toneValues: tones, partValues: part, layerMask: layerMask, activeTone: activeTone)
    }

    /// Takes over the values of a sound (performance controls such as pedals stay as they are).
    func apply(_ data: SoundData) {
        var tones: [[UInt8: Int]] = Array(repeating: [:], count: 4)
        for (tone, values) in data.toneValues.prefix(4).enumerated() {
            for (key, value) in values {
                if let cc = UInt8(key) { tones[tone][cc] = max(0, min(127, value)) }
            }
        }
        toneValues = tones
        for (key, value) in data.partValues {
            if let cc = UInt8(key) { partValues[cc] = max(0, min(127, value)) }
        }
        layerMask = data.layerMask & 15
        activeTone = max(0, min(3, data.activeTone))
    }

    /// true if the settings differ from the loaded library sound.
    var isModified: Bool {
        guard let loaded = loaded else { return false }
        return loaded.data != soundData()
    }

    /// The option whose value is closest to the current CC value (e.g. for received in-between values).
    func nearestOptionValue(for cc: UInt8) -> Int {
        let current = value(for: cc)
        let options = JD08ParameterMap.byCC[cc]?.options ?? []
        return options.min(by: { abs($0.value - current) < abs($1.value - current) })?.value ?? current
    }

    /// true if the parameter depends on a switch (e.g. Portamento Time) and that switch is off.
    func isDependencyOff(_ parameter: JD08Parameter) -> Bool {
        guard let required = parameter.requiresCC else { return false }
        return value(for: required) < 64
    }

    /// Bipolar parameters and note values start at 64 (center or C4), all others at 0.
    func value(for cc: UInt8) -> Int {
        value(for: cc, tone: activeTone)
    }

    /// Value of a parameter for a given tone (part-level values apply independent of the tone).
    func value(for cc: UInt8, tone: Int) -> Int {
        let stored = Self.isPartLevel(cc) ? partValues[cc] : toneValues[tone][cc]
        if let stored = stored { return stored }
        guard let parameter = JD08ParameterMap.byCC[cc] else { return 0 }
        if let defaultValue = parameter.defaultValue { return defaultValue }
        // Option lists without a value 0 (e.g. Waveform: 1, 2, 4 ...) start at the first entry instead of 0.
        if let first = parameter.options.first, !parameter.options.contains(where: { $0.value == 0 }) { return first.value }
        return (parameter.isBipolar || parameter.isNote) ? 64 : 0
    }
}

struct MonitorEntry: Identifiable {
    let id = UUID()
    let text: String
}

final class AppModel: ObservableObject {
    let midi = MIDIManager()
    let library = SoundLibrary()
    /// Channels correspond to the device settings CH.A / CH.B and must match the JD-08.
    let partA = PartState(channel: 1)
    let partB = PartState(channel: 2)

    @Published var selectedPart: PartID = .a
    @Published var monitor: [MonitorEntry] = []
    /// Whether the MIDI monitor window is open (for the Window menu entry).
    @Published var monitorWindowOpen = false

    private var cancellables = Set<AnyCancellable>()

    init() {
        midi.onControlChange = { [weak self] channel, cc, value in
            DispatchQueue.main.async {
                self?.handleIncoming(channel: channel, cc: cc, value: value)
            }
        }
        midi.onPitchBend = { [weak self] channel, value in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if self.partA.channel == channel {
                    self.partA.pitchBend = value
                } else if self.partB.channel == channel {
                    self.partB.pitchBend = value
                }
            }
        }
        // Forward MIDI status changes (endpoints, selection) to the UI.
        midi.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        library.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    var currentPart: PartState {
        selectedPart == .a ? partA : partB
    }

    /// Sets a parameter value in the app state and sends it to the device.
    func setValue(_ value: Int, for cc: UInt8, part: PartState) {
        part.setValue(value, for: cc)
        midi.sendCC(channel: part.channel, cc: cc, value: value)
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
            .filter { $0.section != .controller && $0.section != .fx && $0.canReceive && $0.cc != JD08CC.Part.layer && $0.cc != JD08CC.Part.activeTone }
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

    private func handleIncoming(channel: Int, cc: UInt8, value: Int) {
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
        let text = "Ch \(channel)  Part \(partName)  CC \(cc)  \(paddedLabel) = \(value)"
        monitor.insert(MonitorEntry(text: text), at: 0)
        if monitor.count > 300 {
            monitor.removeLast(monitor.count - 300)
        }
    }
}
