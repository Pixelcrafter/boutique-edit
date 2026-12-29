import Foundation

/// Names of the supported device (more Boutique devices will follow).
enum JD08Device {
    static let name = "Roland JD-08"
    static let shortName = "JD-08"
}

/// Pages of the main area: Tones combines wavegenerator, filter, amplifier and LFO; the header buttons
/// Effects and Controller switch to the other two.
enum JD08Page {
    case controller
    case tones
    case effects

    var symbolName: String {
        switch self {
        case .controller:  return "slider.horizontal.3"
        case .tones:       return "waveform"
        case .effects:     return "sparkles"
        }
    }
}
