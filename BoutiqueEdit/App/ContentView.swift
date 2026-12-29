import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        // Fixed sidebar over the full window height (traffic-light buttons inside); on the right a header area with the
        // common settings, separated from the content by a line.
        HStack(spacing: 0) {
            Sidebar()
                .frame(width: 175)
                .frame(maxHeight: .infinity)
                .background(.regularMaterial)
                .layoutPriority(1)
            Divider()
            // Editor of the active device module (header area and pages)
            model.activeModule.makeEditor()
                .id(model.activeModuleID)
                .frame(minWidth: 0, maxWidth: .infinity)
                .clipped()
        }
        // If the window is too small, the right side is clipped; the sidebar stays fixed on the left.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea(.container, edges: .top)
    }
}
