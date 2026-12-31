// JX08ParameterMap.swift
// Source: Roland JX-08 Reference, MIDI Implementation Chart (Part), v1.00 (CC numbers and names), plus the
// community list on midi.guide for the value assignments of the waveforms and ranges. Control change only.
// Everything with `needsVerification` is a first guess and has to be checked on the device.

import Foundation

enum JX08Section: String, CaseIterable {
    case lfo, dco, mixer, vcf, vca, env, voice
    /// Performance controls (mod wheel, pedals, ...): not part of a sound.
    case performance
}

extension ParameterDefinition {
    /// The JX-08 section of the parameter.
    var jx08Section: JX08Section? { JX08Section(rawValue: section) }
}

enum JX08ParameterMap {
    private static func knob(_ id: String, _ cc: UInt8, _ label: String, _ section: JX08Section, _ group: String,
                             bipolar: Bool = false, initial: Int? = nil, scale: ClosedRange<Int>? = nil,
                             verify: Bool = false) -> ParameterDefinition {
        ParameterDefinition(id: id, cc: cc, label: label, section: section.rawValue, group: group, canSend: true,
                            canReceive: true, needsVerification: verify, options: [], isBipolar: bipolar,
                            isNote: false, isDisabled: false, ignoreIncoming: false, defaultValue: initial,
                            scaleMin: scale?.lowerBound, scaleMax: scale?.upperBound)
    }

    private static func choice(_ id: String, _ cc: UInt8, _ label: String, _ section: JX08Section, _ group: String,
                               _ options: [(Int, String)], verify: Bool = true, isSwitch: Bool = false,
                               requiresCC: UInt8? = nil, initial: Int? = nil) -> ParameterDefinition {
        ParameterDefinition(id: id, cc: cc, label: label, section: section.rawValue, group: group, canSend: true,
                            canReceive: true, needsVerification: verify,
                            options: options.map { ParameterOption(value: $0.0, label: $0.1) }, isBipolar: false,
                            isNote: false, isDisabled: false, ignoreIncoming: false, defaultValue: initial,
                            isSwitch: isSwitch, requiresCC: requiresCC)
    }

    /// Performance control: recognized by the device, not part of a sound.
    private static func performance(_ id: String, _ cc: UInt8, _ label: String) -> ParameterDefinition {
        ParameterDefinition(id: id, cc: cc, label: label, section: JX08Section.performance.rawValue,
                            group: "Performance", canSend: false, canReceive: true, needsVerification: false,
                            options: [], isBipolar: false, isNote: false, isDisabled: false, ignoreIncoming: false)
    }

    private static let waveforms = [(0, "Saw"), (42, "Pulse"), (85, "Square"), (127, "Noise")]
    private static let ranges = [(0, "16'"), (42, "8'"), (85, "4'"), (127, "2'")]
    /// Envelope selection with polarity (1/2, normal/inverse). Assignment of the values is a guess.
    private static let envModes = [(0, "Env 1"), (42, "Env 1 inv"), (85, "Env 2"), (127, "Env 2 inv")]

    static let all: [ParameterDefinition] = [
        // LFO
        knob("lfoRate", JX08CC.LFO.rate, "LFO Rate", .lfo, "LFO"),
        knob("lfoDelay", JX08CC.LFO.delay, "LFO Delay", .lfo, "LFO"),
        choice("lfoWaveform", JX08CC.LFO.waveform, "LFO Waveform", .lfo, "LFO",
               [(0, "Sine"), (64, "Square"), (127, "Random")]),
        // DCO-1
        choice("dco1Waveform", JX08CC.DCO.dco1Waveform, "DCO-1 Waveform", .dco, "DCO-1", waveforms, verify: false),
        choice("dco1Range", JX08CC.DCO.dco1Range, "DCO-1 Range", .dco, "DCO-1", ranges, verify: false),
        knob("dco1LFO", JX08CC.DCO.dco1LFO, "DCO-1 LFO", .dco, "DCO-1"),
        knob("dco1Env", JX08CC.DCO.dco1Env, "DCO-1 Env", .dco, "DCO-1"),
        knob("dco1Tune", JX08CC.DCO.dco1Tune, "DCO-1 Tune", .dco, "DCO-1", bipolar: true, scale: -12...12, verify: true),
        // DCO-2
        choice("dco2Waveform", JX08CC.DCO.dco2Waveform, "DCO-2 Waveform", .dco, "DCO-2", waveforms, verify: false),
        choice("dco2Range", JX08CC.DCO.dco2Range, "DCO-2 Range", .dco, "DCO-2", ranges, verify: false),
        knob("dco2Tune", JX08CC.DCO.dco2Tune, "DCO-2 Tune", .dco, "DCO-2", bipolar: true, scale: -12...12, verify: true),
        knob("dco2Fine", JX08CC.DCO.dco2Fine, "DCO-2 Fine", .dco, "DCO-2", bipolar: true, scale: -50...50, verify: true),
        knob("dco2LFO", JX08CC.DCO.dco2LFO, "DCO-2 LFO", .dco, "DCO-2"),
        knob("dco2Env", JX08CC.DCO.dco2Env, "DCO-2 Env", .dco, "DCO-2", verify: true),
        // Common to both DCOs
        choice("crossMod", JX08CC.DCO.crossMod, "Cross Mod", .dco, "DCO",
               [(0, "Off"), (64, "Sync"), (127, "X-Mod")]),
        choice("dcoEnvMode", JX08CC.DCO.envMode, "DCO Env Mode", .dco, "DCO", envModes),
        // Mixer
        knob("mixDCO1", JX08CC.Mixer.dco1Level, "DCO-1 Level", .mixer, "Mixer", initial: 127),
        knob("mixDCO2", JX08CC.Mixer.dco2Level, "DCO-2 Level", .mixer, "Mixer"),
        knob("mixEnv", JX08CC.Mixer.env, "Mixer Env", .mixer, "Mixer"),
        choice("mixEnvMode", JX08CC.Mixer.envMode, "Mixer Env Mode", .mixer, "Mixer", [(0, "Env 1"), (127, "Env 2")]),
        // VCF
        knob("vcfHPF", JX08CC.VCF.hpf, "HPF", .vcf, "VCF", verify: true),
        knob("vcfCutoff", JX08CC.VCF.cutoff, "Cutoff", .vcf, "VCF", initial: 127),
        knob("vcfResonance", JX08CC.VCF.resonance, "Resonance", .vcf, "VCF"),
        knob("vcfLFO", JX08CC.VCF.lfo, "VCF LFO", .vcf, "VCF"),
        knob("vcfEnv", JX08CC.VCF.env, "VCF Env", .vcf, "VCF"),
        knob("vcfKey", JX08CC.VCF.keyFollow, "VCF Key", .vcf, "VCF"),
        choice("vcfEnvMode", JX08CC.VCF.envMode, "VCF Env Mode", .vcf, "VCF", envModes),
        // VCA
        knob("vcaLevel", JX08CC.VCA.level, "VCA Level", .vca, "VCA", initial: 127),
        choice("vcaEnvMode", JX08CC.VCA.envMode, "VCA Env Mode", .vca, "VCA",
               [(0, "Env 2"), (127, "Gate")]),
        // Envelope 1
        knob("env1Attack", JX08CC.Env1.attack, "Env 1 Attack", .env, "Envelope 1"),
        knob("env1Decay", JX08CC.Env1.decay, "Env 1 Decay", .env, "Envelope 1"),
        knob("env1Sustain", JX08CC.Env1.sustain, "Env 1 Sustain", .env, "Envelope 1", initial: 127),
        knob("env1Release", JX08CC.Env1.release, "Env 1 Release", .env, "Envelope 1"),
        knob("env1Key", JX08CC.Env1.keyFollow, "Env 1 Key Follow", .env, "Envelope 1"),
        // Envelope 2
        knob("env2Attack", JX08CC.Env2.attack, "Env 2 Attack", .env, "Envelope 2"),
        knob("env2Decay", JX08CC.Env2.decay, "Env 2 Decay", .env, "Envelope 2"),
        knob("env2Sustain", JX08CC.Env2.sustain, "Env 2 Sustain", .env, "Envelope 2", initial: 127),
        knob("env2Release", JX08CC.Env2.release, "Env 2 Release", .env, "Envelope 2"),
        knob("env2Key", JX08CC.Env2.keyFollow, "Env 2 Key Follow", .env, "Envelope 2"),
        // Voice
        choice("portamentoSwitch", JX08CC.Voice.portamentoSwitch, "Portamento", .voice, "Voice",
               [(0, "Off"), (127, "On")], verify: false, isSwitch: true),
        knob("portamentoTime", JX08CC.Voice.portamentoTime, "Portamento Time", .voice, "Voice"),
        choice("voiceMode", JX08CC.Voice.mode, "Voice Mode", .voice, "Voice",
               [(64, "Poly"), (0, "Solo"), (127, "Unison")], initial: 64),
        // Performance (recognized only)
        performance("modWheel", 1, "Modulation Wheel"),
        performance("portamentoTimeRx", 5, "Portamento Time (CC 5)"),
        performance("patternLevel", 7, "Pattern Part Level"),
        performance("expression", 11, "Expression"),
        performance("bendPitch", 41, "Bend Pitch"),
        performance("holdPedal", 64, "Hold Pedal"),
        performance("reverbSend", 91, "Reverb Send Level")
    ]

    static let byCC: [UInt8: ParameterDefinition] = Dictionary(uniqueKeysWithValues: all.map { ($0.cc, $0) })
}
