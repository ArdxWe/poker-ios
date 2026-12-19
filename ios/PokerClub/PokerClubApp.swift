import SwiftUI

@main
struct PokerClubApp: App {
    @StateObject private var store = ClubStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .onOpenURL { store.handle($0) }
                .task { await store.boot() }
        }
    }
}
