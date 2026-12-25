import SwiftUI

@main
struct BlurryHandsApp: App {
    var body: some Scene {
        Window("BlurryHands", id: "main") {
            ContentView()
                .frame(minWidth: 560, minHeight: 470)
        }
        .defaultSize(width: 780, height: 640)
        .windowResizability(.contentMinSize)
    }
}
