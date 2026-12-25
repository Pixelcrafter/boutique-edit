import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @State private var page: JD08Page = .tones

    var body: some View {
        // Fixed sidebar over the full window height (traffic-light buttons inside); on the right a header area with the
        // common settings, separated from the content by a line.
        HStack(spacing: 0) {
            Sidebar()
                .frame(width: 260)
                .frame(maxHeight: .infinity)
                .background(.regularMaterial)
                .layoutPriority(1)
            Divider()
            VStack(spacing: 0) {
                TonePanel(part: model.currentPart, page: $page)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(Color(nsColor: .windowBackgroundColor))
                Divider()
                SectionDetailView(page: page, part: model.currentPart)
                    .id(page)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .clipped()
        }
        // If the window is too small, the right side is clipped; the sidebar stays fixed on the left.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea(.container, edges: .top)
    }
}
