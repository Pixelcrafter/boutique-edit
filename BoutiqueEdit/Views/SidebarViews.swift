import SwiftUI
import AppKit
import CoreMIDI

/// MIDI connection in the sidebar, stacked: MIDI In/Out, rescan devices, device status.
struct ConnectionPanel: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var midi: MIDIManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Connections")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                Text("MIDI In")
                Picker("MIDI In", selection: $midi.selectedSourceID) {
                    Text("–").tag(MIDIEndpointRef?.none)
                    ForEach(midi.sources) { endpoint in
                        Text(endpoint.name).tag(Optional(endpoint.id))
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("MIDI Out")
                Picker("MIDI Out", selection: $midi.selectedDestinationID) {
                    Text("–").tag(MIDIEndpointRef?.none)
                    ForEach(midi.destinations) { endpoint in
                        Text(endpoint.name).tag(Optional(endpoint.id))
                    }
                }
                .labelsHidden()
                .frame(maxWidth: .infinity)
            }

            Button {
                midi.refreshEndpoints()
            } label: {
                Label("Rescan Devices", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .help("Rescan MIDI devices")

            HStack(spacing: 6) {
                Circle()
                    .fill(midi.deviceFound ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(midi.deviceFound ? "Device found" : "Device not found")
                    .font(.callout)
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }
}

/// Shows incoming control changes. Also helps to work out unclear parameter encodings on the device.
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
