import SwiftUI

/// Filter (TVF) in one box, three columns:
/// 1. Cutoff and Resonance (large knobs) with Filter Mode below; level with the envelope knobs Env Depth,
///    level with TKF the Key Follow (KF) as a dropdown
/// 2. Envelope (graph, eight small knobs) and Time Key Follow (TKF)
/// 3. LFO selection (1 / 2) and LFO Depth
struct FilterView: View {
    @ObservedObject var part: PartState

    var body: some View {
        ToneSectionLayout(envelope: .filter, timeKeyFollow: JD08CC.Filter.timeKeyFollow, part: part) {
            VStack(spacing: 0) {
                VStack(spacing: 6) {
                    HStack(alignment: .top, spacing: 28) {
                        RotaryKnob(cc: JD08CC.Filter.cutoff, title: "Cutoff", part: part)
                        RotaryKnob(cc: JD08CC.Filter.resonance, title: "Resonance", part: part)
                    }
                    ParameterSegmented(cc: JD08CC.Filter.mode, title: "", part: part, shortLabel: Self.insideParentheses)
                }
                .frame(height: ToneLayout.upperBlockHeight, alignment: .top)
                RotaryKnob(cc: JD08CC.Filter.envDepth, title: "Env Depth", part: part, size: ToneLayout.smallKnob)
                // KF is level with TKF (same spacing as in the wavegenerator)
                ParameterMenu(cc: JD08CC.Filter.keyFollow, title: "KF", part: part, width: 100, inline: true)
                    .padding(.top, 22)
                Spacer(minLength: 0)
            }
        } last: {
            LFOSelectColumn(selectCC: JD08CC.Filter.lfoSelect, depthCC: JD08CC.Filter.lfoDepth, part: part)
        }
    }

    /// "Lowpass (LPF)" -> "LPF"
    private static func insideParentheses(_ label: String) -> String {
        guard let open = label.firstIndex(of: "("), let close = label.firstIndex(of: ")"), open < close else { return label }
        return String(label[label.index(after: open)..<close])
    }
}
