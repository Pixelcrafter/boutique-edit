import SwiftUI

// Envelope description of the JX-08 for `EnvelopeView`.

extension EnvelopeSpec {
    /// ADSR: start at 0, attack to the peak (full level), decay to the sustain level, hold phase,
    /// note off, release back to 0.
    static func jx08ADSR(attack: UInt8, decay: UInt8, sustain: UInt8, release: UInt8) -> EnvelopeSpec {
        EnvelopeSpec(
            nodes: [
                Node(time: nil, level: nil),
                Node(time: attack, level: nil, fixedFraction: 1),
                Node(time: decay, level: sustain),
                Node(time: release, level: nil)
            ],
            holdAfter: 2,
            baseLevelCC: sustain,
            knobs: [
                Knob(cc: attack, title: "A"), Knob(cc: decay, title: "D"),
                Knob(cc: sustain, title: "S"), Knob(cc: release, title: "R")
            ],
            timeMax: 127
        )
    }
}
