import SwiftUI

/// Sizes and spacings of the editor area. The layout is compact to need little height on laptop screens.
/// The values are collected here so that the whole look can be tuned in one place.
enum EditorLayout {
    // Knobs
    /// Diameter of the small knobs.
    static let smallKnob: CGFloat = 44
    /// Diameter of the large knobs (default size of `RotaryKnob`).
    static let largeKnob: CGFloat = 60
    /// Diameter of the knobs in the header of the editor (tone panel).
    static let headerKnob: CGFloat = 56
    static let knobLabelFont: Font = .callout
    static let knobValueFont: Font = .callout.monospacedDigit()
    /// Width of one knob cell below the envelope graph.
    static let knobCell: CGFloat = 50
    /// Horizontal gap between knobs in a row.
    static let knobGap: CGFloat = 10

    // Envelope: the graph is as wide as the knob row (eight knobs, gap, TKF knob)
    static let tkfGap: CGFloat = 16
    static let graphWidth: CGFloat = 9 * knobCell + tkfGap
    static let graphHeight: CGFloat = 90
    /// Space above and below the value range inside the graph.
    static let graphVerticalPadding: CGFloat = 14
    /// Height of the title row above the envelope graph.
    static let envelopeHeaderHeight: CGFloat = 20

    // Columns of a tone section
    static let firstColumnWidth: CGFloat = 280
    /// Width of a knob row in the first column (small knobs plus Key Follow dropdown).
    static let knobRowWidth: CGFloat = 266
    /// Column on the right (LFO assignment).
    static let lfoColumnWidth: CGFloat = 112
    static let columnSpacing: CGFloat = 8
    /// Padding inside a box.
    static let boxPadding: CGFloat = 6
    /// Vertical spacing between the parts of a column.
    static let innerSpacing: CGFloat = 4
    /// Vertical spacing between blocks inside a box (e.g. knob row and switch).
    static let blockGap: CGFloat = 8

    // Page
    static let sectionSpacing: CGFloat = 8
    static let pagePadding: CGFloat = 10

    /// Height of the area above the knob row: title row + spacing + graph + spacing (2), so that the knob row of the
    /// first column is level with the envelope knobs.
    static let upperBlockHeight: CGFloat = envelopeHeaderHeight + innerSpacing + graphHeight + 2
}
