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

    /// true if the settings differ from the loaded library sound.
    var isModified: Bool { false }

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
