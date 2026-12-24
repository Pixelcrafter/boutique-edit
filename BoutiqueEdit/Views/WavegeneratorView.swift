import SwiftUI

/// Whole wavegenerator section in one box, three columns:
/// 1. Waveform (knob, selection field below), below that a row with Coarse, Fine and Random
///    (small knobs) and Key Follow (KF) as a dropdown
/// 2. Envelope (graph, six small knobs) and Time Key Follow (TKF)
/// 3. LFO1 and LFO2 (small knobs)
struct WavegeneratorView: View {
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    /// Uniform width of the waveform selection field.
    private let waveformFieldWidth: CGFloat = 150

    var body: some View {
        ToneSectionLayout(envelope: .wavegenerator, timeKeyFollow: JD08CC.Wavegenerator.timeKeyFollow, part: part) {
            waveformColumn
        } last: {
            VStack(spacing: 8) {
                RotaryKnob(cc: JD08CC.Wavegenerator.lfo1Depth, title: "LFO1", part: part, size: ToneLayout.smallKnob)
                RotaryKnob(cc: JD08CC.Wavegenerator.lfo2Depth, title: "LFO2", part: part, size: ToneLayout.smallKnob)
                Spacer(minLength: 0)
            }
        }
    }

    private var waveformColumn: some View {
        VStack(spacing: 0) {
            VStack(spacing: 6) {
                RotaryKnob(cc: JD08CC.Wavegenerator.waveform, title: "Waveform", part: part)
                waveformMenu
            }
            .frame(height: ToneLayout.upperBlockHeight, alignment: .top)
            HStack(alignment: .top, spacing: 4) {
                RotaryKnob(cc: JD08CC.Wavegenerator.coarse, title: "Coarse", part: part, size: ToneLayout.smallKnob)
                    .frame(width: 64)
                RotaryKnob(cc: JD08CC.Wavegenerator.fine, title: "Fine", part: part, size: ToneLayout.smallKnob)
                    .frame(width: 64)
                RotaryKnob(cc: JD08CC.Wavegenerator.random, title: "Rnd", part: part, size: ToneLayout.smallKnob)
                    .frame(width: 64)
            }
            // KF is level with TKF (spacing adjusted by eye, tweak if needed)
            ParameterMenu(cc: JD08CC.Wavegenerator.keyFollow, title: "KF", part: part, width: 100, inline: true)
                .padding(.top, 22)
            Spacer(minLength: 0)
        }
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
