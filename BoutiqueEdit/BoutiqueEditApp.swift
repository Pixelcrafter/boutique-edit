import SwiftUI

@main
struct BoutiqueEditApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
                .frame(minWidth: 1160, maxWidth: 1330, minHeight: 640, maxHeight: 1280)
        }
        .windowStyle(.hiddenTitleBar)
        // Window size follows the limits of the content (min. 1160 x 640, max. 1330 x 1280)
        .windowResizability(.contentSize)
    }
}
