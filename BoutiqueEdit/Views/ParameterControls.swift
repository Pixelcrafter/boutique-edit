import SwiftUI

// Shared controls of the wavegenerator, filter, amplifier, LFO and controller sections.

/// Selection from an option list: binding for menu, segmented control and radio buttons.
enum OptionBinding {
    static func make(cc: UInt8, part: PartState, model: AppModel) -> Binding<Int> {
        Binding(
            get: { part.nearestOptionValue(for: cc) },
            set: { model.setValue($0, for: cc, part: part) }
        )
    }
}

/// Dropdown with the title above it, or (inline) with the title to the left of the field and without the "(Default)" suffix.
struct ParameterMenu: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    var width: CGFloat = 190
    var inline = false
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            let picker = Picker("", selection: OptionBinding.make(cc: cc, part: part, model: model)) {
                ForEach(parameter.options, id: \.value) { option in
                    Text(inline ? option.label.replacingOccurrences(of: " (Default)", with: "") : option.label)
                        .tag(option.value)
                }
            }
            .labelsHidden()
            .frame(width: width)
            Group {
                if inline {
                    HStack(spacing: 8) {
                        Text(title)
                        picker
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                        picker
                    }
                }
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc)")
        }
    }
}

/// Segmented control for a few options (e.g. filter type, LFO selection), title above.
struct ParameterSegmented: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    /// Optional: shorter labels for the segments.
    var shortLabel: ((String) -> String)? = nil
    /// Alignment of the title above the control.
    var titleAlignment: HorizontalAlignment = .leading
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            VStack(alignment: titleAlignment, spacing: 4) {
                if !title.isEmpty { Text(title) }
                Picker("", selection: OptionBinding.make(cc: cc, part: part, model: model)) {
                    ForEach(parameter.options, id: \.value) { option in
                        Text(shortLabel?(option.label) ?? option.label).tag(option.value)
                    }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                .fixedSize()
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc)")
        }
    }
}

/// Slider with a center position (center biased): the blue bar runs from the center to the thumb,
/// the value sits centered directly above the thumb and moves along while dragging.
/// The label sits to the left of the slider; the scale has a tick for every value,
/// with the middle one drawn thicker.
struct CenteredSlider: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    var width: CGFloat = 300
    @EnvironmentObject var model: AppModel

    /// Half the thumb diameter: the thumb center runs from inset to width - inset.
    private static let inset: CGFloat = 10

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc], let lo = parameter.scaleMin, let hi = parameter.scaleMax {
            let shown = parameter.displayValue(forCC: part.value(for: cc))
            let usable = width - 2 * Self.inset
            let thumbX = Self.inset + CGFloat(shown - lo) / CGFloat(max(hi - lo, 1)) * usable
            let centerX = Self.inset + 0.5 * usable
            HStack(alignment: .top, spacing: 10) {
                // Label level with the track
                Text(title)
                    .fixedSize()
                    .padding(.top, 19)
                VStack(spacing: 4) {
                    // Value directly above the thumb
                    Text(shown > 0 && lo < 0 ? "+\(shown)" : "\(shown)")
                        .font(.caption.monospacedDigit())
                        .fixedSize()
                        .position(x: thumbX, y: 7)
                        .frame(width: width, height: 14)
                    // Track, bar from the center, and thumb
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.secondary.opacity(0.3))
                            .frame(width: width, height: 4)
                        Capsule()
                            .fill(Color.accentColor)
                            .frame(width: abs(thumbX - centerX), height: 4)
                            .offset(x: min(thumbX, centerX))
                        Circle()
                            .fill(Color.white)
                            .overlay(Circle().stroke(Color.secondary.opacity(0.4), lineWidth: 1))
                            .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
                            .frame(width: 2 * Self.inset, height: 2 * Self.inset)
                            .offset(x: thumbX - Self.inset)
                    }
                    .frame(width: width, height: 20)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { g in
                                let f = min(max((g.location.x - Self.inset) / usable, 0), 1)
                                apply(lo + Int((f * CGFloat(hi - lo)).rounded()), parameter: parameter)
                            }
                    )
                    .simultaneousGesture(TapGesture(count: 2).onEnded { apply(0, parameter: parameter) })
                    // Scale: one tick per value, the middle one thicker and slightly longer
                    Canvas { context, _ in
                        let count = hi - lo + 1
                        let middle = (count - 1) / 2
                        for index in 0..<count {
                            let x = Self.inset + CGFloat(index) / CGFloat(max(count - 1, 1)) * usable
                            let isMiddle = index == middle && count % 2 == 1
                            context.fill(Path(CGRect(x: x - (isMiddle ? 1.5 : 0.5), y: 0,
                                                     width: isMiddle ? 3 : 1, height: isMiddle ? 6 : 4)),
                                         with: .color(.secondary.opacity(isMiddle ? 0.9 : 0.6)))
                        }
                    }
                    .frame(width: width, height: 6, alignment: .top)
                    .allowsHitTesting(false)
                }
                .frame(width: width)
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc), double-click: center")
        }
    }

    private func apply(_ display: Int, parameter: JD08Parameter) {
        let value = parameter.ccValue(forDisplay: display)
        if value == part.value(for: cc) { return }
        model.setValue(value, for: cc, part: part)
    }
}

/// Selection as stacked radio buttons, title above.
struct ParameterRadio: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .lineLimit(1)
                    .fixedSize()
                Picker("", selection: OptionBinding.make(cc: cc, part: part, model: model)) {
                    ForEach(parameter.options, id: \.value) { option in
                        Text(option.label).tag(option.value)
                    }
                }
                .labelsHidden()
                .pickerStyle(.radioGroup)
                .fixedSize()
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc)")
        }
    }
}

/// Label directly to the left of a switch, without a separate value display.
struct CompactSwitch: View {
    let cc: UInt8
    @ObservedObject var part: PartState
    /// Optional: custom label instead of the parameter name.
    var title: String? = nil
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            HStack(spacing: 8) {
                Text(title ?? parameter.label)
                    .help("CC \(cc)")
                Toggle("", isOn: Binding(
                    get: { part.value(for: cc) >= 64 },
                    set: { model.setValue($0 ? 127 : 0, for: cc, part: part) }
                ))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .labelsHidden()
                .help("CC \(cc)")
            }
            .disabled(!parameter.canReceive || parameter.isDisabled || part.isDependencyOff(parameter))
        }
    }
}

/// Selection (segmented or menu) without a label and without a separate value display.
struct CompactOptions: View {
    let cc: UInt8
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            let dependencyOff = part.isDependencyOff(parameter)
            Picker("", selection: OptionBinding.make(cc: cc, part: part, model: model)) {
                ForEach(parameter.options, id: \.value) { option in
                    Text(option.label).tag(option.value)
                }
            }
            .labelsHidden()
            .fixedSize()
            .help("CC \(cc)")
            .modifier(CompactPickerStyle(isMenu: parameter.options.count > 3))
            .disabled(!parameter.canReceive || dependencyOff)
            .opacity(dependencyOff ? 0.45 : 1)
        }
    }
}

private struct CompactPickerStyle: ViewModifier {
    let isMenu: Bool
    func body(content: Content) -> some View {
        if isMenu { content.pickerStyle(.menu) } else { content.pickerStyle(.segmented) }
    }
}
