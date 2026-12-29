import SwiftUI

/// Sound display of the header area.
/// - Dark title bar: device name with connection dot (a click opens the MIDI connection settings) and the part
///   (a click opens the part settings).
/// - Below it: bank, slot and name of the sound (a click opens the library) and a row of symbol buttons
///   (previous / next sound, send to the device).
struct SoundDisplay: View {
    @EnvironmentObject var model: AppModel
    /// The module whose sound is shown (title, part selection, sound handling).
    let module: any SynthModule
    /// Holds the loaded sound and the send state (for example the active part).
    @ObservedObject var store: ParameterStore
    @State private var showLibrary = false
    @State private var showParts = false
    @State private var showConnection = false

    static let titleBarColor = Color(white: 0.2)
    static let screenColor = Color(red: 0.86, green: 0.90, blue: 0.95)
    static let inkColor = Color(white: 0.12)
    static let width: CGFloat = 250
    /// Same corner radius as the editor boxes (SideTitledBox).
    static let cornerRadius: CGFloat = 10
    private static let segments = 14

    /// "BANK 1  1–2" for the loaded sound.
    private var infoLine: String {
        guard let loaded = store.loaded else { return " " }
        let bankName = module.library.bank(id: loaded.bankID)?.name ?? "-"
        let slot = SoundBank.slotLabel(loaded.index).replacingOccurrences(of: "-", with: "–")
        return "\(bankName.uppercased())  \(slot)"
    }

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            screen
        }
        .frame(width: Self.width)
        .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius))
        .overlay(RoundedRectangle(cornerRadius: Self.cornerRadius).strokeBorder(Color.black.opacity(0.25), lineWidth: 1))
        .sheet(isPresented: $showLibrary) {
            SoundLibraryView(module: module, part: store)
                .environmentObject(model)
        }
    }

    // MARK: - Title bar

    private var titleBar: some View {
        HStack {
            Button {
                showConnection = true
            } label: {
                HStack(spacing: 6) {
                    Text(module.shortName)
                    Circle()
                        .fill(model.midi.deviceFound ? Color.green : Color.red)
                        .frame(width: 7, height: 7)
                }
                .padding(.horizontal, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(model.midi.deviceFound ? "Device connected" : "No Device found")
            .popover(isPresented: $showConnection, arrowEdge: .bottom) {
                ConnectionPanel(midi: model.midi)
                    .padding(.top, 12)
                    .frame(width: 240)
                    .foregroundStyle(Color.primary)
            }
            Spacer()
            if let partTitle = module.partTitle {
                Button {
                    showParts = true
                } label: {
                    Text(partTitle)
                        .padding(.horizontal, 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Part and MIDI channel settings")
                .popover(isPresented: $showParts, arrowEdge: .bottom) {
                    if let settings = module.makePartSettings() {
                        settings
                            .padding(8)
                            .foregroundStyle(Color.primary)
                    }
                }
            }
        }
        .font(.system(size: 11, weight: .semibold))
        .foregroundStyle(Self.screenColor)
        .padding(.horizontal, 10)
        .frame(height: 22)
        .background(Self.titleBarColor)
    }

    // MARK: - Screen

    private var screen: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 1) {
                infoRow
                Text(store.loaded?.name ?? "Untitled")
                    .font(.system(size: 17, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { showLibrary = true }
            .help("Open the sound library")

            Spacer(minLength: 0)
            buttonRow
        }
        .foregroundStyle(Self.inkColor)
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Self.screenColor)
        // Soft inner shadow at the edges of the display area.
        .overlay(
            Rectangle()
                .strokeBorder(Color.black.opacity(0.10), lineWidth: 4)
                .blur(radius: 4)
                .allowsHitTesting(false)
        )
        .clipped()
    }

    /// Bank and slot; while values are being sent a progress bar takes its place. "EDIT" on the right if the
    /// sound was changed after loading.
    private var infoRow: some View {
        HStack(spacing: 6) {
            if let activity = store.sending {
                sendingBar(activity)
            } else {
                Text(infoLine)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 0)
            if store.isModified {
                Text("EDIT")
                    .padding(.horizontal, 4)
                    .overlay(RoundedRectangle(cornerRadius: 3).strokeBorder(Self.inkColor.opacity(0.7), lineWidth: 1))
            }
        }
        .font(.system(size: 10, weight: .semibold))
        .frame(height: 14)
    }

    /// "SEND" with a segmented progress bar that fills while the values are transferred.
    private func sendingBar(_ activity: SendActivity) -> some View {
        HStack(spacing: 5) {
            Text("SEND")
            TimelineView(.animation) { context in
                let fraction = min(1, max(0, context.date.timeIntervalSince(activity.start) / activity.duration))
                let lit = Int((fraction * Double(Self.segments)).rounded(.up))
                HStack(spacing: 1.5) {
                    ForEach(0..<Self.segments, id: \.self) { index in
                        Rectangle()
                            .fill(Self.inkColor.opacity(index < lit ? 0.85 : 0.15))
                            .frame(width: 6, height: 7)
                    }
                }
            }
        }
    }

    private var buttonRow: some View {
        HStack(spacing: 4) {
            symbolButton("arrowtriangle.backward.fill", help: "Previous sound") {
                module.stepSound(-1)
            }
            symbolButton("arrowtriangle.forward.fill", help: "Next sound") {
                module.stepSound(1)
            }
            Spacer(minLength: 0)
            symbolButton("square.and.arrow.up.fill",
                         help: module.sendDescription) {
                module.sendAllValues()
            }
            .disabled(store.sending != nil)
        }
    }

    private func symbolButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .regular))
                .frame(width: 26, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
