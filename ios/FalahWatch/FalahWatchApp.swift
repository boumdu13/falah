import SwiftUI

@main
struct FalahWatchApp: App {
    @StateObject private var store = WatchPrayerStore()

    var body: some Scene {
        WindowGroup {
            WatchMainView(store: store)
        }
    }
}
