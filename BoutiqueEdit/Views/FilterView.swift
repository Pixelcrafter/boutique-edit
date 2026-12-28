import SwiftUI

/// Filter (TVF) in one box, three columns:
/// 1. Cutoff and Resonance (large knobs); below, level with the envelope knobs, a row with Filter type (dropdown),
///    Env Depth (knob) and Key Follow (KF, dropdown)
/// 2. Envelope (graph, eight small knobs and the Time Key Follow (TKF) knob)
/// 3. LFO selection (1 / 2) and LFO Depth
struct FilterView: View {
    @ObservedObject var part: PartState

    var body: some View {
        ToneSectionLayout(envelope: .filter, timeKeyFollow: JD08CC.Filter.timeKeyFollow, part: part) {
            VStack(spacing: 0) {
                // Cutoff and Resonance, centered in the section
                HStack(alignment: .top, spacing: 28) {
                    RotaryKnob(cc: JD08CC.Filter.cutoff, title: "Cutoff", part: part)
                    RotaryKnob(cc: JD08CC.Filter.resonance, title: "Resonance", part: part)
                }
                .frame(maxWidth: .infinity)
                .frame(height: EditorLayout.upperBlockHeight, alignment: .top)
                // Filter type (dropdown), Env Depth and Key Follow (KF) in one row, centered in the section
                HStack(alignment: .top, spacing: 16) {
                    ParameterMenu(cc: JD08CC.Filter.mode, title: "Filtertype", part: part, width: 72, shortLabel: Self.insideParentheses)
                    RotaryKnob(cc: JD08CC.Filter.envDepth, title: "Env Depth", part: part, size: EditorLayout.smallKnob)
                        .frame(width: EditorLayout.knobCell + 4)
                    keyFollowMenu
                }
                .frame(maxWidth: .infinity)
                Spacer(minLength: 0)
            }
        } last: {
            LFOSelectColumn(selectCC: JD08CC.Filter.lfoSelect, depthCC: JD08CC.Filter.lfoDepth, part: part)
        }
    }

    private var keyFollowMenu: some View {
        ParameterMenu(cc: JD08CC.Filter.keyFollow, title: "KF", part: part, width: 84)
    }

    /// "Lowpass (LPF)" -> "LPF"
    private static func insideParentheses(_ label: String) -> String {
        guard let open = label.firstIndex(of: "("), let close = label.firstIndex(of: ")"), open < close else { return label }
        return String(label[label.index(after: open)..<close])
    }
}
