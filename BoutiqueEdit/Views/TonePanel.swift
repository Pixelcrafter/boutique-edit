import SwiftUI

/// Header area: Level, tone selector (CC 112) with layer switches (CC 111), copy tone, Send to JD,
/// Solo/Legato/Unison and Portamento of the selected part.
struct TonePanel: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var part: PartState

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
        Group {
            HStack(alignment: .top, spacing: 12) {
                // Level (volume of all tones of the part)
                RotaryKnob(cc: JD08CC.Part.toneLevel, title: "Level", part: part, size: ToneLayout.smallKnob)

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
                .padding(.top, 0)

                // Copy Tone: copy the active tone with all parameters to the selected target tone;
                // next to it "Send to JD": send all tone values to the device.
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 6) {
                        Text("Copy Tone")
                            .frame(height: 20)
                        HStack(spacing: 4) {
                            ForEach(0..<4, id: \.self) { index in
                                Button("to \(Self.toneNames[index])") {
                                    model.copyActiveTone(to: index, part: part)
                                }
                                .buttonStyle(ToneButtonStyle(width: 36))
                                .disabled(index == part.activeTone)
                                .help("Copy all parameters of Tone \(Self.toneNames[part.activeTone]) to Tone \(Self.toneNames[index])")
                            }
                        }
                    }
                    VStack(spacing: 6) {
                        Color.clear.frame(height: 20)
                        Button("Send to JD") {
                            model.sendAllValues(part: part)
                        }
                        .buttonStyle(ToneButtonStyle(width: 60))
                        .help("Send Wavegenerator, Filter, Amplifier and LFO 1/2 of all four tones plus Solo, Legato, Unison and Portamento to the JD-08")
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)

                Spacer(minLength: 16)

                Divider().frame(height: 64)
                switchGrid([(JD08CC.Part.solo, "Solo"), (JD08CC.Part.legato, "Legato"), (JD08CC.Part.unison, "Unison")])
                Divider().frame(height: 64)
                HStack(alignment: .center, spacing: 12) {
                    switchGrid([(JD08CC.Part.portamento, "Portamento"), (JD08CC.Part.portamentoMode, "Legato")])
                    RotaryKnob(cc: JD08CC.Part.portamentoTime, title: "Time", part: part, size: ToneLayout.smallKnob)
                }
            }
            .padding(.horizontal, 8)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}


/// Flat gray button with the height of the tone selector (24 pt).
struct ToneButtonStyle: ButtonStyle {
    let width: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: width, height: 24)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.secondary.opacity(configuration.isPressed ? 0.35 : 0.15))
            )
            .contentShape(Rectangle())
    }
}
