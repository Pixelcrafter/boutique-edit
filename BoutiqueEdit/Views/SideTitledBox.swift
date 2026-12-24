import SwiftUI

/// Box with a dark gray side marker on the left that holds the title rotated (reading bottom to top).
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
                Rectangle().fill(Color.secondary.opacity(0.6))
                Text(title)
                    .font(.callout)
                    .foregroundStyle(.white)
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
