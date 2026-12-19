import Foundation
import SwiftUI

enum ClubStatus {
    case booting
    case signedOut
    case ready
}

enum OpenResult {
    case ok, missing, offline
}

enum CreateResult {
    case ok, empty, name, offline, failed
}

enum WriteResult {
    case ok, failed
}

@MainActor
final class ClubStore: ObservableObject {
    @Published var status: ClubStatus = .booting
    @Published var club: ClubRecord?
    @Published var offline = false
    @Published var issuedPassword: String?
    @Published var shareRoute: ShareRoute?

    private var generation = 0
    private var sequence = 0
    private var applied = 0
    private var mocked = false

    private var sessionToken: String? {
        mocked ? nil : KeychainStore.readSecret(KeychainStore.tokenKey)
    }

    func boot() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-mockClub") {
            generation += 1
            mocked = true
            club = MockClub.record
            offline = false
            issuedPassword = nil
            status = .ready
            return
        }
        #endif
        let seen = generation
        sequence += 1
        let seq = sequence
        let token = KeychainStore.readSecret(KeychainStore.tokenKey)
        let issued = KeychainStore.readSecret(KeychainStore.issuedKey)
        let cached = ClubParser.parse(KeychainStore.readClubCache())
        guard seen == generation else { return }
        issuedPassword = issued
        guard let token else {
            status = .signedOut
            return
        }
        if let cached {
            club = cached
            status = .ready
        }
        do {
            let result: ClubResponse = try await APIClient.post(TokenBody(op: "restore", token: token))
            guard seen == generation, seq > applied else { return }
            guard result.ok, let next = result.club else {
                KeychainStore.deleteSecret(KeychainStore.tokenKey)
                KeychainStore.writeClubCache(nil)
                club = nil
                status = .signedOut
                return
            }
            remember(next, seen: seen, seq: seq)
        } catch {
            guard seen == generation, seq > applied else { return }
            if cached != nil {
                offline = true
                status = .ready
                return
            }
            status = .signedOut
        }
    }

    func openClub(_ password: String) async -> OpenResult {
        generation += 1
        let seen = generation
        do {
            let result: ClubResponse = try await APIClient.post(OpenBody(readPassword: password))
            guard seen == generation else { return .offline }
            guard result.ok, let token = result.token, let next = result.club else { return .missing }
            mocked = false
            KeychainStore.writeSecret(KeychainStore.tokenKey, value: token)
            KeychainStore.deleteSecret(KeychainStore.issuedKey)
            issuedPassword = nil
            remember(next, seen: seen)
            return .ok
        } catch {
            return .offline
        }
    }

    func createClub(_ name: String) async -> CreateResult {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }
        for _ in 0..<5 {
            let password = ClubPassword.generate()
            generation += 1
            let seen = generation
            do {
                let result: ClubResponse = try await APIClient.post(
                    CreateBody(name: trimmed, readPassword: password, writePassword: password, games: [])
                )
                guard seen == generation else { return .failed }
                if !result.ok {
                    if result.reason == "name" { return .name }
                    if result.reason == "empty" { return .empty }
                    if result.reason == "failed" { return .failed }
                    continue
                }
                guard let token = result.token, let next = result.club else { return .failed }
                mocked = false
                KeychainStore.writeSecret(KeychainStore.tokenKey, value: token)
                KeychainStore.writeSecret(KeychainStore.issuedKey, value: password)
                issuedPassword = password
                remember(next, seen: seen)
                return .ok
            } catch {
                return .offline
            }
        }
        return .failed
    }

    func acknowledgePassword() {
        issuedPassword = nil
        guard !mocked else { return }
        KeychainStore.deleteSecret(KeychainStore.issuedKey)
    }

    func refresh() async {
        guard let token = sessionToken else { return }
        let seen = generation
        sequence += 1
        let seq = sequence
        do {
            let result: ClubResponse = try await APIClient.post(TokenBody(op: "refresh", token: token))
            guard seen == generation, seq > applied, result.ok, let next = result.club else { return }
            remember(next, seen: seen, seq: seq)
        } catch {
            if seen == generation, seq > applied { offline = true }
        }
    }

    func signOut() {
        generation += 1
        club = nil
        issuedPassword = nil
        offline = false
        status = .signedOut
        if mocked {
            mocked = false
            return
        }
        KeychainStore.deleteSecret(KeychainStore.tokenKey)
        KeychainStore.deleteSecret(KeychainStore.issuedKey)
        KeychainStore.writeClubCache(nil)
    }

    func saveGame(_ game: Game) async -> WriteResult {
        guard let token = sessionToken else { return .failed }
        let seen = generation
        do {
            let result: ClubResponse = try await APIClient.post(SaveBody(token: token, game: game))
            guard seen == generation, result.ok, let next = result.club else { return .failed }
            remember(next, seen: seen)
            return .ok
        } catch {
            return .failed
        }
    }

    func deleteGame(_ gameId: String) async -> WriteResult {
        guard let token = sessionToken else { return .failed }
        let seen = generation
        do {
            let result: ClubResponse = try await APIClient.post(DeleteBody(token: token, gameId: gameId))
            guard seen == generation, result.ok, let next = result.club else { return .failed }
            remember(next, seen: seen)
            return .ok
        } catch {
            return .failed
        }
    }

    func saveAvatar(name: String, image: String) async -> Bool {
        guard let token = sessionToken else { return false }
        let seen = generation
        do {
            let result: ClubResponse = try await APIClient.post(AvatarBody(token: token, name: name, image: image))
            guard seen == generation, result.ok, let next = result.club else { return false }
            remember(next, seen: seen)
            return true
        } catch {
            return false
        }
    }

    func shareGame(_ gameId: String) async -> String? {
        guard let token = sessionToken else { return nil }
        do {
            let result: ShareCreateResponse = try await APIClient.post(ShareGameBody(token: token, gameId: gameId))
            guard result.ok, let shareId = result.shareId else { return nil }
            return Links.sharePageURL(kind: "game", shareId: shareId)
        } catch {
            return nil
        }
    }

    func shareClub() async -> String? {
        guard let token = sessionToken else { return nil }
        do {
            let result: ShareCreateResponse = try await APIClient.post(ShareClubBody(token: token))
            guard result.ok, let shareId = result.shareId else { return nil }
            return Links.sharePageURL(kind: "club", shareId: shareId)
        } catch {
            return nil
        }
    }

    func photoFor(_ name: String) -> String? {
        club?.avatars?[Avatar.key(name)]
    }

    func handle(_ url: URL) {
        guard url.scheme == "pokerclub" else { return }
        let parts = url.pathComponents.filter { $0 != "/" }
        if url.host == "share", parts.count >= 2 {
            shareRoute = ShareRoute(kind: parts[0], id: parts[1])
        } else if parts.count >= 3, parts[0] == "share" {
            shareRoute = ShareRoute(kind: parts[1], id: parts[2])
        }
    }

    private func remember(_ next: ClubRecord, seen: Int, seq: Int? = nil) {
        guard seen == generation else { return }
        if let seq, seq <= applied { return }
        if let seq {
            applied = seq
        } else {
            sequence += 1
            applied = sequence
        }
        club = next
        offline = false
        status = .ready
        if let data = try? JSONEncoder().encode(next), let raw = String(data: data, encoding: .utf8) {
            KeychainStore.writeClubCache(raw)
        }
    }
}

struct ShareRoute: Identifiable, Equatable {
    var kind: String
    var id: String
}

#if DEBUG
enum MockClub {
    static let record = ClubRecord(
        id: "mock-club",
        name: "Friday night",
        readHash: "mock-read",
        writeHash: "mock-write",
        readerId: "mock-reader",
        writerId: "mock-writer",
        games: [
            Game(
                id: "mock-game-3",
                title: "Friday night",
                playedAt: "2026-12-18T12:00:00.000Z",
                oneBuyIn: 200,
                players: [
                    GamePlayer(name: "Wei", buyIns: 2, left: 620, net: 220),
                    GamePlayer(name: "Lin", buyIns: 1, left: 80, net: -120),
                    GamePlayer(name: "Hao", buyIns: 1, left: 100, net: -100),
                ]
            ),
            Game(
                id: "mock-game-2",
                title: "Sunday",
                playedAt: "2026-12-13T11:30:00.000Z",
                oneBuyIn: 100,
                players: [
                    GamePlayer(name: "Wei", buyIns: 1, left: 40, net: -60),
                    GamePlayer(name: "Mei", buyIns: 2, left: 260, net: 60),
                    GamePlayer(name: "Jun", buyIns: 1, left: 100, net: 0),
                ]
            ),
            Game(
                id: "mock-game-1",
                title: "Kitchen table",
                playedAt: "2026-12-06T13:00:00.000Z",
                oneBuyIn: 200,
                players: [
                    GamePlayer(name: "Lin", buyIns: 1, left: 350, net: 150),
                    GamePlayer(name: "Hao", buyIns: 2, left: 250, net: -150),
                    GamePlayer(name: "Mei", buyIns: 1, left: 200, net: 0),
                ]
            ),
        ],
        avatars: nil
    )
}
#endif
