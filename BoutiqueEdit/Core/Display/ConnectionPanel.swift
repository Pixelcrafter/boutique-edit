import SwiftUI
import CoreMIDI

/// MIDI connection (shown in the popover of the sound display): device status on top, then MIDI In/Out
/// left-aligned and rescan.
struct ConnectionPanel: View {
    @ObservedObject var midi: MIDIManager

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(midi.deviceFound ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(midi.deviceFound ? "Device found" : "Device not found")
                    .font(.callout)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("MIDI In")
                endpointMenu(selection: $midi.selectedSourceID, endpoints: midi.sources)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("MIDI Out")
                endpointMenu(selection: $midi.selectedDestinationID, endpoints: midi.destinations)
            }

            Button {
                midi.refreshEndpoints()
            } label: {
                Label("Rescan Devices", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .help("Rescan MIDI devices")
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
    }

    /// Standard pop-up picker, left-aligned under its label.
    private func endpointMenu(selection: Binding<MIDIEndpointRef?>, endpoints: [MIDIEndpointInfo]) -> some View {
        Picker("", selection: selection) {
            Text("–").tag(MIDIEndpointRef?.none)
            ForEach(endpoints) { endpoint in
                Text(endpoint.name).tag(Optional(endpoint.id))
            }
        }
        .labelsHidden()
        .fixedSize()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
