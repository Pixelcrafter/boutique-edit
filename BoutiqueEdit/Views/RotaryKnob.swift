import SwiftUI
import AppKit

/// Rotary knob with its center position pointing up (0 degrees = up).
/// Title centered above, value as a plain text display below.
struct RotaryKnob: View {
    let cc: UInt8
    let title: String
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    /// Diameter.
    var size: CGFloat = EditorLayout.largeKnob
    /// Deflection to the left/right, measured from the top center.
    private let sweep = 135.0
    /// Vertical travel in pixels for the whole value range.
    private static let dragRange = 150.0
    /// For option lists (e.g. 108 waveforms) and note values (128 steps) the travel is longer so that single entries stay hittable.
    private static let optionDragRange = 320.0
    @State private var dragStart: Int?

    /// Value range and current position: either a scaled number or an index into the option list.
    private struct Spec {
        let lo: Int
        let hi: Int
        let shown: Int
        let centered: Bool
        let dragRange: Double
        let isOptionList: Bool
        var isNote = false
    }

    private func spec(for parameter: JD08Parameter) -> Spec? {
        if let lo = parameter.scaleMin, parameter.scaleMax != nil {
            // displayMax includes a special value above the scale (e.g. "Release" for LFO Delay)
            return Spec(lo: lo, hi: parameter.displayMax, shown: parameter.displayValue(forCC: part.value(for: cc)),
                        centered: lo < 0, dragRange: Self.dragRange, isOptionList: false)
        }
        if !parameter.options.isEmpty {
            let current = part.value(for: cc)
            let index = parameter.options.indices.min(by: {
                abs(parameter.options[$0].value - current) < abs(parameter.options[$1].value - current)
            }) ?? 0
            return Spec(lo: 0, hi: parameter.options.count - 1, shown: index,
                        centered: false, dragRange: Self.optionDragRange, isOptionList: true)
        }
        if parameter.isNote {
            // Note value 0...127 (e.g. Bias Point), displayed as a note name
            return Spec(lo: parameter.minValue, hi: parameter.maxValue, shown: part.value(for: cc),
                        centered: false, dragRange: Self.optionDragRange, isOptionList: false, isNote: true)
        }
        if parameter.options.isEmpty {
            // Without a scale: raw CC value (e.g. the effect levels)
            return Spec(lo: parameter.minValue, hi: parameter.maxValue, shown: part.value(for: cc),
                        centered: false, dragRange: Self.dragRange, isOptionList: false)
        }
        return nil
    }

    private func point(center: CGPoint, degrees: Double, radius: CGFloat) -> CGPoint {
        let rad = degrees * .pi / 180
        return CGPoint(x: center.x + radius * CGFloat(sin(rad)), y: center.y - radius * CGFloat(cos(rad)))
    }

    private func arc(center: CGPoint, from: Double, to: Double, radius: CGFloat) -> Path {
        var path = Path()
        let steps = max(Int(abs(to - from) / 3), 1)
        for i in 0...steps {
            let deg = from + (to - from) * Double(i) / Double(steps)
            let p = point(center: center, degrees: deg, radius: radius)
            if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
        }
        return path
    }

    var body: some View {
        if let parameter = JD08ParameterMap.byCC[cc], let spec = spec(for: parameter) {
            let lo = spec.lo, hi = spec.hi, shown = spec.shown, centered = spec.centered
            let fraction = Double(shown - lo) / Double(max(hi - lo, 1))
            let angle = -sweep + fraction * 2 * sweep
            let diameter = size
            // Pixel constants of the drawing scale down for knobs smaller than 56 pt.
            let s = min(1, diameter / 56)
            VStack(spacing: 0) {
                Text(title)
                    .font(EditorLayout.knobLabelFont)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.bottom, 2)
                Canvas { ctx, canvasSize in
                    let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height / 2)
                    let radius = canvasSize.width / 2 - 8 * s
                    // Scale track and value arc (from the center)
                    ctx.stroke(arc(center: center, from: -sweep, to: sweep, radius: radius),
                               with: .color(.secondary.opacity(0.3)),
                               style: StrokeStyle(lineWidth: 3 * s, lineCap: .round))
                    ctx.stroke(arc(center: center, from: centered ? 0 : -sweep, to: angle, radius: radius),
                               with: .color(.accentColor),
                               style: StrokeStyle(lineWidth: 3 * s, lineCap: .round))
                    // Helper marks: center position at the top (bipolar), or start and end at the bottom left/right
                    var mark = Path()
                    for degrees in (centered ? [0.0] : [-sweep, sweep]) {
                        mark.move(to: point(center: center, degrees: degrees, radius: radius + 3 * s))
                        mark.addLine(to: point(center: center, degrees: degrees, radius: radius + 7 * s))
                    }
                    ctx.stroke(mark, with: .color(.secondary), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                    // Knob body and pointer
                    let bodyRadius = radius - 7 * s
                    let knob = Path(ellipseIn: CGRect(x: center.x - bodyRadius, y: center.y - bodyRadius,
                                                      width: bodyRadius * 2, height: bodyRadius * 2))
                    ctx.fill(knob, with: .color(Color(nsColor: .controlBackgroundColor)))
                    ctx.stroke(knob, with: .color(.secondary.opacity(0.5)), lineWidth: 1)
                    var pointer = Path()
                    pointer.move(to: point(center: center, degrees: angle, radius: bodyRadius * 0.3))
                    pointer.addLine(to: point(center: center, degrees: angle, radius: radius - 9 * s))
                    ctx.stroke(pointer, with: .color(.primary), style: StrokeStyle(lineWidth: 2.5 * s, lineCap: .round))
                }
                .frame(width: diameter, height: diameter)
                .contentShape(Circle())
                .onTapGesture(count: 2) { apply(display: centered ? 0 : lo, parameter: parameter) }
                .gesture(
                    // Vertical drag: up = larger, down = smaller (relative to the start value).
                    DragGesture(minimumDistance: 0)
                        .onChanged { g in
                            let start = dragStart ?? shown
                            if dragStart == nil { dragStart = shown }
                            let delta = Int((-Double(g.translation.height) * Double(hi - lo) / spec.dragRange).rounded())
                            apply(display: min(max(start + delta, lo), hi), parameter: parameter)
                        }
                        .onEnded { _ in dragStart = nil }
                )
                if !spec.isOptionList {
                    Text(valueText(parameter, spec: spec))
                        .font(EditorLayout.knobValueFont)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.top, -5)
                }
            }
            .help(centered ? "CC \(cc), double-click: center"
                                : (spec.isOptionList ? "CC \(cc), double-click: first entry" : "CC \(cc), double-click: minimum"))
            .disabled(!parameter.canReceive)
        }
    }

    private func valueText(_ parameter: JD08Parameter, spec: Spec) -> String {
        if spec.isNote { return JD08Parameter.noteName(for: spec.shown) }
        if let label = parameter.topLabel, spec.shown > (parameter.scaleMax ?? spec.hi) { return label }
        return spec.centered && spec.shown > 0 ? "+\(spec.shown)" : "\(spec.shown)"
    }

    private func apply(display: Int, parameter: JD08Parameter) {
        let value: Int
        if parameter.isScaled {
            value = parameter.ccValue(forDisplay: display)
        } else if parameter.options.isEmpty {
            value = display   // Note value: display = CC value
        } else {
            value = parameter.options[min(max(display, 0), parameter.options.count - 1)].value
        }
        if value == part.value(for: cc) { return }
        model.setValue(value, for: cc, part: part)
    }
}
