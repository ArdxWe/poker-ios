import Foundation

struct Player: Identifiable, Equatable {
    var id: String
    var name: String
    var buyIns: Int
    var left: Int?
    var avatar: String?
}

struct Session: Equatable {
    var oneBuyIn: Int
    var players: [Player]
}

struct Summary: Equatable {
    var totalBuyIns: Int
    var totalIn: Int
    var totalLeft: Int
    var offBy: Int
}

struct GamePlayer: Codable, Equatable {
    var name: String
    var buyIns: Int
    var left: Int
    var net: Int
}

struct Game: Codable, Equatable, Identifiable {
    var id: String
    var title: String
    var playedAt: String
    var oneBuyIn: Int
    var players: [GamePlayer]
}

struct Standing: Equatable {
    var name: String
    var net: Int
    var games: Int
}

struct PlayerGame: Equatable, Identifiable {
    var id: String
    var title: String
    var playedAt: String
    var net: Int
}

struct ClubRecord: Codable, Equatable {
    var id: String
    var name: String
    var readHash: String
    var writeHash: String
    var readerId: String
    var writerId: String
    var games: [Game]
    var avatars: [String: String]?
}

enum ClubParser {
    static func parse(_ raw: String?) -> ClubRecord? {
        guard let raw, let data = raw.data(using: .utf8) else { return nil }
        guard let club = try? JSONDecoder().decode(ClubRecord.self, from: data) else { return nil }
        guard !club.name.isEmpty, !club.id.isEmpty, !club.readHash.isEmpty else { return nil }
        return club
    }
}
