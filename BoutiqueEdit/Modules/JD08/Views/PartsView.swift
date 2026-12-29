import SwiftUI

/// Part selection and MIDI channel per part: A and B each on their own row.
/// The selection dot on the left (the selected part is edited), the channel stepper on the right.
struct PartsView: View {
    @EnvironmentObject var model: JD08Module
    @ObservedObject var partA: PartState
    @ObservedObject var partB: PartState

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            row(.a, state: partA)
            row(.b, state: partB)
        }
        .padding(8)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ id: PartID, state: PartState) -> some View {
        HStack(spacing: 16) {
            Button {
                model.selectedPart = id
            } label: {
                HStack(spacing: 8) {
                    RadioDot(selected: model.selectedPart == id)
                    Text("Part \(id.rawValue)")
                        .lineLimit(1)
                        .fixedSize()
                }
                .frame(width: 80, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Edit part \(id.rawValue)")

            Stepper(value: Binding(get: { state.channel }, set: { state.channel = $0 }), in: 1...16) {
                Text("Channel \(state.channel)")
                    .lineLimit(1)
                    .fixedSize()
            }
            .fixedSize()
        }
    }
}
