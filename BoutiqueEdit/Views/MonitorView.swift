import SwiftUI
import AppKit

/// Shows incoming control changes (content of the separate MIDI monitor window). Also helps to work out unclear parameter encodings on the device.
struct MonitorView: View {
    @EnvironmentObject var model: AppModel

    private func copyToPasteboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// The monitor stores the newest entry first; copying is chronological (oldest first).
    private func copyMonitor() {
        copyToPasteboard(model.monitor.reversed().map(\.text).joined(separator: "\n"))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("MIDI Monitor")
                    .font(.headline)
                    .help("Incoming control changes")
                Spacer()
                Button("Copy") { copyMonitor() }
                    .disabled(model.monitor.isEmpty)
                    .help("Copy all entries (oldest first) to the clipboard")
                Button("Clear") { model.monitor.removeAll() }
            }
            List(model.monitor) { entry in
                Text(entry.text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .contextMenu {
                        Button("Copy Line") { copyToPasteboard(entry.text) }
                        Button("Copy All") { copyMonitor() }
                    }
            }
        }
        .padding(8)
    }
}
