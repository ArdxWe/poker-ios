import SwiftUI

enum ClubTab: Hashable {
    case club
    case players
    case newGame
}

struct ClubTabsView: View {
    @State private var tab: ClubTab = .club
    @State private var newGameReset = 0

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack {
                ClubHomeView(onNewGame: {
                    newGameReset += 1
                    tab = .newGame
                })
            }
            .tabItem {
                Label("Club", systemImage: "suit.spade.fill")
            }
            .tag(ClubTab.club)
            .accessibilityIdentifier("tab-club")

            NavigationStack {
                SavedPlayersView()
            }
            .tabItem {
                Label("Players", systemImage: "person.2.fill")
            }
            .tag(ClubTab.players)
            .accessibilityIdentifier("tab-players")

            NavigationStack {
                NewGameView(resetToken: newGameReset)
            }
            .tabItem {
                Label("New game", systemImage: "plus.circle.fill")
            }
            .tag(ClubTab.newGame)
            .accessibilityIdentifier("tab-new-game")
        }
        .toolbarBackground(Theme.navy, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
    }
}
