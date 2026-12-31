import SwiftUI

/// One LFO: Rate, Delay and Fade (small knobs) on the left with Key Trigger (switch) below, and after a
/// divider on the right Waveform (radio buttons with icon) and Offset (+, 0, −) side by side.
struct LFOView: View {
    @ObservedObject var part: PartState
    let lfo: JD08CC.LFO

    var body: some View {
        HStack(alignment: .top, spacing: EditorLayout.knobGap) {
            VStack(alignment: .leading, spacing: EditorLayout.blockGap) {
                HStack(alignment: .top, spacing: EditorLayout.knobGap) {
                    RotaryKnob(cc: lfo.rate, title: "Rate", part: part, size: EditorLayout.smallKnob)
                    RotaryKnob(cc: lfo.delay, title: "Delay", part: part, size: EditorLayout.smallKnob)
                    RotaryKnob(cc: lfo.fade, title: "Fade", part: part, size: EditorLayout.smallKnob)
                }
                CompactSwitch(cc: lfo.keyTrigger, part: part, title: "Key Trigger")
                    .padding(.leading, 8)
                    .padding(.top, 8)
            }
            Divider()
                .padding(.horizontal, 10)
            HStack(alignment: .top, spacing: 20) {
                LFOWaveformPicker(cc: lfo.waveform, title: "Waveform", part: part)
                LFOOffsetPicker(cc: lfo.offset, title: "Offset", part: part)
            }
        }
        .padding(EditorLayout.boxPadding)
        .padding(.leading, 20)
        .padding(.bottom, 8)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Waveform selection as stacked radio buttons; each entry shows a waveform icon instead of text
/// (the name appears as a tooltip).
struct LFOWaveformPicker: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            let selection = OptionBinding.make(cc: cc, part: part)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(EditorLayout.knobLabelFont)
                    .lineLimit(1)
                    .fixedSize()
                ForEach(Array(parameter.options.enumerated()), id: \.element.value) { index, option in
                    let selected = selection.wrappedValue == option.value
                    Button {
                        selection.wrappedValue = option.value
                    } label: {
                        HStack(spacing: 8) {
                            RadioDot(selected: selected)
                            WaveformIcon(kind: option.label, fallbackIndex: index)
                                .foregroundStyle(Color.primary)
                                .frame(width: 18, height: 12)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(option.label)
                    .accessibilityLabel(option.label)
                }
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc)")
        }
    }
}

/// Offset selection as radio buttons from top to bottom: +, 0, −.
struct LFOOffsetPicker: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            let selection = OptionBinding.make(cc: cc, part: part)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(EditorLayout.knobLabelFont)
                    .lineLimit(1)
                    .fixedSize()
                ForEach(Array(parameter.options.reversed()), id: \.value) { option in
                    Button {
                        selection.wrappedValue = option.value
                    } label: {
                        HStack(spacing: 8) {
                            RadioDot(selected: selection.wrappedValue == option.value)
                            Text(option.label)
                                .frame(minWidth: 14, minHeight: 14, alignment: .leading)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc)")
        }
    }
}
