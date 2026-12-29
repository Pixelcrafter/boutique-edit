import SwiftUI

/// Whole wavegenerator section in one box, three columns:
/// 1. Waveform (knob, selection field below), below that a row with Coarse, Fine and Random
///    (small knobs) and Key Follow (KF) as a dropdown
/// 2. Envelope (graph, six small knobs and the Time Key Follow (TKF) knob)
/// 3. LFO1 and LFO2 (small knobs side by side)
struct WavegeneratorView: View {
    @ObservedObject var part: PartState
    @EnvironmentObject var model: JD08Module

    /// Uniform width of the waveform selection field.
    private let waveformFieldWidth: CGFloat = 150

    var body: some View {
        ToneSectionLayout(envelope: .wavegenerator, timeKeyFollow: JD08CC.Wavegenerator.timeKeyFollow, part: part) {
            waveformColumn
        } last: {
            HStack(alignment: .top, spacing: 0) {
                RotaryKnob(cc: JD08CC.Wavegenerator.lfo1Depth, title: "LFO1", part: part, size: EditorLayout.smallKnob)
                    .frame(width: EditorLayout.knobCell)
                RotaryKnob(cc: JD08CC.Wavegenerator.lfo2Depth, title: "LFO2", part: part, size: EditorLayout.smallKnob)
                    .frame(width: EditorLayout.knobCell)
            }
        }
    }

    private var waveformColumn: some View {
        VStack(spacing: 0) {
            VStack(spacing: EditorLayout.innerSpacing) {
                RotaryKnob(cc: JD08CC.Wavegenerator.waveform, title: "Waveform", part: part)
                waveformMenu
            }
            .frame(height: EditorLayout.upperBlockHeight, alignment: .top)
            // Coarse, Fine, Random and the Key Follow dropdown (label above) in one row
            HStack(alignment: .top, spacing: 4) {
                RotaryKnob(cc: JD08CC.Wavegenerator.coarse, title: "Coarse", part: part, size: EditorLayout.smallKnob)
                    .frame(width: EditorLayout.knobCell + 4)
                RotaryKnob(cc: JD08CC.Wavegenerator.fine, title: "Fine", part: part, size: EditorLayout.smallKnob)
                    .frame(width: EditorLayout.knobCell + 4)
                RotaryKnob(cc: JD08CC.Wavegenerator.random, title: "Rnd", part: part, size: EditorLayout.smallKnob)
                    .frame(width: EditorLayout.knobCell + 4)
                keyFollowMenu
                    .padding(.leading, 8)
            }
            .frame(width: EditorLayout.knobRowWidth, alignment: .leading)
            Spacer(minLength: 0)
        }
    }

    private var keyFollowMenu: some View {
        ParameterMenu(cc: JD08CC.Wavegenerator.keyFollow, title: "KF", part: part, width: 84)
    }

    /// Selected waveform as text on a rounded, light gray field; a click opens the list of all waveforms.
    private var waveformMenu: some View {
        let cc = JD08CC.Wavegenerator.waveform
        let options = JD08ParameterMap.byCC[cc]?.options ?? []
        let current = part.nearestOptionValue(for: cc)
        return Menu {
            ForEach(options, id: \.value) { option in
                Button {
                    model.setValue(option.value, for: cc, part: part)
                } label: {
                    if option.value == current {
                        Label(option.label, systemImage: "checkmark")
                    } else {
                        Text(option.label)
                    }
                }
            }
        } label: {
            Text(options.first(where: { $0.value == current })?.label ?? "–")
                .frame(width: waveformFieldWidth, height: 24)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.secondary.opacity(0.28)))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("CC \(cc), list of waveforms")
    }
}
