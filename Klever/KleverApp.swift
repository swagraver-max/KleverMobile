import SwiftUI

@main
struct KleverApp: App {
    @StateObject private var engine = BrowserEngine()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(engine)
                .preferredColorScheme(.dark)
        }
    }
}
