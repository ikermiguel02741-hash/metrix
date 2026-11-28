import SwiftUI

@main
struct MetrixApp: App {
    @StateObject private var player = Player()
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .preferredColorScheme(.dark)
        }
    }
}
