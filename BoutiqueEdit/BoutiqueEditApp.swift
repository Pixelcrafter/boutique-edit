import SwiftUI

@main
struct BoutiqueEditApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 1360, maxWidth: 1480, minHeight: 640, maxHeight: 1280)
        }
        .windowStyle(.hiddenTitleBar)
        // Window size follows the limits of the content (min. 1360 x 640, max. 1480 x 1280)
        .windowResizability(.contentSize)
    }
}
