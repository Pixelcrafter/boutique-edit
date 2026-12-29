import Foundation

// Envelope descriptions of the JD-08 for `EnvelopeView`.

extension EnvelopeSpec {
    /// Wavegenerator (pitch): note on at L0, T1 to L1, T2 back to the base pitch, hold phase, note off, T3 to L2.
    static let wavegenerator = EnvelopeSpec(
        nodes: [
            Node(time: nil, level: JD08CC.Wavegenerator.envL0),
            Node(time: JD08CC.Wavegenerator.envT1, level: JD08CC.Wavegenerator.envL1),
            Node(time: JD08CC.Wavegenerator.envT2, level: nil),
            Node(time: JD08CC.Wavegenerator.envT3, level: JD08CC.Wavegenerator.envL2)
        ],
        holdAfter: 2,
        baseLevelCC: JD08CC.Wavegenerator.envL0,
        knobs: [
            Knob(cc: JD08CC.Wavegenerator.envL0, title: "L0"), Knob(cc: JD08CC.Wavegenerator.envT1, title: "T1"),
            Knob(cc: JD08CC.Wavegenerator.envL1, title: "L1"), Knob(cc: JD08CC.Wavegenerator.envT2, title: "T2"),
            Knob(cc: JD08CC.Wavegenerator.envT3, title: "T3"), Knob(cc: JD08CC.Wavegenerator.envL2, title: "L2")
        ]
    )

    /// Filter (TVF): start at level 0, T1 to L1, T2 to L2, T3 to the sustain level, hold phase, note off, T4 to L4.
    static let filter = EnvelopeSpec(
        nodes: [
            Node(time: nil, level: nil),
            Node(time: JD08CC.Filter.envT1, level: JD08CC.Filter.envL1),
            Node(time: JD08CC.Filter.envT2, level: JD08CC.Filter.envL2),
            Node(time: JD08CC.Filter.envT3, level: JD08CC.Filter.envSustain),
            Node(time: JD08CC.Filter.envT4, level: JD08CC.Filter.envL4)
        ],
        holdAfter: 3,
        baseLevelCC: JD08CC.Filter.envL1,
        knobs: [
            Knob(cc: JD08CC.Filter.envT1, title: "T1"), Knob(cc: JD08CC.Filter.envL1, title: "L1"),
            Knob(cc: JD08CC.Filter.envT2, title: "T2"), Knob(cc: JD08CC.Filter.envL2, title: "L2"),
            Knob(cc: JD08CC.Filter.envT3, title: "T3"), Knob(cc: JD08CC.Filter.envSustain, title: "S"),
            Knob(cc: JD08CC.Filter.envT4, title: "T4"), Knob(cc: JD08CC.Filter.envL4, title: "L4")
        ]
    )

    /// Amplifier (TVA): like the filter, but T4 ends at level 0 (there is no separate end level).
    static let amp = EnvelopeSpec(
        nodes: [
            Node(time: nil, level: nil),
            Node(time: JD08CC.Amp.envT1, level: JD08CC.Amp.envL1),
            Node(time: JD08CC.Amp.envT2, level: JD08CC.Amp.envL2),
            Node(time: JD08CC.Amp.envT3, level: JD08CC.Amp.envSustain),
            Node(time: JD08CC.Amp.envT4, level: nil)
        ],
        holdAfter: 3,
        baseLevelCC: JD08CC.Amp.envL1,
        knobs: [
            Knob(cc: JD08CC.Amp.envT1, title: "T1"), Knob(cc: JD08CC.Amp.envL1, title: "L1"),
            Knob(cc: JD08CC.Amp.envT2, title: "T2"), Knob(cc: JD08CC.Amp.envL2, title: "L2"),
            Knob(cc: JD08CC.Amp.envT3, title: "T3"), Knob(cc: JD08CC.Amp.envSustain, title: "S"),
            Knob(cc: JD08CC.Amp.envT4, title: "T4")
        ]
    )
}
