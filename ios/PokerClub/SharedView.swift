import SwiftUI

struct SharedView: View {
    @EnvironmentObject private var store: ClubStore
    @State private var status = "loading"
    @State private var game: Game?
    @State private var games: [Game] = []
    @State private var clubName: String?
    @State private var photos: [String: String] = [:]
    @State private var openId: String?
    @State private var attempt = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if status != "game" && status != "club" {
                    Text(note)
                        .foregroundStyle(Theme.muted)
                    if status == "offline" {
                        QuietButton(label: "Try again") { attempt += 1 }
                    }
                    QuietButton(label: "Open club") { store.shareRoute = nil }
                } else {
                    if let clubName {
                        Text(clubName)
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.muted)
                    }
                    if let shown = shownGame {
                        if openId != nil {
                            QuietButton(label: "Back") { openId = nil }
                        }
                        HandTable(game: shown, photoFor: photo)
                    } else if status == "club" {
                        clubShare
                    }
                    QuietButton(label: "Open club") { store.shareRoute = nil }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.paper)
        .navigationTitle("Shared")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Theme.feltDeep, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task(id: ShareLoad(route: store.shareRoute, attempt: attempt)) {
            openId = nil
            game = nil
            games = []
            clubName = nil
            photos = [:]
            await load()
        }
    }

    private var shownGame: Game? {
        if status == "game" { return game }
        guard let openId else { return nil }
        return games.first { $0.id == openId }
    }

    private var note: String {
        switch status {
        case "loading": return "Opening shared link…"
        case "offline": return "Could not load this share."
        default: return "This share could not be found."
        }
    }

    private var clubShare: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Ranking")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.ink)
                ForEach(Ledger.standings(games), id: \.name) { row in
                    HStack(spacing: 12) {
                        PlayerFace(name: row.name, src: photo(row.name))
                        Text(row.name)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                        Spacer()
                        Text(Ledger.formatSigned(row.net))
                            .fontWeight(.bold)
                            .foregroundStyle(Theme.tone(row.net))
                    }
                }
            }
            .modifier(CardBackground())
            VStack(alignment: .leading, spacing: 12) {
                Text("Game history")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(Theme.ink)
                ForEach(games) { item in
                    Button(item.title.isEmpty ? Ledger.formatPlayedAt(item.playedAt) : item.title) {
                        openId = item.id
                    }
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.felt)
                }
            }
            .modifier(CardBackground())
        }
    }

    private func photo(_ name: String) -> String? {
        photos[Avatar.key(name)]
    }

    private func load() async {
        status = "loading"
        guard let route = store.shareRoute else {
            status = "missing"
            return
        }
        do {
            if route.kind == "game" {
                let result: GameShareResponse = try await APIClient.post(ReadShareBody(op: "readGameShare", shareId: route.id))
                guard !Task.isCancelled, store.shareRoute == route else { return }
                guard result.ok, let next = result.game else {
                    status = "missing"
                    return
                }
                game = next
                clubName = result.clubName
                photos = Avatar.readMap(result.avatars)
                status = "game"
            } else if route.kind == "club" {
                let result: ClubShareResponse = try await APIClient.post(ReadShareBody(op: "readClubShare", shareId: route.id))
                guard !Task.isCancelled, store.shareRoute == route else { return }
                guard result.ok, let next = result.games else {
                    status = "missing"
                    return
                }
                games = next
                clubName = result.clubName
                photos = Avatar.readMap(result.avatars)
                status = "club"
            } else {
                status = "missing"
            }
        } catch {
            guard !Task.isCancelled, store.shareRoute == route else { return }
            status = "offline"
        }
    }
}

private struct ShareLoad: Equatable {
    var route: ShareRoute?
    var attempt: Int
}
