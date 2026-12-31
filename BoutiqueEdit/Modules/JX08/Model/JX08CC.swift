import Foundation

/// CC numbers of the Roland JX-08 (MIDI Implementation Chart (Part), v1.00). Names as in the chart.
/// The assignment of the values (switch positions, scales) still has to be checked on the device.
enum JX08CC {
    enum LFO {
        static let rate: UInt8 = 29
        static let delay: UInt8 = 27
        static let waveform: UInt8 = 35
    }
    enum DCO {
        static let dco1Waveform: UInt8 = 46
        static let dco1Range: UInt8 = 47
        static let dco1LFO: UInt8 = 26
        static let dco1Env: UInt8 = 21
        /// The chart calls it "DCO-1 RANGE" (duplicate of 47), midi.guide "DCO-1 tune". Used as tune, to be verified.
        static let dco1Tune: UInt8 = 20
        static let dco2Waveform: UInt8 = 61
        static let dco2Range: UInt8 = 62
        static let dco2Tune: UInt8 = 87
        static let dco2Fine: UInt8 = 56
        static let dco2LFO: UInt8 = 25
        static let dco2Env: UInt8 = 63
        static let crossMod: UInt8 = 59
        static let envMode: UInt8 = 60
    }
    enum Mixer {
        static let dco1Level: UInt8 = 16
        static let dco2Level: UInt8 = 17
        static let env: UInt8 = 18
        static let envMode: UInt8 = 19
    }
    enum VCF {
        static let hpf: UInt8 = 79
        static let cutoff: UInt8 = 3
        static let resonance: UInt8 = 9
        static let lfo: UInt8 = 28
        static let env: UInt8 = 81
        static let keyFollow: UInt8 = 82
        static let envMode: UInt8 = 84
    }
    enum VCA {
        static let level: UInt8 = 110
        static let envMode: UInt8 = 109
    }
    enum Env1 {
        static let attack: UInt8 = 83
        static let decay: UInt8 = 80
        static let sustain: UInt8 = 85
        static let release: UInt8 = 86
        static let keyFollow: UInt8 = 104
    }
    enum Env2 {
        static let attack: UInt8 = 89
        static let decay: UInt8 = 90
        static let sustain: UInt8 = 102
        static let release: UInt8 = 103
        static let keyFollow: UInt8 = 105
    }
    enum Voice {
        static let portamentoSwitch: UInt8 = 118
        static let portamentoTime: UInt8 = 117
        static let mode: UInt8 = 119
    }
}
