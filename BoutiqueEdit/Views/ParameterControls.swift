import SwiftUI

// Shared controls of the wavegenerator, filter, amplifier, LFO and controller sections.

/// Selection from an option list: binding for menu, segmented control and radio buttons (`RadioDot`).
enum OptionBinding {
    static func make(cc: UInt8, part: PartState, model: AppModel) -> Binding<Int> {
        Binding(
            get: { part.nearestOptionValue(for: cc) },
            set: { model.setValue($0, for: cc, part: part) }
        )
    }
}

/// Dropdown with the title above it.
struct ParameterMenu: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    var width: CGFloat = 190
    /// Optional: shorter labels for the entries.
    var shortLabel: ((String) -> String)? = nil
    @EnvironmentObject var model: AppModel

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc] {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(EditorLayout.knobLabelFont)
                Picker("", selection: OptionBinding.make(cc: cc, part: part, model: model)) {
                    ForEach(parameter.options, id: \.value) { option in
                        Text(shortLabel?(option.label) ?? option.label).tag(option.value)
                    }
                }
                .labelsHidden()
                .frame(width: width)
            }
            .disabled(!parameter.canReceive)
            .help("CC \(cc)")
        }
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
                if !title.isEmpty { Text(title).font(EditorLayout.knobLabelFont) }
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
                    .font(EditorLayout.knobLabelFont)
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
