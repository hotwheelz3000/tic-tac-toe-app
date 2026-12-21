import SwiftUI

@main
struct TicTacToeApp: App {
    var body: some Scene {
        WindowGroup {
            // The board picture is black on white, so the app stays light.
            ContentView()
                .preferredColorScheme(.light)
        }
    }
}
