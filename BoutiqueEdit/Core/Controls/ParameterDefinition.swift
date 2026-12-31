import Foundation

// Description of one device parameter as the shared controls need it. The device modules provide the
// definitions (see `ParameterStore.definition(for:)`).

struct ParameterOption: Hashable {
    let value: Int
    let label: String
}

struct ParameterDefinition: Identifiable, Hashable {
    let id: String
    let cc: UInt8
    let label: String
    /// Grouping in the device module (raw value of the module's own section type).
    let section: String
    let group: String
    let canSend: Bool
    let canReceive: Bool
    /// true: the switch/enum/range encoding is not documented in the Roland chart and has to be tested on the device.
    let needsVerification: Bool
    /// Discrete values (switch/enum). Empty: continuous control 0...127.
    let options: [ParameterOption]
    /// true: center position 64 = 0, positive above, negative below.
    let isBipolar: Bool
    /// true: the value is a pitch, 64 = C4, each +/-1 is one semitone.
    let isNote: Bool
    /// true: disabled in the editor (no control on the device, function unconfirmed).
    let isDisabled: Bool
    /// true: incoming CC values do not change the control state (e.g. encoder values instead of absolute values).
    let ignoreIncoming: Bool
    /// Valid CC value range of the control.
    var minValue: Int = 0
    var maxValue: Int = 127
    /// Initial value in the editor; nil: 0 or 64 (bipolar/note).
    var defaultValue: Int? = nil
    /// Linearly scaled display: CC 0...127 maps to scaleMin...scaleMax (nil: display = CC value).
    var scaleMin: Int? = nil
    var scaleMax: Int? = nil
    /// Highest CC value of the linear scale (nil: 127). With topCC, a special value lies above it.
    var scaleCCMax: Int? = nil
    /// Special value above the scale (e.g. Delay: CC 127 = Release), displayed as scaleMax + 1.
    var topCC: Int? = nil
    var topLabel: String? = nil
    /// Explicit step table: scaleSteps[i] = CC value for display scaleMin + i (nil: linear scale).
    var scaleSteps: [Int]? = nil
    /// true: momentary button that sends 127 only while pressed and 0 on release.
    var isMomentary: Bool = false
    /// true: on/off parameter is shown as a switch.
    var isSwitch: Bool = false
    /// Only usable while this CC switch is on (e.g. Portamento Time only while Portamento is on).
    var requiresCC: UInt8? = nil

    /// Value of the parameter in an initialized sound: the explicit default; for option lists without a value 0
    /// (e.g. waveform numbers 1, 2, 4 ...) the first entry; otherwise the center (bipolar, note) or 0.
    var initialValue: Int {
        if let defaultValue = defaultValue { return defaultValue }
        if let first = options.first, !options.contains(where: { $0.value == 0 }) { return first.value }
        return (isBipolar || isNote) ? 64 : 0
    }

    var isScaled: Bool { scaleMin != nil && scaleMax != nil }

    /// Largest display value (one above scaleMax when there is a special value).
    var displayMax: Int { (scaleMax ?? 0) + (topCC != nil ? 1 : 0) }

    /// Display value for a CC value.
    func displayValue(forCC value: Int) -> Int {
        guard let lo = scaleMin, let hi = scaleMax else { return value }
        if let steps = scaleSteps {
            var best = 0
            for (i, cc) in steps.enumerated() where abs(cc - value) < abs(steps[best] - value) { best = i }
            return lo + best
        }
        if let top = topCC, value >= top { return hi + 1 }
        let ccMax = Double(scaleCCMax ?? 127)
        return Int((Double(lo) + Double(value) * Double(hi - lo) / ccMax).rounded())
    }

    /// CC value for a display value.
    func ccValue(forDisplay value: Int) -> Int {
        guard let lo = scaleMin, let hi = scaleMax, hi != lo else { return value }
        if let steps = scaleSteps { return steps[min(max(value - lo, 0), steps.count - 1)] }
        if let top = topCC, value > hi { return top }
        let ccMax = Double(scaleCCMax ?? 127)
        let cc = Int((Double(value - lo) * ccMax / Double(hi - lo)).rounded())
        return min(max(cc, 0), Int(ccMax))
    }
}

extension ParameterDefinition {
    private static let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    /// Note name for a note value: 64 = C4, each +/-1 is one semitone.
    static func noteName(for value: Int) -> String {
        let semitones = value - 64
        var index = semitones % 12
        if index < 0 { index += 12 }
        var octave = 4 + (semitones - index) / 12
        if octave < -9 { octave = -9 }
        return "\(noteNames[index])\(octave)"
    }
}

extension Sequence where Element == ParameterDefinition {
    /// Order for sending to the device: parameters that depend on a switch (e.g. Portamento Time) go after it,
    /// so that the device does not ignore them. Otherwise by CC number.
    func sortedForSending() -> [ParameterDefinition] {
        sorted { lhs, rhs in
            let l = lhs.requiresCC != nil, r = rhs.requiresCC != nil
            return l == r ? lhs.cc < rhs.cc : !l
        }
    }
}
