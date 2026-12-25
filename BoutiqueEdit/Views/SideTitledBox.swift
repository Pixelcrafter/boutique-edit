import SwiftUI
import AppKit

/// Colors of the editor boxes (outside the generic view, because generic types cannot hold static stored properties).
private enum BoxColors {
    /// Opaque equivalent of the box background (window background plus 8 % secondary), also used for the marker text.
    static let background = Color(nsColor: NSColor(name: nil) { appearance in
        var result = NSColor.windowBackgroundColor
        appearance.performAsCurrentDrawingAppearance {
            if let base = NSColor.windowBackgroundColor.usingColorSpace(.sRGB),
               let blended = base.blended(withFraction: 0.08, of: NSColor.secondaryLabelColor.usingColorSpace(.sRGB) ?? base) {
                result = blended
            }
        }
        return result
    })
}

/// Box with a dark side marker on the left (same tone as the title bar of the sound display) that holds the title
/// rotated (reading bottom to top).
/// Replaces GroupBox with the title above.
struct SideTitledBox<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    private let markerWidth: CGFloat = 28
    private let cornerRadius: CGFloat = 10

    var body: some View {
        HStack(spacing: 0) {
            ZStack {
                Rectangle().fill(SoundDisplay.titleBarColor)
                Text(title)
                    .font(.callout)
                    .foregroundStyle(BoxColors.background)
                    .lineLimit(1)
                    .fixedSize()
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: markerWidth)
            .frame(maxHeight: .infinity)
            .clipped()

            content
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        // Only as tall as the content, do not stretch to the available space.
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.secondary.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }
}
