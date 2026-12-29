import SwiftUI

/// Sidebar of the main window: device list (connection settings are in the sound display).
/// Built from buttons (instead of List selection) so that clicks reliably register.
struct Sidebar: View {
    @EnvironmentObject var model: AppModel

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
                    ForEach(model.modules.map { ($0.id, $0.name) }, id: \.0) { device in
                        Button {
                            model.activeModuleID = device.0
                        } label: {
                            Text(device.1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                                .padding(.horizontal, 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(model.activeModuleID == device.0 ? Color.accentColor.opacity(0.25) : Color.clear)
                        )
                        .padding(.horizontal, 6)
                    }
                }
            }
        }
    }
}
