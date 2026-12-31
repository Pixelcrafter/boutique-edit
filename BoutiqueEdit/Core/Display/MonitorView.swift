import SwiftUI
import AppKit

/// Text of a line in the MIDI monitor, the same layout for all modules.
enum MonitorLine {
    /// `part`: name of the part the message belongs to (nil: the device has no parts).
    static func controlChange(channel: Int, part: String? = nil, cc: UInt8, label: String?, value: Int) -> String {
        let paddedLabel = (label ?? "unknown").padding(toLength: 28, withPad: " ", startingAt: 0)
        let partText = part.map { "Part \($0)  " } ?? ""
        return "Ch \(channel)  \(partText)CC \(cc)  \(paddedLabel) = \(value)"
    }
}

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
