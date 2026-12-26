import SwiftUI

@main
struct QuranKareemApp: App {
    @StateObject private var store = MushafStore()

    var body: some Scene {
        WindowGroup {
            MushafReaderView(store: store)
                .environment(\.layoutDirection, .rightToLeft)
                .preferredColorScheme(.light)
        }
    }
}
