import SwiftUI

@main
struct FalahWatchApp: App {
    @StateObject private var store = WatchPrayerStore()

    var body: some Scene {
        WindowGroup {
            TabView {
                WatchPrayersView(store: store)
                WatchQiblaView(store: store)
            }
            .tabViewStyle(.verticalPage)
        }
    }
}
