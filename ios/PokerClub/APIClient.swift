import Foundation

enum ClubAPIError: Error {
    case offline
}

struct ClubResponse: Decodable {
    var ok: Bool
    var token: String?
    var club: ClubRecord?
    var reason: String?
}

struct ShareCreateResponse: Decodable {
    var ok: Bool
    var shareId: String?
    var reason: String?
}

struct GameShareResponse: Decodable {
    var ok: Bool
    var game: Game?
    var clubName: String?
    var avatars: [String: String]?
    var reason: String?
}

struct ClubShareResponse: Decodable {
    var ok: Bool
    var games: [Game]?
    var clubName: String?
    var avatars: [String: String]?
    var reason: String?
}

enum APIClient {
    static func post<Body: Encodable, Result: Decodable>(_ body: Body) async throws -> Result {
        var request = URLRequest(url: Links.apiURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONEncoder().encode(body)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ClubAPIError.offline
        }
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw ClubAPIError.offline
        }
        do {
            return try JSONDecoder().decode(Result.self, from: data)
        } catch {
            throw ClubAPIError.offline
        }
    }
}

struct OpenBody: Encodable {
    var op = "open"
    var readPassword: String
}

struct CreateBody: Encodable {
    var op = "create"
    var name: String
    var readPassword: String
    var writePassword: String
    var games: [Game]
}

struct TokenBody: Encodable {
    var op: String
    var token: String
}

struct SaveBody: Encodable {
    var op = "save"
    var token: String
    var writePassword = ""
    var game: Game
}

struct DeleteBody: Encodable {
    var op = "delete"
    var token: String
    var writePassword = ""
    var gameId: String
}

struct AvatarBody: Encodable {
    var op = "setAvatar"
    var token: String
    var name: String
    var image: String
}

struct ShareGameBody: Encodable {
    var op = "shareGame"
    var token: String
    var gameId: String
}

struct ShareClubBody: Encodable {
    var op = "shareClub"
    var token: String
}

struct ReadShareBody: Encodable {
    var op: String
    var shareId: String
}
