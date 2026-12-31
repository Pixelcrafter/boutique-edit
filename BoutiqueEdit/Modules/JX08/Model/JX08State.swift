import Foundation
import Combine

/// Parameter values of a JX-08 sound as stored in the library (via `JSONValue`). CC numbers are stored as strings
/// because JSON object keys are strings.
struct JX08SoundData: Codable, Equatable {
    var values: [String: Int]
}

/// Control state of the JX-08: one value per CC plus the MIDI channel. The JX-08 has a single part.
final class JX08State: ParameterStore {
    @Published var values: [UInt8: Int] = [:]
    @Published var channel: Int

    /// Sends a changed value to the device (set by `JX08Module`).
    var sendHandler: ((UInt8, Int) -> Void)?

    init(channel: Int) {
        self.channel = channel
        super.init()
    }

    override func definition(for cc: UInt8) -> ParameterDefinition? {
        JX08ParameterMap.byCC[cc]
    }

    override func value(for cc: UInt8) -> Int {
        values[cc] ?? JX08ParameterMap.byCC[cc]?.initialValue ?? 0
    }

    override func commit(_ value: Int, for cc: UInt8) {
        values[cc] = value
        sendHandler?(cc, value)
    }

    /// Parameters that belong to a sound (everything except performance controls and unconfirmed parameters).
    static let soundCCs: [UInt8] = JX08ParameterMap.all
        .filter { $0.jx08Section != .performance && $0.canReceive && !$0.isDisabled }
        .sortedForSending()
        .map { $0.cc }

    /// All values of the sound (defaults filled in), as stored in the library.
    func soundData() -> JX08SoundData {
        var data: [String: Int] = [:]
        for cc in Self.soundCCs { data[String(cc)] = value(for: cc) }
        return JX08SoundData(values: data)
    }

    /// Takes over the values of a sound.
    func apply(_ data: JX08SoundData) {
        for (key, value) in data.values {
            if let cc = UInt8(key), JX08ParameterMap.byCC[cc] != nil { values[cc] = max(0, min(127, value)) }
        }
    }

    override func soundJSON() -> JSONValue? {
        JSONValue(encoding: soundData())
    }

    override func applySoundJSON(_ json: JSONValue) -> Bool {
        guard let data = json.decoded(JX08SoundData.self) else { return false }
        apply(data)
        return true
    }
}
