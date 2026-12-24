import SwiftUI

/// One LFO: Rate, Delay and Fade (small knobs) on the left with Key Trigger (switch) below, and after a
/// divider on the right Waveform (radio buttons with icon) and Offset (+, 0, −) side by side.
struct LFOView: View {
    @ObservedObject var part: PartState
    let lfo: JD08CC.LFO

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 16) {
                    RotaryKnob(cc: lfo.rate, title: "Rate", part: part, size: ToneLayout.smallKnob)
                    RotaryKnob(cc: lfo.delay, title: "Delay", part: part, size: ToneLayout.smallKnob)
                    RotaryKnob(cc: lfo.fade, title: "Fade", part: part, size: ToneLayout.smallKnob)
                }
                CompactSwitch(cc: lfo.keyTrigger, part: part, title: "Key Trigger")
                    .padding(.leading, 8)
            }
            Divider()
            HStack(alignment: .top, spacing: 20) {
                LFOWaveformPicker(cc: lfo.waveform, title: "Waveform", part: part)
                LFOOffsetPicker(cc: lfo.offset, title: "Offset", part: part)
            }
        }
        .padding(8)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Round selection dot: blue with a white center when selected, otherwise filled light gray.
struct RadioDot: View {
    let selected: Bool

    var body: some View {
        Circle()
            .fill(selected ? Color.accentColor : Color.secondary.opacity(0.25))
            .frame(width: 14, height: 14)
            .overlay(Circle().fill(Color.white).frame(width: 5, height: 5).opacity(selected ? 1 : 0))
    }
}

/// Waveform selection as stacked radio buttons; each entry shows a waveform icon instead of text
/// (the name appears as a tooltip).
struct LFOWaveformPicker: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            let selection = OptionBinding.make(cc: cc, part: part, model: model)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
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
                                .frame(width: 21, height: 14)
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
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            let selection = OptionBinding.make(cc: cc, part: part, model: model)
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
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

/// Icon of an LFO waveform. The line paths come from the supplied SVG graphics
/// (viewBox 45 x 30, line width 5, round caps and joins) and are scaled proportionally to the icon size.
struct WaveformIcon: View {
    let kind: String
    let fallbackIndex: Int

    private static let viewBox = CGSize(width: 45, height: 30)
    private static let strokeWidth: CGFloat = 5

    /// Corner points in SVG coordinates.
    private var points: [CGPoint] {
        let name = kind.lowercased()
        let raw: [(CGFloat, CGFloat)]
        if name.contains("tri") || (name.isEmpty && fallbackIndex == 0) {
            raw = [(2.5, 17), (13.5, 2.5), (31.5, 27.5), (42.5, 13)]
        } else if name.contains("saw") {
            raw = [(2.5, 27.5), (42, 2.5), (42, 27.5)]
        } else if name.contains("square") {
            raw = [(42.5, 2.5), (42.5, 27.5), (22.5, 27.5), (22.5, 2.5), (2.5, 2.5), (2.5, 27.5)]
        } else if name.contains("sample") || name.contains("hold") {
            raw = [(42.5, 23), (42.5, 16.5), (34.5, 16.5), (34.5, 27.5), (26.5, 27.5), (26.5, 2.5),
                   (18, 2.5), (18, 20.5), (10.5, 20.5), (10.5, 10.5), (2.5, 10.5), (2.5, 16.5)]
        } else {
            // Random
            raw = [(42.5, 18), (34.1, 2.5), (26.5, 27.5), (18, 8.5), (10.5, 19), (2.5, 2.5)]
        }
        return raw.map { CGPoint(x: $0.0, y: $0.1) }
    }

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / Self.viewBox.width, size.height / Self.viewBox.height)
            let offset = CGPoint(x: (size.width - Self.viewBox.width * scale) / 2,
                                 y: (size.height - Self.viewBox.height * scale) / 2)
            var path = Path()
            for (i, p) in points.enumerated() {
                let point = CGPoint(x: offset.x + p.x * scale, y: offset.y + p.y * scale)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            context.stroke(path, with: .foreground,
                           style: StrokeStyle(lineWidth: Self.strokeWidth * scale, lineCap: .round, lineJoin: .round))
        }
    }
}
