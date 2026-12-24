import SwiftUI

/// "Parts & Controller" page: part selection with MIDI channel, followed by the controller groups (Performance etc.).
struct ControllerPageView: View {
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    /// Parameters that are operated elsewhere: header area (Level, Layer, Tone, Solo, Legato, Unison,
    /// Portamento) and Bender Range.
    private static let handledElsewhere: Set<UInt8> = [
        JD08CC.Part.solo, JD08CC.Part.legato, JD08CC.Part.unison,
        JD08CC.Part.portamento, JD08CC.Part.portamentoMode, JD08CC.Part.portamentoTime,
        JD08CC.Part.benderRangeUp, JD08CC.Part.benderRangeDown,
        JD08CC.Part.toneLevel, JD08CC.Part.layer, JD08CC.Part.activeTone
    ]

    /// Controller parameters in groups, in the order of their first appearance.
    private var groups: [ParameterGroup] {
        let parameters = JD08ParameterMap.all.filter {
            $0.section == .controller && !Self.handledElsewhere.contains($0.cc)
        }
        var order: [String] = []
        for parameter in parameters where !order.contains(parameter.group) {
            order.append(parameter.group)
        }
        return order.map { name in
            ParameterGroup(name: name, parameters: parameters.filter { $0.group == name })
        }
    }

    var body: some View {
        SideTitledBox("Parts") {
            PartsView(partA: model.partA, partB: model.partB)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        ForEach(groups) { group in
            SideTitledBox(group.name) {
                VStack(spacing: 6) {
                    ForEach(group.active) { parameter in
                        ParameterRow(parameter: parameter, part: part)
                        // Pitch bend and Bender Range belong with the mod wheel (Performance).
                        if parameter.cc == JD08CC.Part.modWheel {
                            PitchBendRow(part: part)
                            BenderRangeRow(part: part)
                        }
                    }
                    if !group.inactive.isEmpty {
                        Divider()
                            .padding(.vertical, 4)
                        ForEach(group.inactive) { parameter in
                            ParameterRow(parameter: parameter, part: part)
                        }
                    }
                }
                .padding(8)
            }
        }
    }
}

struct ParameterGroup: Identifiable {
    let name: String
    let parameters: [JD08Parameter]
    var id: String { name }
    var active: [JD08Parameter] { parameters.filter { !$0.isDisabled } }
    var inactive: [JD08Parameter] { parameters.filter { $0.isDisabled } }
}

/// One row of the controller page: label on the left, followed by a momentary button, switch,
/// slider or selection, depending on the parameter type.
struct ParameterRow: View {
    let parameter: JD08Parameter
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    /// Minimum height of all rows (equals the height of a switch) so that the spacing stays uniform.
    static let rowHeight: CGFloat = 24
    /// Width of the label on the left.
    static let labelWidth: CGFloat = 130
    /// Controls shown as fixed-width sliders with tick marks (mod wheel, expression).
    static let tickedSliderCCs: Set<UInt8> = [JD08CC.Part.modWheel, JD08CC.Part.expression]
    static let tickedSliderWidth: CGFloat = 300
    /// Half the diameter of the thumb: the thumb center runs from lo+inset to hi-inset.
    static let thumbInset: CGFloat = 10

    /// Valid value range of the control (in display values if the parameter is scaled).
    private var valueRange: ClosedRange<Double> {
        if let lo = parameter.scaleMin, parameter.scaleMax != nil {
            // A special value (e.g. Release) lies one above the scale.
            return Double(lo)...Double(parameter.displayMax)
        }
        return Double(parameter.minValue)...Double(parameter.maxValue)
    }

    private var dependencyOff: Bool { part.isDependencyOff(parameter) }

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 4) {
                Text(parameter.label)
                if parameter.needsVerification {
                    Image(systemName: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                        .help("Value encoding is not in the Roland chart – check on the device")
                }
            }
            .frame(width: Self.labelWidth, alignment: .leading)

            if parameter.isMomentary {
                momentaryButton
                Spacer(minLength: 0)
            } else if parameter.isSwitch {
                Toggle("", isOn: switchBinding)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .disabled(!parameter.canReceive)
                Spacer(minLength: 0)
            } else if parameter.options.isEmpty {
                sliderControl
            } else {
                if parameter.options.count > 3 {
                    optionPicker.pickerStyle(.menu)
                } else {
                    optionPicker.pickerStyle(.segmented)
                }
                Spacer(minLength: 0)
            }
        }
        .frame(minHeight: Self.rowHeight)
        .opacity(parameter.isDisabled || dependencyOff ? 0.45 : 1)
        .disabled(parameter.isDisabled || dependencyOff)
        .help(parameter.isDisabled ? "No control on the device, function unconfirmed – disabled" : "")
    }

    @ViewBuilder
    private var sliderControl: some View {
        if Self.tickedSliderCCs.contains(parameter.cc) {
            tickedSlider
                .frame(maxWidth: Self.tickedSliderWidth)
            Spacer(minLength: 0)
        } else {
            Slider(value: sliderBinding, in: valueRange, step: 1)
                .disabled(!parameter.canReceive)
        }
    }

    /// Slider without its own scale; instead a coarse scale with ten tick marks.
    private var tickedSlider: some View {
        Slider(value: sliderBinding, in: valueRange)
            .overlay(alignment: .bottom) {
                Canvas { context, size in
                    // Ten ticks, evenly spaced; the first and last sit at the end points.
                    let count = 10
                    let usable = max(size.width - 2 * Self.thumbInset, 0)
                    for index in 0..<count {
                        let x = Self.thumbInset + CGFloat(index) / CGFloat(count - 1) * usable
                        context.fill(Path(CGRect(x: x - 0.5, y: 0, width: 1, height: 4)),
                                     with: .color(.secondary.opacity(0.6)))
                    }
                }
                .frame(height: 4)
                .offset(y: 5)
                .allowsHitTesting(false)
            }
            .disabled(!parameter.canReceive)
    }

    private var switchBinding: Binding<Bool> {
        Binding(
            get: { part.value(for: parameter.cc) >= 64 },
            set: { model.setValue($0 ? 127 : 0, for: parameter.cc, part: part) }
        )
    }

    /// Momentary button: sends 127 only while pressed, 0 (off) on release.
    private var momentaryButton: some View {
        let pressed = part.value(for: parameter.cc) > 0
        return Label("Hold", systemImage: "button.horizontal.top.press")
            .frame(minWidth: 110)
            .padding(.vertical, 4)
            .padding(.horizontal, 12)
            .background(RoundedRectangle(cornerRadius: 6).fill(pressed ? Color.accentColor : Color.secondary.opacity(0.2)))
            .foregroundStyle(pressed ? Color.white : Color.primary)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if part.value(for: parameter.cc) == 0 { model.setValue(127, for: parameter.cc, part: part) }
                    }
                    .onEnded { _ in
                        model.setValue(0, for: parameter.cc, part: part)
                    }
            )
            .opacity(parameter.canReceive ? 1 : 0.45)
            .allowsHitTesting(parameter.canReceive)
    }

    private var optionPicker: some View {
        Picker("", selection: OptionBinding.make(cc: parameter.cc, part: part, model: model)) {
            ForEach(parameter.options, id: \.value) { option in
                Text(option.label).tag(option.value)
            }
        }
        .labelsHidden()
        .disabled(!parameter.canReceive)
    }

    private var sliderBinding: Binding<Double> {
        Binding(
            get: {
                let value = part.value(for: parameter.cc)
                return Double(parameter.isScaled ? parameter.displayValue(forCC: value) : value)
            },
            set: { newValue in
                let shown = Int(newValue.rounded())
                let value = parameter.isScaled ? parameter.ccValue(forDisplay: shown) : shown
                if value == part.value(for: parameter.cc) { return }
                model.setValue(value, for: parameter.cc, part: part)
            }
        )
    }
}

/// Pitch bend is not a CC message but its own MIDI message (14 bit, center 8192).
/// The slider uses the full resolution 0...16383 and springs back on release.
struct PitchBendRow: View {
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    private var binding: Binding<Double> {
        Binding(
            get: { Double(part.pitchBend) },
            set: { model.setPitchBend(Int($0.rounded()), part: part) }
        )
    }

    var body: some View {
        HStack(spacing: 10) {
            Text("Pitchbend")
                .frame(width: ParameterRow.labelWidth, alignment: .leading)
            Slider(value: binding, in: 0...16383) { editing in
                // Like a pitch bend wheel: back to center on release.
                if !editing {
                    model.setPitchBend(8192, part: part)
                }
            }
            .frame(maxWidth: ParameterRow.tickedSliderWidth)
            Spacer(minLength: 0)
        }
        .frame(minHeight: ParameterRow.rowHeight)
    }
}

/// Bender Range: Up and Down side by side, below the pitch bend slider.
struct BenderRangeRow: View {
    @ObservedObject var part: PartState

    var body: some View {
        HStack(spacing: 10) {
            Text("Bender Range")
                .frame(width: ParameterRow.labelWidth, alignment: .leading)
            HStack(spacing: 8) {
                Text("Up")
                CompactOptions(cc: JD08CC.Part.benderRangeUp, part: part)
            }
            HStack(spacing: 8) {
                Text("Down")
                CompactOptions(cc: JD08CC.Part.benderRangeDown, part: part)
            }
            Spacer(minLength: 0)
        }
        .frame(minHeight: ParameterRow.rowHeight)
    }
}
