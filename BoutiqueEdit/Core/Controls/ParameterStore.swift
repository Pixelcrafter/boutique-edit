import Foundation

/// A running transfer of values to the device (for the progress display).
struct SendActivity: Equatable {
    let id = UUID()
    let start: Date
    let duration: Double
}

/// What the shared controls need from a device module: parameter definitions, the current values and a way to
/// change a value (in the app state and on the device). A module subclasses it with its own state
/// (for example the part state of a synthesizer).
class ParameterStore: ObservableObject {
    /// Sound of the library that was loaded or saved last (nil: none).
    @Published var loaded: LoadedSound?
    /// Set while values are being sent to the device (nil: idle).
    @Published var sending: SendActivity?

    /// The values of the current sound as stored in the library (nil: the store holds no sound data).
    /// A module's store provides its own format here and in `applySoundJSON`; the library only keeps it as opaque data.
    func soundJSON() -> JSONValue? { nil }

    /// Takes over the values of a library sound; false if the data does not fit this module.
    func applySoundJSON(_ json: JSONValue) -> Bool { false }

    /// true if the settings differ from the loaded library sound.
    var isModified: Bool {
        guard let loaded = loaded else { return false }
        return loaded.data != soundJSON()
    }

    /// Marks the store as "sending" for the given time (the sound display shows a progress bar meanwhile).
    func markSending(duration: Double) {
        let activity = SendActivity(start: Date(), duration: max(duration, 0.1))
        sending = activity
        DispatchQueue.main.asyncAfter(deadline: .now() + activity.duration + 0.05) { [weak self] in
            if self?.sending?.id == activity.id { self?.sending = nil }
        }
    }

    /// Definition of a parameter (nil: unknown parameter, the control then shows nothing).
    func definition(for cc: UInt8) -> ParameterDefinition? { nil }

    /// Current value of the parameter (CC value).
    func value(for cc: UInt8) -> Int { 0 }

    /// Sets the value in the app state and sends it to the device.
    func commit(_ value: Int, for cc: UInt8) {}

    /// The option whose value is closest to the current value (e.g. for received in-between values).
    func nearestOptionValue(for cc: UInt8) -> Int {
        let current = value(for: cc)
        let options = definition(for: cc)?.options ?? []
        return options.min(by: { abs($0.value - current) < abs($1.value - current) })?.value ?? current
    }

    /// true if the parameter depends on a switch (e.g. Portamento Time) and that switch is off.
    func isDependencyOff(_ parameter: ParameterDefinition) -> Bool {
        guard let required = parameter.requiresCC else { return false }
        return value(for: required) < 64
    }
}
