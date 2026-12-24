import Foundation
import CoreMIDI

struct MIDIEndpointInfo: Identifiable, Hashable {
    let id: MIDIEndpointRef
    let name: String
}

/// Wraps CoreMIDI: lists endpoints, sends CC, reports incoming CC.
/// The JD-08 only knows control change (no SysEx, no NRPN).
final class MIDIManager: ObservableObject {
    @Published private(set) var sources: [MIDIEndpointInfo] = []
    @Published private(set) var destinations: [MIDIEndpointInfo] = []
    @Published private(set) var status: String = "No MIDI device found"
    /// true if an output with "JD-08" in its name was found.
    @Published private(set) var deviceFound: Bool = false

    @Published var selectedSourceID: MIDIEndpointRef? {
        didSet { connectSource() }
    }
    @Published var selectedDestinationID: MIDIEndpointRef?

    /// (MIDI channel 1...16, CC number, value 0...127). Called on a CoreMIDI thread.
    var onControlChange: ((Int, UInt8, Int) -> Void)?

    /// (MIDI channel 1...16, pitch bend 14-bit 0...16383). Called on a CoreMIDI thread.
    var onPitchBend: ((Int, Int) -> Void)?

    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()
    private var outputPort = MIDIPortRef()
    private var connectedSource: MIDIEndpointRef?

    init() {
        MIDIClientCreateWithBlock("BoutiqueEdit" as CFString, &client) { [weak self] _ in
            DispatchQueue.main.async { self?.refreshEndpoints() }
        }
        MIDIInputPortCreateWithBlock(client, "BoutiqueEdit In" as CFString, &inputPort) { [weak self] packetList, _ in
            self?.handle(packetList)
        }
        MIDIOutputPortCreate(client, "BoutiqueEdit Out" as CFString, &outputPort)
        refreshEndpoints()
    }

    // MARK: - Endpoints

    func refreshEndpoints() {
        var newSources: [MIDIEndpointInfo] = []
        for i in 0..<MIDIGetNumberOfSources() {
            let ref = MIDIGetSource(i)
            newSources.append(MIDIEndpointInfo(id: ref, name: Self.displayName(of: ref)))
        }
        var newDestinations: [MIDIEndpointInfo] = []
        for i in 0..<MIDIGetNumberOfDestinations() {
            let ref = MIDIGetDestination(i)
            newDestinations.append(MIDIEndpointInfo(id: ref, name: Self.displayName(of: ref)))
        }
        sources = newSources
        destinations = newDestinations

        // Check the selection, otherwise select the JD-08 automatically.
        if let id = selectedSourceID, !newSources.contains(where: { $0.id == id }) {
            selectedSourceID = nil
        }
        if selectedSourceID == nil {
            selectedSourceID = newSources.first(where: { $0.name.contains("JD-08") })?.id
        }
        if let id = selectedDestinationID, !newDestinations.contains(where: { $0.id == id }) {
            selectedDestinationID = nil
        }
        if selectedDestinationID == nil {
            selectedDestinationID = newDestinations.first(where: { $0.name.contains("JD-08") })?.id
        }

        let hasJD08 = newDestinations.contains(where: { $0.name.contains("JD-08") })
        deviceFound = hasJD08
        status = hasJD08 ? "JD-08 connected" : "JD-08 not found – please select endpoints manually"
    }

    private func connectSource() {
        if let old = connectedSource, old != selectedSourceID {
            MIDIPortDisconnectSource(inputPort, old)
            connectedSource = nil
        }
        if let id = selectedSourceID, connectedSource != id {
            MIDIPortConnectSource(inputPort, id, nil)
            connectedSource = id
        }
    }

    private static func displayName(of object: MIDIObjectRef) -> String {
        var name: Unmanaged<CFString>?
        if MIDIObjectGetStringProperty(object, kMIDIPropertyDisplayName, &name) == noErr,
           let cfName = name?.takeRetainedValue() {
            return cfName as String
        }
        return "Unknown"
    }

    // MARK: - Sending

    /// channel: 1...16, cc: 0...127, value: 0...127
    func sendCC(channel: Int, cc: UInt8, value: Int) {
        guard let destination = selectedDestinationID else { return }
        let status = UInt8(0xB0 | ((channel - 1) & 0x0F))
        let data = UInt8(max(0, min(127, value)))
        send([status, cc & 0x7F, data], to: destination)
    }

    /// Pitch bend: channel 1...16, value 0...16383 (center 8192).
    func sendPitchBend(channel: Int, value: Int) {
        guard let destination = selectedDestinationID else { return }
        let status = UInt8(0xE0 | ((channel - 1) & 0x0F))
        let clamped = max(0, min(16383, value))
        send([status, UInt8(clamped & 0x7F), UInt8((clamped >> 7) & 0x7F)], to: destination)
    }

    private func send(_ bytes: [UInt8], to destination: MIDIEndpointRef) {
        var list = MIDIPacketList()
        withUnsafeMutablePointer(to: &list) { listPtr in
            let packet = MIDIPacketListInit(listPtr)
            _ = MIDIPacketListAdd(listPtr, MemoryLayout<MIDIPacketList>.size, packet, 0, bytes.count, bytes)
            MIDISend(outputPort, destination, listPtr)
        }
    }

    // MARK: - Receiving

    private func handle(_ listPtr: UnsafePointer<MIDIPacketList>) {
        for packetPtr in listPtr.unsafeSequence() {
            let length = Int(packetPtr.pointee.length)
            let bytes: [UInt8] = withUnsafeBytes(of: packetPtr.pointee.data) { Array($0.prefix(length)) }
            parse(bytes)
        }
    }

    /// Reads control change (0xBn cc vv) and pitch bend (0xEn lsb msb); everything else (clock, active sensing, ...) is skipped.
    private func parse(_ bytes: [UInt8]) {
        var i = 0
        while i < bytes.count {
            let status = bytes[i]
            if status & 0xF0 == 0xB0, i + 2 < bytes.count {
                let channel = Int(status & 0x0F) + 1
                onControlChange?(channel, bytes[i + 1] & 0x7F, Int(bytes[i + 2] & 0x7F))
                i += 3
            } else if status & 0xF0 == 0xE0, i + 2 < bytes.count {
                let channel = Int(status & 0x0F) + 1
                let value = Int(bytes[i + 1] & 0x7F) | (Int(bytes[i + 2] & 0x7F) << 7)
                onPitchBend?(channel, value)
                i += 3
            } else {
                i += 1
            }
        }
    }
}
