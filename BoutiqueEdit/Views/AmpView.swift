import SwiftUI

/// Amplifier (TVA) in one box, three columns:
/// 1. Level (large knob); below it, level with the envelope knobs, a row with Bias Level (knob),
///    Direction (radio buttons) and Point (knob)
/// 2. Envelope (graph, seven small knobs) and Time Key Follow (TKF)
/// 3. LFO selection (1 / 2) and LFO Depth
struct AmpView: View {
    @ObservedObject var part: PartState

    var body: some View {
        ToneSectionLayout(envelope: .amp, timeKeyFollow: JD08CC.Amp.timeKeyFollow, part: part) {
            VStack(spacing: 0) {
                RotaryKnob(cc: JD08CC.Amp.level, title: "Level", part: part)
                    .frame(height: ToneLayout.upperBlockHeight, alignment: .top)
                // Bias Level, Direction and Point in one row, level with the envelope knobs
                HStack(alignment: .top, spacing: 16) {
                    RotaryKnob(cc: JD08CC.Amp.biasLevel, title: "Bias Level", part: part, size: ToneLayout.smallKnob)
                    ParameterRadio(cc: JD08CC.Amp.biasDirection, title: "Direction", part: part)
                    RotaryKnob(cc: JD08CC.Amp.biasPoint, title: "Point", part: part, size: ToneLayout.smallKnob)
                }
                .fixedSize()
                Spacer(minLength: 0)
            }
        } last: {
            LFOSelectColumn(selectCC: JD08CC.Amp.lfoSelect, depthCC: JD08CC.Amp.lfoDepth, part: part)
        }
    }
}
