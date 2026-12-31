import SwiftUI

/// Icon of a waveform or envelope shape for radio groups. All icons are line graphics in the same format
/// (viewBox 45 x 30, line width 5, round caps and joins). The path data comes from the SVG files in `Docs/Icons`
/// and is drawn scaled proportionally to the icon size. The icon is chosen by the label of the option.
struct WaveformIcon: View {
    let kind: String
    let fallbackIndex: Int

    private enum Icon: CaseIterable {
        case sine, triangle, saw, pulse, square, sampleHold, random, noise, envelope, envelopeInverted, gate

        /// Path data (`d` attribute of the SVG).
        var data: String {
            switch self {
            case .sine:
                return "M2.52391 17C2.52391 17 1.52391 2.5 12.5239 2.5C23.5239 2.5 21.5239 27.5 32.5239 27.5C43.5239 27.5 42.5239 13 42.5239 13"
            case .triangle:
                return "M2.50024 17L13.5002 2.5L31.5002 27.5L42.5002 13"
            case .saw:
                return "M2.50024 27.5L42.0002 2.5V27.5"
            case .pulse:
                return "M42.5 2.5V27.5H12.5V2.5H2.5V27.5"
            case .square:
                return "M42.5 2.5V27.5H22.5V2.5H2.5V27.5"
            case .sampleHold:
                return "M42.5 23V16.5H34.5V27.5H26.5V2.5L18 2.5V20.5L10.5 20.5V10.5H2.5V16.5"
            case .random:
                return "M42.5005 18.0005L34.0987 2.50055L26.5006 27.5005L18.0006 8.50055L10.5006 19.0005L2.50049 2.50055"
            case .noise:
                return "M42.5005 15L38.0562 2.5L33.6117 19L29.1673 8.5L24.7228 27.5L20.2784 9L15.834 22L11.3895 5.5L6.94507 23L2.50049 15"
            case .envelope:
                return "M2.50073 27.5001L9.50073 2.50006L16.5007 14.5001H35.5007L42.5007 27.5001"
            case .envelopeInverted:
                return "M2.50073 2.50064L9.50073 27.5006L16.5007 15.5006H35.5007L42.5007 2.50064"
            case .gate:
                return "M2.5 27.5L9.5 27.5V2.5H35.5V27.5L42.5 27.5"
            }
        }

        /// Width of the viewBox (the height is 30 for all icons).
        var width: CGFloat { self == .sine ? 46 : 45 }
    }

    private static let height: CGFloat = 30
    private static let strokeWidth: CGFloat = 5
    private static let paths: [Icon: Path] = Dictionary(uniqueKeysWithValues: Icon.allCases.map { ($0, SVGPath.parse($0.data)) })

    private var icon: Icon {
        let name = kind.lowercased()
        if name.contains("sine") { return .sine }
        if name.contains("gate") { return .gate }
        if name.contains("inv") { return .envelopeInverted }
        if name.contains("env") { return .envelope }
        if name.contains("tri") || (name.isEmpty && fallbackIndex == 0) { return .triangle }
        if name.contains("saw") { return .saw }
        if name.contains("pulse") { return .pulse }
        if name.contains("square") { return .square }
        if name.contains("sample") || name.contains("hold") { return .sampleHold }
        if name.contains("noise") { return .noise }
        return .random
    }

    var body: some View {
        Canvas { context, size in
            let icon = self.icon
            let scale = min(size.width / icon.width, size.height / Self.height)
            let transform = CGAffineTransform(scaleX: scale, y: scale).concatenating(
                CGAffineTransform(translationX: (size.width - icon.width * scale) / 2,
                                  y: (size.height - Self.height * scale) / 2))
            let path = (Self.paths[icon] ?? Path()).applying(transform)
            context.stroke(path, with: .foreground,
                           style: StrokeStyle(lineWidth: Self.strokeWidth * scale, lineCap: .round, lineJoin: .round))
        }
    }
}
