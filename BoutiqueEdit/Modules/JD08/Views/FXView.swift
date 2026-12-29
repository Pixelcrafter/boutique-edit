import SwiftUI

/// FX B: chorus, delay and reverb as groups side by side (separated by vertical lines), with the knobs
/// of each group stacked, and a small on/off switch above each. On the far right the overall FX B level.
///
/// The chart has no on/off parameter for effects, only levels. The switch therefore sets the levels of the
/// group to 0 and restores the last used values when turned on. It shows "on"
/// as soon as at least one level of the group is above 0.
struct FXView: View {
    @ObservedObject var part: PartState
    @EnvironmentObject var model: JD08Module

    /// Last used levels while a group is switched off.
    @State private var saved: [UInt8: Int] = [:]
    /// Initial value when switching on if no earlier value is known.
    private let fallbackLevel = 100

    private struct Knob: Identifiable {
        let cc: UInt8
        let title: String
        var id: UInt8 { cc }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            group("Chorus", knobs: [Knob(cc: JD08CC.FX.chorusLevel, title: "Level")], levelCCs: [JD08CC.FX.chorusLevel])
            Divider()
            group("Delay", knobs: [Knob(cc: JD08CC.FX.delayLeft, title: "L"), Knob(cc: JD08CC.FX.delayCenter, title: "C"),
                         Knob(cc: JD08CC.FX.delayRight, title: "R")],
                  levelCCs: [JD08CC.FX.delayLeft, JD08CC.FX.delayCenter, JD08CC.FX.delayRight])
            Divider()
            group("Reverb", knobs: [Knob(cc: JD08CC.FX.reverbLevel, title: "Level"), Knob(cc: JD08CC.FX.reverbTime, title: "Time")],
                  levelCCs: [JD08CC.FX.reverbLevel])
            Divider()
            group("FX B", knobs: [Knob(cc: JD08CC.FX.fxBLevel, title: "Level")], levelCCs: nil)
        }
        .padding(8)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One group: switch with title, the knobs stacked below. `levelCCs == nil`: no switch.
    private func group(_ title: String, knobs: [Knob], levelCCs: [UInt8]?) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                if let levelCCs {
                    Toggle("", isOn: Binding(
                        get: { levelCCs.contains { part.value(for: $0) > 0 } },
                        set: { setGroup(levelCCs, on: $0) }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .labelsHidden()
                    .help("\(title) on/off (sets the levels to 0 or restores them)")
                }
                Text(title)
            }
            ForEach(knobs) { knob in
                RotaryKnob(cc: knob.cc, title: knob.title, part: part, size: EditorLayout.smallKnob)
            }
            Spacer(minLength: 0)
        }
        .frame(minWidth: 90)
    }

    private func setGroup(_ levelCCs: [UInt8], on: Bool) {
        for cc in levelCCs {
            let current = part.value(for: cc)
            let value: Int
            if on {
                value = saved[cc] ?? fallbackLevel
            } else {
                if current > 0 { saved[cc] = current }
                value = 0
            }
            if value == current { continue }
            model.setValue(value, for: cc, part: part)
        }
    }
}
