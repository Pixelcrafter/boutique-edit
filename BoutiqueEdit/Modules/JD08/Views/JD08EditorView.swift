import SwiftUI
import AppKit

/// Editor of the JD-08: header area (sound display and part settings) above the page of the main area.
struct JD08EditorView: View {
    @ObservedObject var module: JD08Module
    @State private var page: JD08Page = .tones

    var body: some View {
        VStack(spacing: 0) {
            TonePanel(part: module.currentPart, page: $page)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 12)
                .padding(.bottom, 10)
                .background(Color(nsColor: .windowBackgroundColor))
            Divider()
            SectionDetailView(page: page, part: module.currentPart)
                .id(page)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .environmentObject(module)
    }
}
