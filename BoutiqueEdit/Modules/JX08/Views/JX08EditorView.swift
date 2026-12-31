import SwiftUI
import AppKit

/// Editor of the JX-08: header area (sound display, voice mode, portamento) above the panel with all sections.
struct JX08EditorView: View {
    @ObservedObject var module: JX08Module

    var body: some View {
        VStack(spacing: 0) {
            JX08Header(state: module.state, module: module)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)
                .padding(.bottom, 10)
                .background(Color(nsColor: .windowBackgroundColor))
            Divider()
            JX08Panel(state: module.state)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }
}

/// Popover of the sound display: MIDI channel of the JX-08.
struct JX08ChannelView: View {
    @ObservedObject var state: JX08State

    var body: some View {
        Stepper(value: $state.channel, in: 1...16) {
            Text("Channel \(state.channel)")
                .lineLimit(1)
                .fixedSize()
        }
        .padding(8)
        .help("Must match the MIDI channel setting of the JX-08")
    }
}

/// Header area next to the sound display: voice mode and portamento.
struct JX08Header: View {
    @ObservedObject var state: JX08State
    let module: JX08Module

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            SoundDisplay(module: module, store: state)

            HStack(alignment: .center, spacing: 16) {
                ParameterSegmented(cc: JX08CC.Voice.mode, title: "Voice Mode", part: state)
                Divider().frame(height: 64)
                HStack(alignment: .center, spacing: 12) {
                    CompactSwitch(cc: JX08CC.Voice.portamentoSwitch, part: state)
                    RotaryKnob(cc: JX08CC.Voice.portamentoTime, title: "Time", part: state, size: EditorLayout.smallKnob)
                }
                Spacer(minLength: 0)
            }
            .font(EditorLayout.knobLabelFont)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 10)
        }
        .padding(.horizontal, EditorLayout.pagePadding)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// All sections of the JX-08 in two rows: LFO, DCO-1, DCO-2, DCO common, mixer / VCF, VCA, envelope 1 and 2.
struct JX08Panel: View {
    @ObservedObject var state: JX08State

    private let rowTwoHeight: CGFloat = 205
    private let rowThreeHeight: CGFloat = 195
    private let cell: CGFloat = 52

    private func knob(_ cc: UInt8, _ title: String, large: Bool = false) -> some View {
        RotaryKnob(cc: cc, title: title, part: state, size: large ? EditorLayout.largeKnob : EditorLayout.smallKnob)
            .frame(width: large ? cell + 10 : cell)
    }

    /// One DCO group: a larger heading above its controls. Without a title, an invisible
    /// placeholder keeps the controls level with the titled groups.
    private func dcoSection<Content: View>(_ title: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.headline)
            } else {
                Text(" ").font(.headline).hidden()
            }
            HStack(alignment: .top, spacing: 14) { content() }
        }
        .padding(.horizontal, 10)
    }

    /// `fills`: the box takes all remaining width of its row (the last box of a row, flush with the window edge).
    private func box<Content: View>(_ title: String, height: CGFloat?, fills: Bool = false,
                                    @ViewBuilder content: () -> Content) -> some View {
        SideTitledBox(title) {
            content()
                .padding(10)
                .frame(maxWidth: fills ? CGFloat.infinity : nil, minHeight: height, maxHeight: height, alignment: .topLeading)
        }
        .fixedSize(horizontal: !fills, vertical: false)
    }

    private func envelopeBox(_ title: String, _ ccs: (attack: UInt8, decay: UInt8, sustain: UInt8, release: UInt8, key: UInt8)) -> some View {
        box(title, height: rowThreeHeight) {
            EnvelopeView(spec: .jx08ADSR(attack: ccs.attack, decay: ccs.decay, sustain: ccs.sustain, release: ccs.release),
                         timeKeyFollowCC: ccs.key, part: state, timeKeyFollowTitle: "KF",
                         graphWidth: 5 * EditorLayout.knobCell + EditorLayout.tkfGap)
        }
    }

    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: EditorLayout.sectionSpacing) {
                HStack(alignment: .top, spacing: EditorLayout.sectionSpacing) {
                    box("DCO", height: nil, fills: true) {
                        HStack(alignment: .top, spacing: 0) {
                            dcoSection("DCO 1") {
                                WaveformRadios(cc: JX08CC.DCO.dco1Waveform, title: "Waveform", part: state)
                                ParameterRadios(cc: JX08CC.DCO.dco1Range, title: "Range", part: state)
                                knob(JX08CC.DCO.dco1Tune, "Tune", large: true)
                                VStack(spacing: 4) {
                                    knob(JX08CC.DCO.dco1Env, "Env")
                                    knob(JX08CC.DCO.dco1LFO, "LFO")
                                }
                            }
                            Divider().padding(.horizontal, 8)
                            dcoSection("DCO 2") {
                                WaveformRadios(cc: JX08CC.DCO.dco2Waveform, title: "Waveform", part: state)
                                ParameterRadios(cc: JX08CC.DCO.dco2Range, title: "Range", part: state)
                                VStack(spacing: 4) {
                                    knob(JX08CC.DCO.dco2Tune, "Tune", large: true)
                                    knob(JX08CC.DCO.dco2Fine, "Fine", large: true)
                                }
                                VStack(spacing: 4) {
                                    knob(JX08CC.DCO.dco2Env, "Env")
                                    knob(JX08CC.DCO.dco2LFO, "LFO")
                                }
                            }
                            Divider().padding(.horizontal, 8)
                            dcoSection(nil) {
                                ParameterRadios(cc: JX08CC.DCO.crossMod, title: "X-Mod", part: state)
                            }
                            Divider().padding(.horizontal, 8)
                            // Setting for both DCOs
                            dcoSection(nil) {
                                WaveformRadios(cc: JX08CC.DCO.envMode, title: "Env Select", showsLabels: true, part: state)
                            }
                        }
                    }
                }

                HStack(alignment: .top, spacing: EditorLayout.sectionSpacing) {
                    box("VCF", height: rowTwoHeight) {
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 8) {
                                HStack(alignment: .top, spacing: 28) {
                                    knob(JX08CC.VCF.cutoff, "Cutoff", large: true)
                                    knob(JX08CC.VCF.resonance, "Resonance", large: true)
                                }
                                HStack(alignment: .top, spacing: 0) {
                                    knob(JX08CC.VCF.hpf, "HPF")
                                    knob(JX08CC.VCF.env, "Env")
                                    knob(JX08CC.VCF.keyFollow, "KF")
                                    knob(JX08CC.VCF.lfo, "LFO")
                                }
                            }
                            Divider().padding(.horizontal, 8)
                            WaveformRadios(cc: JX08CC.VCF.envMode, title: "Env Select", showsLabels: true, part: state)
                        }
                    }
                    box("VCA", height: rowTwoHeight) {
                        VStack(alignment: .leading, spacing: 8) {
                            knob(JX08CC.VCA.level, "Level", large: true)
                                .frame(maxWidth: .infinity)
                            WaveformRadios(cc: JX08CC.VCA.envMode, title: "Env Select", showsLabels: true, part: state)
                        }
                        .padding(.horizontal, 10)
                    }
                    box("MIX", height: rowTwoHeight, fills: true) {
                        HStack(alignment: .top, spacing: 12) {
                            VStack(spacing: 4) {
                                knob(JX08CC.Mixer.dco1Level, "DCO 1", large: true)
                                knob(JX08CC.Mixer.dco2Level, "DCO 2", large: true)
                            }
                            Divider().padding(.horizontal, 8)
                            // Env Select chooses the envelope for the DCO-2 level
                            VStack(alignment: .leading, spacing: 8) {
                                knob(JX08CC.Mixer.env, "Env")
                                WaveformRadios(cc: JX08CC.Mixer.envMode, title: "Env Select", showsLabels: true, part: state)
                            }
                        }
                        .padding(.horizontal, 10)
                    }
                }

                HStack(alignment: .top, spacing: EditorLayout.sectionSpacing) {
                    envelopeBox("ENVELOPE 1", (JX08CC.Env1.attack, JX08CC.Env1.decay, JX08CC.Env1.sustain, JX08CC.Env1.release, JX08CC.Env1.keyFollow))
                    envelopeBox("ENVELOPE 2", (JX08CC.Env2.attack, JX08CC.Env2.decay, JX08CC.Env2.sustain, JX08CC.Env2.release, JX08CC.Env2.keyFollow))
                    box("LFO", height: rowThreeHeight, fills: true) {
                        HStack(alignment: .top, spacing: 12) {
                            HStack(alignment: .top, spacing: 0) {
                                knob(JX08CC.LFO.rate, "Rate")
                                knob(JX08CC.LFO.delay, "Delay")
                            }
                            Divider()
                            WaveformRadios(cc: JX08CC.LFO.waveform, title: "Waveform", part: state)
                        }
                    }
                }
            }
            .padding(EditorLayout.pagePadding)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}
