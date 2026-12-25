import SwiftUI

/// Sidebar of the main window: device list on top, MIDI monitor below (connection settings are in the sound display).
/// Built from buttons (instead of List selection) so that clicks reliably register.
struct Sidebar: View {
    @State private var selectedDevice = JD08Device.name

    var body: some View {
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
            MonitorView()
                .frame(height: 220)
        }
    }
}
