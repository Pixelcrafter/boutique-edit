import SwiftUI
import AppKit

struct ContentView: View {
    @EnvironmentObject var model: AppModel
    @State private var page: JD08Page = .tones
    @State private var selectedDevice = JD08Device.name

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

    /// Custom sidebar made of buttons (instead of List selection) so that clicks reliably register:
    /// device list on top, MIDI connection and monitor below.
    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Device")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.top, 44)
                        .padding(.bottom, 4)
                    // Only the JD-08 for now; further Boutique devices will be listed here.
                    ForEach([JD08Device.name], id: \.self) { device in
                        Button {
                            selectedDevice = device
                        } label: {
                            Text(device)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                                .padding(.horizontal, 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(selectedDevice == device ? Color.accentColor.opacity(0.25) : Color.clear)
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
