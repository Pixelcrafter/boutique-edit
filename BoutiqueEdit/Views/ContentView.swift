import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @State private var selection: JD08Page = .tones

    var body: some View {
        // Fixed sidebar over the full window height (traffic-light buttons inside); on the right a header area with the
        // common settings, separated from the content by a line.
        HStack(spacing: 0) {
            sidebar
                .frame(width: 260)
                .frame(maxHeight: .infinity)
                .background(.regularMaterial)
                .layoutPriority(1)
            Divider()
            VStack(spacing: 0) {
                TonePanel(part: model.currentPart)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
                    .background(Color(nsColor: .windowBackgroundColor))
                Divider()
                SectionDetailView(page: selection, part: model.currentPart)
                    .id(selection)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .frame(minWidth: 0, maxWidth: .infinity)
            .clipped()
        }
        // If the window is too small, the right side is clipped; the sidebar stays fixed on the left.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea(.container, edges: .top)
    }

    /// Custom sidebar made of buttons (instead of List selection) so that clicks reliably register.
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    Text("JD-08")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.top, 44)
                        .padding(.bottom, 4)
                    ForEach(JD08Page.allCases) { section in
                        Button {
                            selection = section
                        } label: {
                            Label(section.title, systemImage: section.symbolName)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                                .padding(.horizontal, 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(selection == section ? Color.accentColor.opacity(0.25) : Color.clear)
                        )
                        .padding(.horizontal, 6)
                    }
                }
            }
            Divider()
            ConnectionPanel(midi: model.midi)
                .padding(.top, 10)
            Divider()
            MonitorView()
                .frame(height: 220)
        }
    }
}
