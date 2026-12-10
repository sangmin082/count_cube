import SwiftUI

@main
struct CountCubeApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .onAppear { AdManager.shared.start() }
        }
    }
}
