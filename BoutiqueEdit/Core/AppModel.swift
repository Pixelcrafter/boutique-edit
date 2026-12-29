import Foundation
import Combine

struct MonitorEntry: Identifiable {
    let id = UUID()
    let text: String
}

/// State of the whole app: MIDI connection, tag catalog, MIDI monitor and the device modules (each with its own library).
/// The modules are passed in by the app (see `BoutiqueEditApp`), so the core does not know any device.
final class AppModel: ObservableObject {
    let midi = MIDIManager()
    /// Tags shared by the libraries of all modules.
    let tags = TagCatalog()

    @Published private(set) var modules: [any SynthModule] = []
    @Published var activeModuleID: String = "" {
        didSet { midi.configure(portName: activeModule.midiPortName) }
    }
    @Published var monitor: [MonitorEntry] = []
    /// Whether the MIDI monitor window is open (for the Window menu entry).
    @Published var monitorWindowOpen = false

    private var cancellables = Set<AnyCancellable>()

    /// The module whose editor is shown.
    var activeModule: any SynthModule {
        modules.first { $0.id == activeModuleID } ?? modules[0]
    }

    init(makeModules: (MIDIManager, TagCatalog) -> [any SynthModule]) {
        modules = makeModules(midi, tags)
        precondition(!modules.isEmpty, "At least one device module is required")
        activeModuleID = modules[0].id
        midi.configure(portName: activeModule.midiPortName)
        midi.onControlChange = { [weak self] channel, cc, value in
            DispatchQueue.main.async {
                self?.handleIncoming(channel: channel, cc: cc, value: value)
            }
        }
        midi.onPitchBend = { [weak self] channel, value in
            DispatchQueue.main.async {
                self?.activeModule.handlePitchBend(channel: channel, value: value)
            }
        }
        // Forward MIDI status changes (endpoints, selection) to the UI.
        midi.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        for module in modules {
            module.library.objectWillChange
                .sink { [weak self] _ in self?.objectWillChange.send() }
                .store(in: &cancellables)
        }
    }

    private func handleIncoming(channel: Int, cc: UInt8, value: Int) {
        let text = activeModule.handleControlChange(channel: channel, cc: cc, value: value)
        monitor.insert(MonitorEntry(text: text), at: 0)
        if monitor.count > 300 {
            monitor.removeLast(monitor.count - 300)
        }
    }

    // MARK: - Library of the active module

    func deleteSound(bankID: UUID, index: Int) {
        activeModule.library.setSound(nil, bankID: bankID, index: index)
        for store in activeModule.soundStores where store.loaded?.bankID == bankID && store.loaded?.index == index {
            store.loaded = nil
        }
    }

    /// Moves a sound to another slot of the same bank; an occupied target is exchanged.
    func moveSound(bankID: UUID, from source: Int, to target: Int) {
        activeModule.library.swapSlots(bankID: bankID, source, target)
        for store in activeModule.soundStores {
            guard let loaded = store.loaded, loaded.bankID == bankID else { continue }
            if loaded.index == source {
                store.loaded?.index = target
            } else if loaded.index == target {
                store.loaded?.index = source
            }
        }
    }

    func deleteBank(_ id: UUID) {
        activeModule.library.deleteBank(id)
        for store in activeModule.soundStores where store.loaded?.bankID == id {
            store.loaded = nil
        }
    }
}
