import SwiftUI

struct ClubHomeView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var notice = ""
    @State private var pendingDelete: Game?

    private var games: [Game] {
        (store.club?.games ?? []).sorted { $0.playedAt > $1.playedAt }
    }

    var body: some View {
        Group {
            if let club = store.club {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if store.offline {
                            Text("Could not reach the server. Showing the last saved games.")
                                .foregroundStyle(Theme.muted)
                        }
                        if !notice.isEmpty {
                            Text(notice).foregroundStyle(Theme.muted)
                        }
                        NavigationLink {
                            NewGameView()
                        } label: {
                            Text("New game")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(Theme.navy)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(Theme.sand)
                                .clipShape(RoundedRectangle(cornerRadius: 22))
                        }
                        .accessibilityIdentifier("new-game")
                        NavigationLink {
                            SavedPlayersView()
                        } label: {
                            HStack {
                                Text("Saved players")
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(Theme.ink)
                                Spacer()
                                Text(Ledger.savedPlayers(store.club?.games ?? []).isEmpty ? "None yet" : String(Ledger.savedPlayers(store.club?.games ?? []).count))
                                    .fontWeight(.bold)
                                    .foregroundStyle(Theme.sand)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                        }
                        .accessibilityIdentifier("saved-players")
                        HStack(spacing: 10) {
                            SecondaryButton(label: "Share", height: 52, radius: 22) { Task { await share(await store.shareClub()) } }
                            SecondaryButton(label: "Switch club", height: 52, radius: 22) { store.signOut() }
                        }
                        if games.isEmpty {
                            VStack(spacing: 8) {
                                Text("♣")
                                    .font(.system(size: 36))
                                    .foregroundStyle(Theme.sand)
                                Text("No games yet")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(Theme.ink)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(32)
                            .background(Theme.card)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                        } else {
                            ranking
                            history
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .navigationTitle(club.name)
            } else {
                Text("Opening club…")
                    .foregroundStyle(Theme.muted)
            }
        }
        .clubScreen()
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .task { await store.refresh() }
        .alert("Remove game", isPresented: Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )) {
            Button("Cancel", role: .cancel) { pendingDelete = nil }
            Button("Remove", role: .destructive) {
                guard let game = pendingDelete else { return }
                pendingDelete = nil
                Task {
                    if await store.deleteGame(game.id) != .ok {
                        notice = "Could not remove that game."
                    }
                }
            }
        } message: {
            Text("Remove \(pendingDelete.map { $0.title.isEmpty ? Ledger.formatPlayedAt($0.playedAt) : $0.title } ?? "")?")
        }
    }

    private var ranking: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Ranking")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.sand)
            ForEach(Ledger.standings(games), id: \.name) { row in
                HStack(spacing: 12) {
                    PlayerFace(name: row.name, src: store.photoFor(row.name))
                    Text(row.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    Spacer()
                    Text("\(row.games)")
                        .foregroundStyle(Theme.muted)
                        .monospacedDigit()
                        .frame(width: 28, alignment: .trailing)
                    Text(Ledger.formatSigned(row.net))
                        .fontWeight(.bold)
                        .monospacedDigit()
                        .foregroundStyle(Theme.tone(row.net))
                        .frame(width: 88, alignment: .trailing)
                }
            }
        }
        .modifier(CardBackground())
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("History")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.sand)
            ForEach(games) { game in
                let title = game.title.isEmpty ? Ledger.formatPlayedAt(game.playedAt) : game.title
                HStack(alignment: .center, spacing: 4) {
                    NavigationLink {
                        GameDetailView(gameId: game.id)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                            if !game.title.isEmpty {
                                Text(Ledger.formatPlayedAt(game.playedAt))
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    QuietButton(label: "Share") { Task { await share(await store.shareGame(game.id)) } }
                    QuietButton(label: "Remove", destructive: true) { pendingDelete = game }
                }
                .padding(.top, 8)
                .overlay(alignment: .top) { Divider().overlay(Theme.line.opacity(0.32)) }
            }
        }
        .modifier(CardBackground())
    }

    private func share(_ url: String?) async {
        notice = ""
        guard let url else {
            notice = "Could not create a share link."
            return
        }
        SharePresenter.present(url)
        notice = "Link copied."
    }
}
