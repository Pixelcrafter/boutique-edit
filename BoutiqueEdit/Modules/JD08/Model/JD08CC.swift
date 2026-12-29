// JD08CC.swift
// Named control change numbers of the Roland JD-08 (MIDI Implementation Chart, Part).
// The views use these names instead of bare numbers; the mapping to the parameters lives in JD08ParameterMap.

import Foundation

enum JD08CC {
    /// Applies per part, independent of the active tone.
    enum Part {
        static let modWheel: UInt8 = 1
        static let portamentoTime: UInt8 = 5
        static let expression: UInt8 = 11
        static let benderRangeUp: UInt8 = 41
        static let benderRangeDown: UInt8 = 49
        static let toneLevel: UInt8 = 110
        static let layer: UInt8 = 111
        static let activeTone: UInt8 = 112
        static let portamento: UInt8 = 117
        static let portamentoMode: UInt8 = 118
        static let solo: UInt8 = 115
        static let legato: UInt8 = 116
        static let unison: UInt8 = 119
    }

    /// Part parameters that "Send to JD" sends in addition to the tone values.
    static let partValuesToSend: [UInt8] = [Part.solo, Part.legato, Part.unison,
                                            Part.portamento, Part.portamentoMode, Part.portamentoTime]

    enum Wavegenerator {
        static let waveform: UInt8 = 72
        static let coarse: UInt8 = 79
        static let fine: UInt8 = 80
        static let random: UInt8 = 81
        static let keyFollow: UInt8 = 82
        static let lfo1Depth: UInt8 = 83
        static let lfo2Depth: UInt8 = 85
        static let timeKeyFollow: UInt8 = 26
        // Envelope
        static let envL0: UInt8 = 27
        static let envT1: UInt8 = 28
        static let envL1: UInt8 = 29
        static let envT2: UInt8 = 30
        static let envT3: UInt8 = 31
        static let envL2: UInt8 = 35
    }

    enum Filter {
        static let cutoff: UInt8 = 3
        static let resonance: UInt8 = 9
        static let mode: UInt8 = 86
        static let envDepth: UInt8 = 87
        static let keyFollow: UInt8 = 89
        static let lfoSelect: UInt8 = 90
        static let lfoDepth: UInt8 = 102
        static let timeKeyFollow: UInt8 = 46
        // Envelope
        static let envT1: UInt8 = 47
        static let envL1: UInt8 = 48
        static let envT2: UInt8 = 50
        static let envL2: UInt8 = 51
        static let envT3: UInt8 = 52
        static let envSustain: UInt8 = 53
        static let envT4: UInt8 = 54
        static let envL4: UInt8 = 56
    }

    enum Amp {
        static let level: UInt8 = 103
        static let biasPoint: UInt8 = 104
        static let biasLevel: UInt8 = 105
        static let biasDirection: UInt8 = 106
        static let lfoSelect: UInt8 = 107
        static let lfoDepth: UInt8 = 108
        static let timeKeyFollow: UInt8 = 55
        // Envelope
        static let envT1: UInt8 = 57
        static let envL1: UInt8 = 58
        static let envT2: UInt8 = 59
        static let envL2: UInt8 = 60
        static let envT3: UInt8 = 61
        static let envSustain: UInt8 = 62
        static let envT4: UInt8 = 63
    }

    /// Six parameters per LFO; LFO 1 and LFO 2 share the same structure with their own numbers.
    struct LFO {
        let waveform: UInt8
        let rate: UInt8
        let delay: UInt8
        let fade: UInt8
        let offset: UInt8
        let keyTrigger: UInt8

        static let lfo1 = LFO(waveform: 19, rate: 14, delay: 15, fade: 16, offset: 17, keyTrigger: 18)
        static let lfo2 = LFO(waveform: 23, rate: 20, delay: 21, fade: 22, offset: 24, keyTrigger: 25)
    }

    enum FX {
        static let chorusLevel: UInt8 = 93
        static let delayLeft: UInt8 = 92
        static let delayCenter: UInt8 = 94
        static let delayRight: UInt8 = 95
        static let reverbLevel: UInt8 = 91
        static let reverbTime: UInt8 = 13
        static let fxBLevel: UInt8 = 12
    }
}
