import SwiftUI
import AppKit

@main
struct BoutiqueEditApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel { midi, tags in
        // The built-in device modules
        [JD08Module(midi: midi, tags: tags), JX08Module(midi: midi, tags: tags)]
    }

    var body: some Scene {
        // Single main window (not a WindowGroup): after closing it, the entry in the Window menu brings it back.
        Window("Boutique Edit", id: MainWindow.id) {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 1280, minHeight: 640)
        }
        .windowStyle(.hiddenTitleBar)
        // The window may grow freely above the minimum size (min. 1280 x 640), also in full screen mode.
        .windowResizability(.contentMinSize)
        .commands {
            // Single-window app without tabs: no New Tab, no toolbar and sidebar entries.
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .toolbar) {}
            CommandGroup(replacing: .sidebar) {}
            // Edit menu: no Undo/Redo, the clipboard commands stay (needed for the text fields in the library dialog).
            CommandGroup(replacing: .undoRedo) {}
            WindowCommands(model: model)
        }

        // MIDI monitor in its own small window, shown and hidden via the Window menu.
        Window("MIDI Monitor", id: MonitorWindow.id) {
            MonitorView()
                .environmentObject(model)
                .frame(minWidth: 320, minHeight: 160)
                .onAppear { model.monitorWindowOpen = true }
                .onDisappear { model.monitorWindowOpen = false }
        }
        .defaultSize(width: 420, height: 320)
        // The automatic menu entry only opens the window; ours also hides it.
        .commandsRemoved()
    }
}

enum MainWindow { static let id = "main" }
enum MonitorWindow { static let id = "monitor" }

/// Window menu entries: bring the main window back (also after closing it) and show or hide the MIDI monitor window.
struct WindowCommands: Commands {
    @ObservedObject var model: AppModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some Commands {
        CommandGroup(after: .windowArrangement) {
            Button("Boutique Edit") {
                openWindow(id: MainWindow.id)
            }
            Button(model.monitorWindowOpen ? "Hide MIDI Monitor" : "Show MIDI Monitor") {
                if model.monitorWindowOpen {
                    dismissWindow(id: MonitorWindow.id)
                } else {
                    openWindow(id: MonitorWindow.id)
                }
            }
        }
    }
}

/// Removes what a single-window app does not need from the standard menus: window tabs, dictation and emoji items.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        // Removes "Show Tab Bar", "Show All Tabs", "Merge All Windows" etc. from the menus.
        NSWindow.allowsAutomaticWindowTabbing = false
        // System-added Edit menu items that make no sense here.
        UserDefaults.standard.set(true, forKey: "NSDisabledDictationMenuItem")
        UserDefaults.standard.set(true, forKey: "NSDisabledCharacterPaletteMenuItem")
    }
}
