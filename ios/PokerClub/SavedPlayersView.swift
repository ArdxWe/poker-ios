import SwiftUI

struct SavedPlayersView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var openName: String?

    private var players: [Standing] {
        Ledger.savedPlayers(store.club?.games ?? [])
    }

    var body: some View {
        Group {
            if store.club == nil {
                Text("Opening club…")
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if players.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("No saved players yet")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundStyle(Theme.ink)
                        Text("Players stay here after you record a game.")
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(28)
                    .background(Theme.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .padding(20)
                }
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("People who have already played in this club.")
                            .foregroundStyle(Theme.muted)
                        ForEach(players, id: \.name) { player in
                            playerCard(player)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.paper)
        .navigationTitle("Saved players")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.feltDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task { await store.refresh() }
    }

    private func playerCard(_ player: Standing) -> some View {
        let key = Ledger.nameKey(player.name)
        let open = openName == key
        let games = open ? Ledger.playerGames(player.name, games: store.club?.games ?? []) : []
        return VStack(alignment: .leading, spacing: 10) {
            Button {
                openName = open ? nil : key
            } label: {
                HStack(spacing: 12) {
                    PlayerFace(name: player.name, src: store.photoFor(player.name))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(player.name)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        Text("\(player.games) \(player.games == 1 ? "game" : "games")")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Text(Ledger.formatSigned(player.net))
                        .font(.system(size: 17, weight: .bold).monospacedDigit())
                        .foregroundStyle(Theme.tone(player.net))
                }
            }
            .accessibilityIdentifier("saved-player-\(player.name)")
            if open {
                ForEach(games) { game in
                    NavigationLink {
                        GameDetailView(gameId: game.id)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(game.title.isEmpty ? Ledger.formatPlayedAt(game.playedAt) : game.title)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Theme.felt)
                                if !game.title.isEmpty {
                                    Text(Ledger.formatPlayedAt(game.playedAt))
                                        .font(.system(size: 13))
                                        .foregroundStyle(Theme.muted)
                                }
                            }
                            Spacer()
                            Text(Ledger.formatSigned(game.net))
                                .fontWeight(.bold)
                                .foregroundStyle(Theme.tone(game.net))
                        }
                        .padding(.top, 10)
                        .overlay(alignment: .top) { Divider().overlay(Theme.line) }
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
