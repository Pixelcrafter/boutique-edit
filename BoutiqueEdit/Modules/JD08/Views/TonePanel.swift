import SwiftUI

/// Header area: sound display, Level, tone selector (CC 112) with layer switches (CC 111), copy tone,
/// Solo/Legato/Unison, Portamento and the Effects/Controller buttons of the selected part.
struct TonePanel: View {
    @EnvironmentObject var model: JD08Module
    @ObservedObject var part: PartState
    /// Page of the main area; the Effects and Controller buttons switch it (off = Tones).
    @Binding var page: JD08Page

    private static let toneNames = ["A", "B", "C", "D"]

    private var toneBinding: Binding<Int> {
        Binding(
            get: { part.activeTone },
            set: { model.selectTone($0, part: part) }
        )
    }

    private func layerBinding(_ tone: Int) -> Binding<Bool> {
        Binding(
            get: { (part.layerMask >> tone) & 1 == 1 },
            set: { _ in model.toggleLayer(tone, part: part) }
        )
    }

    private func switchBinding(_ cc: UInt8) -> Binding<Bool> {
        Binding(
            get: { part.value(for: cc) >= 64 },
            set: { model.setValue($0 ? 127 : 0, for: cc, part: part) }
        )
    }

    /// Label right-aligned with the switch next to it; the switches line up vertically.
    private func switchGrid(_ rows: [(cc: UInt8, title: String)]) -> some View {
        Grid(alignment: .trailing, horizontalSpacing: 10, verticalSpacing: 14) {
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                let parameter = JD08ParameterMap.byCC[row.cc]
                let dependencyOff = parameter.map { part.isDependencyOff($0) } ?? false
                GridRow {
                    Text(row.title)
                        .lineLimit(1)
                        .fixedSize()
                        .help("CC \(row.cc)")
                    Toggle("", isOn: switchBinding(row.cc))
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        .labelsHidden()
                        .help("CC \(row.cc)")
                        .gridColumnAlignment(.leading)
                }
                .disabled(!(parameter?.canReceive ?? false) || dependencyOff)
            }
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Sound display (title bar with device and part, bank/slot/name, previous/next/send)
            SoundDisplay(module: model, store: part)

            HStack(alignment: .center, spacing: 12) {
                // Level (volume of all tones of the part), large knob with some room on both sides
                RotaryKnob(cc: JD08CC.Part.toneLevel, title: "Level", part: part)
                    .padding(.horizontal, 10)

                HStack(alignment: .top, spacing: 6) {
                    // Edit tone (A-D) with the layer checkbox below
                    VStack(spacing: 6) {
                        Text("Tones Part \(model.selectedPart.rawValue)")
                            .lineLimit(1)
                            .fixedSize()
                            .frame(height: 20)
                        // Custom segmented selector: the checkbox sits in the same column, centered below the segment.
                        HStack(spacing: 0) {
                            ForEach(0..<4, id: \.self) { index in
                                VStack(spacing: 6) {
                                    Text(Self.toneNames[index])
                                        .foregroundStyle(part.activeTone == index ? Color.white : Color.primary)
                                        .frame(width: 36, height: 24)
                                        .background(
                                            RoundedRectangle(cornerRadius: 6)
                                                .fill(part.activeTone == index ? Color.accentColor : Color.secondary.opacity(0.15))
                                                .padding(.horizontal, 1)
                                        )
                                        .contentShape(Rectangle())
                                        .onTapGesture { toneBinding.wrappedValue = index }
                                    Toggle("", isOn: layerBinding(index))
                                        .toggleStyle(.checkbox)
                                        .labelsHidden()
                                        .help("Layer: Tone \(Self.toneNames[index]) active")
                                }
                                .frame(width: 36)
                            }
                        }
                    }

                    // Copy the active tone with all parameters to the chosen target tone.
                    VStack(spacing: 6) {
                        Color.clear.frame(width: 84, height: 20)
                        Menu("Copy") {
                            ForEach(0..<4, id: \.self) { index in
                                Button("to \(Self.toneNames[index])") {
                                    model.copyActiveTone(to: index, part: part)
                                }
                                .disabled(index == part.activeTone)
                            }
                        }
                        .frame(width: 84)
                        .help("Copy all parameters of Tone \(Self.toneNames[part.activeTone]) to another tone")
                        Spacer(minLength: 0)
                    }
                    .frame(height: 72)
                }

                Spacer(minLength: 16)

                Divider().frame(height: 64)
                switchGrid([(JD08CC.Part.solo, "Solo"), (JD08CC.Part.legato, "Legato"), (JD08CC.Part.unison, "Unison")])
                Divider().frame(height: 64)
                HStack(alignment: .center, spacing: 12) {
                    switchGrid([(JD08CC.Part.portamento, "Portamento"), (JD08CC.Part.portamentoMode, "Legato")])
                    RotaryKnob(cc: JD08CC.Part.portamentoTime, title: "Time", part: part, size: EditorLayout.smallKnob)
                }
                Divider().frame(height: 64)

                // Effects and controller area (toggles; both off shows the tones)
                VStack(spacing: 8) {
                    pageButton(.effects, title: "Effects")
                    pageButton(.controller, title: "Controller")
                }
            }
            // All labels in the header use the same smaller font as the knob labels.
            .font(EditorLayout.knobLabelFont)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, EditorLayout.pagePadding)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func pageButton(_ target: JD08Page, title: String) -> some View {
        let isOn = page == target
        return Button {
            page = isOn ? .tones : target
        } label: {
            Label(title, systemImage: target.symbolName)
        }
        .buttonStyle(HeaderToggleStyle(isOn: isOn))
        .help(isOn ? "Back to the tones" : "Show \(title)")
    }
}

/// Flat gray header button with icon and text; highlighted while its page is shown.
struct HeaderToggleStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .lineLimit(1)
            .padding(.horizontal, 10)
            .frame(width: 112, height: 28, alignment: .leading)
            .foregroundStyle(isOn ? Color.white : Color.primary)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(isOn ? Color.accentColor
                               : Color.secondary.opacity(configuration.isPressed ? 0.35 : 0.15))
            )
            .contentShape(Rectangle())
    }
}
