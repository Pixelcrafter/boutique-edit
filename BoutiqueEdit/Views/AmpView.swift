import SwiftUI

/// Amplifier (TVA) in one box, three columns:
/// 1. Level (large knob); below it, level with the envelope knobs, a row with Point (knob),
///    Direction (dropdown) and Bias Level (knob), centered
/// 2. Envelope (graph, seven small knobs and the Time Key Follow (TKF) knob)
/// 3. LFO selection (1 / 2) and LFO Depth
struct AmpView: View {
    @ObservedObject var part: PartState

    var body: some View {
        ToneSectionLayout(envelope: .amp, timeKeyFollow: JD08CC.Amp.timeKeyFollow, part: part) {
            VStack(spacing: 0) {
                RotaryKnob(cc: JD08CC.Amp.level, title: "Level", part: part)
                    .frame(height: EditorLayout.upperBlockHeight, alignment: .top)
                // Point, Direction (dropdown) and Bias Level in one row, centered in the section
                HStack(alignment: .top, spacing: 20) {
                    RotaryKnob(cc: JD08CC.Amp.biasPoint, title: "Point", part: part, size: EditorLayout.smallKnob)
                    ParameterMenu(cc: JD08CC.Amp.biasDirection, title: "Direction", part: part, width: 84)
                    RotaryKnob(cc: JD08CC.Amp.biasLevel, title: "Bias Level", part: part, size: EditorLayout.smallKnob)
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
        } last: {
            LFOSelectColumn(selectCC: JD08CC.Amp.lfoSelect, depthCC: JD08CC.Amp.lfoDepth, part: part)
        }
    }
}
