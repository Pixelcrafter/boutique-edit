import Foundation
import Combine

enum PartID: String, CaseIterable, Identifiable {
    case a = "A"
    case b = "B"
    var id: String { rawValue }
}

/// Control state of a part: one value set per tone (A-D) (CC number -> 0...127), plus layer mask and MIDI channel.
/// On the device, the sound CCs act on the active tone; `values` therefore always shows the value set of the active tone.
final class PartState: ParameterStore {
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

    /// Sends a changed value to the device (set by `JD08Module`).
    var sendHandler: ((UInt8, Int) -> Void)?

    init(channel: Int) {
        self.channel = channel
        super.init()
    }

    override func definition(for cc: UInt8) -> ParameterDefinition? {
        JD08ParameterMap.byCC[cc]
    }

    override func commit(_ value: Int, for cc: UInt8) {
        setValue(value, for: cc)
        sendHandler?(cc, value)
    }

    /// Values of the active tone.
    var values: [UInt8: Int] {
        get { toneValues[activeTone] }
        set { toneValues[activeTone] = newValue }
    }

    /// Controller and effect parameters act on the whole part (patch), all others on the active tone.
    static func isPartLevel(_ cc: UInt8) -> Bool {
        let section = JD08ParameterMap.byCC[cc]?.jd08Section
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
            .filter { $0.jd08Section.map(sections.contains) ?? false && $0.canReceive && !$0.isDisabled && !$0.isMomentary }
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
    override var isModified: Bool {
        guard let loaded = loaded else { return false }
        return loaded.data != JSONValue(encoding: soundData())
    }

    /// Bipolar parameters and note values start at 64 (center or C4), all others at 0.
    override func value(for cc: UInt8) -> Int {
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

/// Parameter values of a JD-08 sound as stored in the library (via `JSONValue`). CC numbers are stored as strings
/// because JSON object keys are strings.
struct SoundData: Codable, Equatable {
    /// One value set per tone (A-D).
    var toneValues: [[String: Int]]
    /// Part-level values (controller and effects), without performance controls such as pedals or mod wheel.
    var partValues: [String: Int]
    var layerMask: Int
    var activeTone: Int
}
