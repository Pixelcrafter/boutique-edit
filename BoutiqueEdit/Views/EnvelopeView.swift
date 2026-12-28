import SwiftUI

/// Description of an envelope for `EnvelopeView`: curve nodes, hold phase and the knobs below.
struct EnvelopeSpec {
    /// A node of the curve. `time`: time CC of the segment leading to this node (nil for the start node).
    /// `level`: level CC of the node (nil: fixed base level; the node then has no level handle).
    struct Node {
        let time: UInt8?
        let level: UInt8?
    }

    struct Knob: Identifiable {
        let cc: UInt8
        let title: String
        var id: UInt8 { cc }
    }

    /// Nodes from left to right; the first one is the start point of the curve.
    let nodes: [Node]
    /// The hold phase follows this node (fixed length, "note off" at the end of the hold phase).
    let holdAfter: Int
    /// Level CC whose scale defines the base line (value 0) and all nodes without a level CC.
    let baseLevelCC: UInt8
    /// Knobs below the graph, in the order of the curve.
    let knobs: [Knob]

    /// Number of time values; they share the width of the graph (0...100 each).
    var timeCount: Int { nodes.filter { $0.time != nil }.count }

    func title(for cc: UInt8) -> String {
        knobs.first { $0.cc == cc }?.title ?? ""
    }
}

extension EnvelopeSpec {
    /// Wavegenerator (pitch): note on at L0, T1 to L1, T2 back to the base pitch, hold phase, note off, T3 to L2.
    static let wavegenerator = EnvelopeSpec(
        nodes: [
            Node(time: nil, level: JD08CC.Wavegenerator.envL0),
            Node(time: JD08CC.Wavegenerator.envT1, level: JD08CC.Wavegenerator.envL1),
            Node(time: JD08CC.Wavegenerator.envT2, level: nil),
            Node(time: JD08CC.Wavegenerator.envT3, level: JD08CC.Wavegenerator.envL2)
        ],
        holdAfter: 2,
        baseLevelCC: JD08CC.Wavegenerator.envL0,
        knobs: [
            Knob(cc: JD08CC.Wavegenerator.envL0, title: "L0"), Knob(cc: JD08CC.Wavegenerator.envT1, title: "T1"),
            Knob(cc: JD08CC.Wavegenerator.envL1, title: "L1"), Knob(cc: JD08CC.Wavegenerator.envT2, title: "T2"),
            Knob(cc: JD08CC.Wavegenerator.envT3, title: "T3"), Knob(cc: JD08CC.Wavegenerator.envL2, title: "L2")
        ]
    )

    /// Filter (TVF): start at level 0, T1 to L1, T2 to L2, T3 to the sustain level, hold phase, note off, T4 to L4.
    static let filter = EnvelopeSpec(
        nodes: [
            Node(time: nil, level: nil),
            Node(time: JD08CC.Filter.envT1, level: JD08CC.Filter.envL1),
            Node(time: JD08CC.Filter.envT2, level: JD08CC.Filter.envL2),
            Node(time: JD08CC.Filter.envT3, level: JD08CC.Filter.envSustain),
            Node(time: JD08CC.Filter.envT4, level: JD08CC.Filter.envL4)
        ],
        holdAfter: 3,
        baseLevelCC: JD08CC.Filter.envL1,
        knobs: [
            Knob(cc: JD08CC.Filter.envT1, title: "T1"), Knob(cc: JD08CC.Filter.envL1, title: "L1"),
            Knob(cc: JD08CC.Filter.envT2, title: "T2"), Knob(cc: JD08CC.Filter.envL2, title: "L2"),
            Knob(cc: JD08CC.Filter.envT3, title: "T3"), Knob(cc: JD08CC.Filter.envSustain, title: "S"),
            Knob(cc: JD08CC.Filter.envT4, title: "T4"), Knob(cc: JD08CC.Filter.envL4, title: "L4")
        ]
    )

    /// Amplifier (TVA): like the filter, but T4 ends at level 0 (there is no separate end level).
    static let amp = EnvelopeSpec(
        nodes: [
            Node(time: nil, level: nil),
            Node(time: JD08CC.Amp.envT1, level: JD08CC.Amp.envL1),
            Node(time: JD08CC.Amp.envT2, level: JD08CC.Amp.envL2),
            Node(time: JD08CC.Amp.envT3, level: JD08CC.Amp.envSustain),
            Node(time: JD08CC.Amp.envT4, level: nil)
        ],
        holdAfter: 3,
        baseLevelCC: JD08CC.Amp.envL1,
        knobs: [
            Knob(cc: JD08CC.Amp.envT1, title: "T1"), Knob(cc: JD08CC.Amp.envL1, title: "L1"),
            Knob(cc: JD08CC.Amp.envT2, title: "T2"), Knob(cc: JD08CC.Amp.envL2, title: "L2"),
            Knob(cc: JD08CC.Amp.envT3, title: "T3"), Knob(cc: JD08CC.Amp.envSustain, title: "S"),
            Knob(cc: JD08CC.Amp.envT4, title: "T4")
        ]
    )
}

/// Interactive envelope with handles in the graph and knobs below it. Shape and parameters come from
/// an `EnvelopeSpec`, so wavegenerator, filter and amplifier share this one view.
///
/// Handles: dragging horizontally changes the time of the segment, dragging vertically the level of the node.
/// Nodes without a time or without a level CC only have the other degree of freedom.
struct EnvelopeView: View {
    let spec: EnvelopeSpec
    /// Time Key Follow: a knob at the end of the knob row.
    let timeKeyFollowCC: UInt8
    @ObservedObject var part: PartState
    @EnvironmentObject var model: AppModel

    private let marginLeft: CGFloat = 16
    private let marginRight: CGFloat = 30
    private let holdLength: CGFloat = 36
    /// The guide lines extend this far beyond the maximum value range of the handles.
    private let guideOverhang: CGFloat = 10
    private var verticalPadding: CGFloat { EditorLayout.graphVerticalPadding }
    private let handleSize: CGFloat = 12

    /// Values at the start of a drag (the translation is applied relative to them).
    @State private var dragStart: [UInt8: Int] = [:]

    /// Computed positions of the nodes and the end of the hold phase.
    private struct EnvelopeGeometry {
        var nodes: [CGPoint]
        var holdEnd: CGPoint
    }

    // MARK: - Geometry

    /// Pixels per time unit: all times (0...100 each) always fit into the width together.
    private func pixelsPerUnit(_ width: CGFloat) -> CGFloat {
        let totalUnits = CGFloat(max(spec.timeCount, 1)) * 100
        return max((width - marginLeft - marginRight - holdLength) / totalUnits, 0.2)
    }

    private static func range(for cc: UInt8) -> ClosedRange<Double> {
        guard let parameter = JD08ParameterMap.byCC[cc] else { return 0...127 }
        if let lo = parameter.scaleMin, let hi = parameter.scaleMax { return Double(lo)...Double(hi) }
        return Double(parameter.minValue)...Double(parameter.maxValue)
    }

    private func yPosition(_ value: Int, cc: UInt8) -> CGFloat {
        let usable = EditorLayout.graphHeight - 2 * verticalPadding
        let range = Self.range(for: cc)
        let fraction = (Double(value) - range.lowerBound) / (range.upperBound - range.lowerBound)
        return verticalPadding + usable * (1 - CGFloat(fraction))
    }

    /// Display value (e.g. 0..100 or -50..+50) for a CC.
    private func display(_ cc: UInt8) -> Int {
        guard let parameter = JD08ParameterMap.byCC[cc] else { return part.value(for: cc) }
        return parameter.displayValue(forCC: part.value(for: cc))
    }

    private func layout(width: CGFloat) -> EnvelopeGeometry {
        let k = pixelsPerUnit(width)
        var points: [CGPoint] = []
        var holdEnd = CGPoint.zero
        var x = marginLeft
        for (index, node) in spec.nodes.enumerated() {
            if let time = node.time { x += CGFloat(display(time)) * k }
            let y = node.level.map { yPosition(display($0), cc: $0) } ?? yPosition(0, cc: spec.baseLevelCC)
            points.append(CGPoint(x: x, y: y))
            if index == spec.holdAfter {
                holdEnd = CGPoint(x: x + holdLength, y: y)
                x = holdEnd.x
            }
        }
        return EnvelopeGeometry(nodes: points, holdEnd: holdEnd)
    }

    // MARK: - View

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            GeometryReader { geo in
                let width = geo.size.width
                let current = layout(width: width)
                let k = pixelsPerUnit(width)
                ZStack(alignment: .topLeading) {
                    Canvas { context, _ in
                        drawEnvelope(context, width: width, layout: current)
                    }
                    ForEach(spec.nodes.indices, id: \.self) { index in
                        let node = spec.nodes[index]
                        if node.time != nil || node.level != nil {
                            handle(at: current.nodes[index], help: helpText(for: node)) { drag in
                                if let time = node.time { dragTime(cc: time, k: k, drag) }
                                if let level = node.level { dragLevel(cc: level, drag) }
                            }
                        }
                    }
                }
                .coordinateSpace(name: "envelopeGraph")
            }
            .frame(width: EditorLayout.graphWidth, height: EditorLayout.graphHeight)

            // Knobs (same order as in the curve), on a fixed grid below the graph
            HStack(alignment: .top, spacing: 0) {
                ForEach(spec.knobs) { knob in
                    RotaryKnob(cc: knob.cc, title: knob.title, part: part, size: EditorLayout.smallKnob)
                        .frame(width: EditorLayout.knobCell)
                }
                RotaryKnob(cc: timeKeyFollowCC, title: "TKF", part: part, size: EditorLayout.smallKnob)
                    .frame(width: EditorLayout.knobCell)
                    .padding(.leading, EditorLayout.tkfGap)
            }
            .frame(width: EditorLayout.graphWidth, alignment: .leading)
        }
    }

    private func helpText(for node: EnvelopeSpec.Node) -> String {
        switch (node.time, node.level) {
        case let (time?, level?):
            return "\(spec.title(for: time)) (horizontal) and \(spec.title(for: level)) (vertical)"
        case let (time?, nil):
            return "\(spec.title(for: time)) (drag horizontally)"
        case let (nil, level?):
            return "\(spec.title(for: level)) (drag vertically)"
        default:
            return ""
        }
    }

    // MARK: - Handles

    private func handle(at point: CGPoint, help: String,
                        onDrag: @escaping (DragGesture.Value) -> Void) -> some View {
        Circle()
            .fill(Color.accentColor)
            .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1.5))
            .frame(width: handleSize, height: handleSize)
            .padding(8)
            .contentShape(Circle())
            .position(point)
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("envelopeGraph"))
                    .onChanged(onDrag)
                    .onEnded { _ in dragStart.removeAll() }
            )
            .help(help)
    }

    private func startValue(_ cc: UInt8) -> Int {
        if let value = dragStart[cc] { return value }
        let value = display(cc)
        dragStart[cc] = value
        return value
    }

    private func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Int {
        Int(min(max(value.rounded(), range.lowerBound), range.upperBound))
    }

    /// Dragging vertically changes a level (up = larger value).
    private func dragLevel(cc: UInt8, _ drag: DragGesture.Value) {
        let start = startValue(cc)
        let range = Self.range(for: cc)
        let usable = Double(EditorLayout.graphHeight - 2 * verticalPadding)
        let delta = -Double(drag.translation.height) / usable * (range.upperBound - range.lowerBound)
        update(cc, clamp(Double(start) + delta, range))
    }

    /// Dragging horizontally changes a time (right = longer time).
    private func dragTime(cc: UInt8, k: CGFloat, _ drag: DragGesture.Value) {
        let start = startValue(cc)
        let delta = Double(drag.translation.width / k)
        update(cc, clamp(Double(start) + delta, Self.range(for: cc)))
    }

    /// Takes a display value, converts it to the CC value and sends only on change.
    private func update(_ cc: UInt8, _ shown: Int) {
        let value = JD08ParameterMap.byCC[cc]?.ccValue(forDisplay: shown) ?? shown
        guard value != part.value(for: cc) else { return }
        model.setValue(value, for: cc, part: part)
    }

    // MARK: - Drawing

    private func drawEnvelope(_ ctx: GraphicsContext, width w: CGFloat, layout: EnvelopeGeometry) {
        let yBase = yPosition(0, cc: spec.baseLevelCC)
        let dotted = StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [0.01, 3])
        let line = StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round)

        // Base line (level 0 or base pitch)
        var baseLine = Path()
        baseLine.move(to: CGPoint(x: marginLeft - guideOverhang, y: yBase))
        baseLine.addLine(to: CGPoint(x: w - marginRight + guideOverhang, y: yBase))
        ctx.stroke(baseLine, with: .color(.secondary.opacity(0.5)), style: dotted)

        // Note off: end of the hold phase
        var offLine = Path()
        offLine.move(to: CGPoint(x: layout.holdEnd.x, y: verticalPadding - guideOverhang))
        offLine.addLine(to: CGPoint(x: layout.holdEnd.x, y: EditorLayout.graphHeight - verticalPadding + guideOverhang))
        ctx.stroke(offLine, with: .color(.secondary.opacity(0.4)), style: dotted)

        let holdStart = layout.nodes[spec.holdAfter]

        // Curve up to the hold phase
        var first = Path()
        first.move(to: layout.nodes[0])
        for point in layout.nodes.prefix(spec.holdAfter + 1).dropFirst() { first.addLine(to: point) }
        ctx.stroke(first, with: .color(.accentColor), style: line)

        // Hold phase with constant length
        var hold = Path()
        hold.move(to: holdStart)
        hold.addLine(to: layout.holdEnd)
        ctx.stroke(hold, with: .color(.accentColor.opacity(0.6)),
                   style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: [6, 4]))

        // Release after "note off"
        var release = Path()
        release.move(to: layout.holdEnd)
        for point in layout.nodes.dropFirst(spec.holdAfter + 1) { release.addLine(to: point) }
        ctx.stroke(release, with: .color(.accentColor), style: line)
    }
}
