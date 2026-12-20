import Foundation

enum ShareContent: Equatable {
    case link(String)
    case summary(String)

    static func clubSummary(_ club: ClubRecord) -> ShareContent {
        let rows = Ledger.standings(club.games).enumerated().map { index, row in
            "\(index + 1). \(row.name)  \(Ledger.formatSigned(row.net))"
        }
        return .summary((["\(club.name) · Ranking", "HomePoker Demo", ""] + rows).joined(separator: "\n"))
    }

    static func gameSummary(_ game: Game) -> ShareContent {
        let date = Ledger.formatPlayedAt(game.playedAt)
        let title = game.title.isEmpty ? date : "\(game.title) · \(date)"
        let rows = Ledger.playersByNet(game.players).map { player in
            "\(player.name)  \(Ledger.formatSigned(player.net))"
        }
        return .summary(([title, "HomePoker Demo", ""] + rows).joined(separator: "\n"))
    }
}

enum Links {
    static let siteOrigin = "https://ardxwe-table.netlify.app"
    static let apiURL = URL(string: "\(siteOrigin)/api/club")!

    static func sharePageURL(kind: String, shareId: String, origin: String = siteOrigin) -> String {
        let hash = kind == "club" ? "cs" : "s"
        return "\(origin)/#\(hash)=\(shareId)"
    }
}
