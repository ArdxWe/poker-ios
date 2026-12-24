import Foundation

enum Ledger {
    static func playerNet(_ player: Player, oneBuyIn: Int) -> Int? {
        guard let left = player.left else { return nil }
        return left - player.buyIns * oneBuyIn
    }

    static func summarize(_ session: Session) -> Summary {
        let totalBuyIns = session.players.reduce(0) { $0 + $1.buyIns }
        let totalIn = totalBuyIns * session.oneBuyIn
        let totalLeft = session.players.reduce(0) { sum, player in
            guard let left = player.left else { return sum }
            return sum + left
        }
        let settledIn = session.players.reduce(0) { sum, player in
            guard player.left != nil else { return sum }
            return sum + player.buyIns * session.oneBuyIn
        }
        return Summary(totalBuyIns: totalBuyIns, totalIn: totalIn, totalLeft: totalLeft, offBy: totalLeft - settledIn)
    }

    static func formatAmount(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.numberStyle = .decimal
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func formatSigned(_ value: Int) -> String {
        let amount = formatAmount(abs(value))
        if value > 0 { return "+\(amount)" }
        if value < 0 { return "−\(amount)" }
        return "0"
    }

    static func buyInLabel(_ count: Int) -> String {
        count == 1 ? "1 buy-in" : "\(count) buy-ins"
    }

    static func hasDuplicateNames(_ players: [Player]) -> Bool {
        var seen = Set<String>()
        for player in players {
            let key = nameKey(player.name)
            guard !key.isEmpty else { continue }
            if !seen.insert(key).inserted { return true }
        }
        return false
    }

    static let pendingLifetime: TimeInterval = 90

    static func pendingAlive(until: TimeInterval, now: TimeInterval) -> Bool {
        until > now
    }

    static func shouldRetryClubShare(reason: String?, localGameCount: Int) -> Bool {
        reason == "empty" && localGameCount > 0
    }

    static func applyingPending(club: ClubRecord, saved: [Game], deleted: Set<String>) -> ClubRecord {
        var next = club
        var games = club.games.filter { !deleted.contains($0.id) }
        for game in saved where !deleted.contains(game.id) && !games.contains(where: { $0.id == game.id }) {
            games.insert(game, at: 0)
        }
        next.games = games
        return next
    }

    static func applyingAvatars(server: [String: String]?, pending: [String: String]) -> [String: String] {
        var avatars = Avatar.readMap(server)
        for (name, image) in pending {
            let key = Avatar.key(name)
            guard !key.isEmpty, Avatar.isImage(image) else { continue }
            avatars[key] = image
        }
        return avatars
    }

    static func wholeNumber(_ value: Int) -> Int? {
        value >= 0 ? value : nil
    }

    static func chipsLeft(_ raw: String) -> Int? {
        guard raw.range(of: #"^\d+$"#, options: .regularExpression) != nil else { return nil }
        guard let value = Int(raw) else { return nil }
        return wholeNumber(value)
    }

    static func nameKey(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func recordGame(_ session: Session, playedAt: String, id: String, title: String = "") -> Game? {
        var grouped: [String: GamePlayer] = [:]
        var order: [String] = []
        for player in session.players {
            let name = player.name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let net = playerNet(player, oneBuyIn: session.oneBuyIn), let left = player.left, !name.isEmpty else { continue }
            let key = nameKey(name)
            if var existing = grouped[key] {
                existing.buyIns += player.buyIns
                existing.left += left
                existing.net += net
                grouped[key] = existing
            } else {
                grouped[key] = GamePlayer(name: name, buyIns: player.buyIns, left: left, net: net)
                order.append(key)
            }
        }
        guard !grouped.isEmpty else { return nil }
        return Game(
            id: id,
            title: title.trimmingCharacters(in: .whitespacesAndNewlines),
            playedAt: playedAt,
            oneBuyIn: session.oneBuyIn,
            players: order.compactMap { grouped[$0] }
        )
    }

    static func standings(_ games: [Game]) -> [Standing] {
        var totals: [String: Standing] = [:]
        var order: [String] = []
        for game in games {
            var seen = Set<String>()
            for player in game.players {
                let name = player.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { continue }
                let key = nameKey(name)
                if var existing = totals[key] {
                    existing.net += player.net
                    totals[key] = existing
                } else {
                    totals[key] = Standing(name: name, net: player.net, games: 0)
                    order.append(key)
                }
                if !seen.contains(key) {
                    seen.insert(key)
                    if var row = totals[key] {
                        row.games += 1
                        totals[key] = row
                    }
                }
            }
        }
        return order.compactMap { totals[$0] }.sorted {
            if $0.net != $1.net { return $0.net > $1.net }
            return $0.name.localizedCompare($1.name) == .orderedAscending
        }
    }

    static func savedPlayers(_ games: [Game]) -> [Standing] {
        standings(games).sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    static func playerGames(_ name: String, games: [Game]) -> [PlayerGame] {
        let key = nameKey(name)
        guard !key.isEmpty else { return [] }
        return games.compactMap { game in
            let matches = game.players.filter { nameKey($0.name) == key }
            guard !matches.isEmpty else { return nil }
            let net = matches.reduce(0) { $0 + $1.net }
            return PlayerGame(id: game.id, title: game.title, playedAt: game.playedAt, net: net)
        }.sorted { $0.playedAt > $1.playedAt }
    }

    static func playersByNet(_ players: [GamePlayer]) -> [GamePlayer] {
        players.sorted {
            if $0.net != $1.net { return $0.net > $1.net }
            return $0.name.localizedCompare($1.name) == .orderedAscending
        }
    }

    static func newId() -> String {
        UUID().uuidString.lowercased()
    }

    static func formatPlayedAt(_ playedAt: String) -> String {
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let fallback = ISO8601DateFormatter()
        let date = parser.date(from: playedAt) ?? fallback.date(from: playedAt) ?? Date()
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US")
        day.dateFormat = "MMM d"
        let clock = DateFormatter()
        clock.locale = Locale(identifier: "en_US")
        clock.dateFormat = "h:mm a"
        return "\(day.string(from: date)), \(clock.string(from: date))"
    }
}
