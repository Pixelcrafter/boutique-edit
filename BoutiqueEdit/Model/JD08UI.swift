import Foundation

/// Names of the supported device (more Boutique devices will follow).
enum JD08Device {
    static let name = "Roland JD-08"
    static let shortName = "JD-08"
}

/// Pages of the main area: Tones combines wavegenerator, filter, amplifier and LFO; the header buttons
/// Effects and Controller switch to the other two.
enum JD08Page: String, CaseIterable, Identifiable {
    case controller
    case tones
    case effects

    var id: String { rawValue }

    var title: String {
        switch self {
        case .controller:  return "Controller"
        case .tones:       return "Tones"
        case .effects:     return "Effects"
        }
    }

    var symbolName: String {
        switch self {
        case .controller:  return "slider.horizontal.3"
        case .tones:       return "waveform"
        case .effects:     return "sparkles"
        }
    }
}

extension JD08Parameter {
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
