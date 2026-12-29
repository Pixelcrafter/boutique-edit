import SwiftUI

/// Three columns separated by vertical lines: freely designable on the left, the envelope (graph, knobs) in the middle
/// with Time Key Follow (TKF) as the last knob, and freely designable on the right (LFO assignment).
struct ToneSectionLayout<First: View, Last: View>: View {
    let envelope: EnvelopeSpec
    let timeKeyFollowCC: UInt8
    @ObservedObject var part: PartState
    private let first: First
    private let last: Last

    init(envelope: EnvelopeSpec, timeKeyFollow: UInt8, part: PartState,
         @ViewBuilder first: () -> First, @ViewBuilder last: () -> Last) {
        self.envelope = envelope
        self.timeKeyFollowCC = timeKeyFollow
        self.part = part
        self.first = first()
        self.last = last()
    }

    var body: some View {
        HStack(alignment: .top, spacing: EditorLayout.columnSpacing) {
            first
                .frame(width: EditorLayout.firstColumnWidth)
            Divider()
            VStack(alignment: .leading, spacing: EditorLayout.innerSpacing) {
                Text("Envelope")
                    .font(EditorLayout.knobLabelFont)
                    .frame(height: EditorLayout.envelopeHeaderHeight, alignment: .topLeading)
                EnvelopeView(spec: envelope, timeKeyFollowCC: timeKeyFollowCC, part: part)
                Spacer(minLength: 0)
            }
            .frame(width: EditorLayout.graphWidth, alignment: .leading)
            Divider()
            last
                .frame(width: EditorLayout.lfoColumnWidth)
        }
        .padding(EditorLayout.boxPadding)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Third column of filter and amplifier: LFO selection (1 / 2) and LFO Depth.
struct LFOSelectColumn: View {
    let selectCC: UInt8
    let depthCC: UInt8
    @ObservedObject var part: PartState

    var body: some View {
        VStack(spacing: 10) {
            ParameterSegmented(cc: selectCC, title: "LFO", part: part, shortLabel: Self.lastWord, titleAlignment: .center)
            RotaryKnob(cc: depthCC, title: "LFO Depth", part: part, size: EditorLayout.smallKnob)
            Spacer(minLength: 0)
        }
    }

    /// "LFO 1" -> "1"
    private static func lastWord(_ label: String) -> String {
        label.split(separator: " ").last.map(String.init) ?? label
    }
}
