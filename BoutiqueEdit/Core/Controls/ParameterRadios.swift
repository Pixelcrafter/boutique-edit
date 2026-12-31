import SwiftUI

/// Rows of the radio groups: same height for text and icons, so that groups placed side by side line up.
private enum RadioRows {
    static let rowHeight: CGFloat = 18
    static let spacing: CGFloat = 4
}

/// The shared frame of the radio groups: optional title above, one row per option of the parameter.
/// `rowContent` provides what follows the radio dot (text, icon).
private struct RadioGroup<RowContent: View>: View {
    let cc: UInt8
    let title: String?
    @ObservedObject var part: ParameterStore
    let rowContent: (Int, ParameterOption) -> RowContent

    init(cc: UInt8, title: String?, part: ParameterStore,
         @ViewBuilder rowContent: @escaping (Int, ParameterOption) -> RowContent) {
        self.cc = cc
        self.title = title
        self._part = ObservedObject(wrappedValue: part)
        self.rowContent = rowContent
    }

    var body: some View {
        if let parameter = part.definition(for: cc) {
            let selection = OptionBinding.make(cc: cc, part: part)
            VStack(alignment: .leading, spacing: RadioRows.spacing) {
                if let title = title {
                    Text(title)
                        .font(EditorLayout.knobLabelFont)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.bottom, 2)
                }
                ForEach(Array(parameter.options.enumerated()), id: \.element.value) { index, option in
                    Button {
                        selection.wrappedValue = option.value
                    } label: {
                        HStack(spacing: 8) {
                            RadioDot(selected: selection.wrappedValue == option.value)
                            rowContent(index, option)
                        }
                        .frame(height: RadioRows.rowHeight)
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

/// Options of a parameter as radio buttons below each other (text), optionally with a title above.
struct ParameterRadios: View {
    let cc: UInt8
    var title: String? = nil
    @ObservedObject var part: ParameterStore

    var body: some View {
        RadioGroup(cc: cc, title: title, part: part) { _, option in
            Text(option.label)
                .lineLimit(1)
                .fixedSize()
        }
    }
}

/// Selection as radio buttons below each other; each entry shows an icon (see `WaveformIcon`). With `showsLabels`
/// the option label follows the icon, otherwise the name only appears as a tooltip.
struct WaveformRadios: View {
    let cc: UInt8
    var title: String? = nil
    var showsLabels = false
    @ObservedObject var part: ParameterStore

    var body: some View {
        RadioGroup(cc: cc, title: title, part: part) { index, option in
            HStack(spacing: 8) {
                WaveformIcon(kind: option.label, fallbackIndex: index)
                    .foregroundStyle(Color.primary)
                    .frame(width: 18, height: 12)
                if showsLabels {
                    Text(option.label)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
            .help(option.label)
            .accessibilityLabel(option.label)
        }
    }
}
