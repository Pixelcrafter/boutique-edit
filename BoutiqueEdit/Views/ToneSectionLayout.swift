import SwiftUI

/// Shared dimensions of wavegenerator, filter and amplifier so that the envelopes line up vertically.
enum ToneLayout {
    /// First column (Waveform / Cutoff / Level with a row of knobs below).
    static let firstColumnWidth: CGFloat = 260
    /// Envelope column (graph 480 pt wide).
    static let envelopeColumnWidth: CGFloat = EnvelopeView.graphWidth
    /// LFO column; narrow so that the content sits close to the divider next to the envelope.
    static let lfoColumnWidth: CGFloat = 96
    /// Diameter of the small knobs.
    static let smallKnob: CGFloat = 56
    /// Height of the area above the knob row: "Envelope" title (20) + spacing (6) + graph (130) + spacing (2),
    /// so that the knob row of the first column is level with the envelope knobs.
    static let upperBlockHeight: CGFloat = 158
}

/// Three columns separated by vertical lines: freely designable on the left, the envelope (graph, knobs) in the middle
/// with Time Key Follow (TKF) as a slider, and freely designable on the right (LFO assignment).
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
        HStack(alignment: .top, spacing: 12) {
            first
                .frame(width: ToneLayout.firstColumnWidth)
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                Text("Envelope")
                    .frame(height: 20, alignment: .leading)
                EnvelopeView(spec: envelope, part: part)
                CenteredSlider(cc: timeKeyFollowCC, title: "TKF", part: part)
                Spacer(minLength: 0)
            }
            .frame(width: ToneLayout.envelopeColumnWidth, alignment: .leading)
            Divider()
            last
                .frame(width: ToneLayout.lfoColumnWidth)
        }
        .padding(8)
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
            RotaryKnob(cc: depthCC, title: "LFO Depth", part: part, size: ToneLayout.smallKnob)
            Spacer(minLength: 0)
        }
    }

    /// "LFO 1" -> "1"
    private static func lastWord(_ label: String) -> String {
        label.split(separator: " ").last.map(String.init) ?? label
    }
}
