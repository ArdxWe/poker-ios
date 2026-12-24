import Foundation
import SwiftUI
import UIKit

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
    private var awaitingSave: [String: Game] = [:]
    private var awaitingDelete: Set<String> = []
    private var settling = false

    private var sessionToken: String? {
        mocked ? nil : KeychainStore.readSecret(KeychainStore.tokenKey)
    }

    var sessionGeneration: Int { generation }

    func sessionMatches(_ seen: Int) -> Bool {
        seen == generation
    }

    func boot() async {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-mockClub") {
            generation += 1
            mocked = true
            club = MockClub.record
            club?.avatars = Avatar.readMap(club?.avatars)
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
            loadPending(for: cached.id)
            club = reconciled(cached)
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
            loadPending(for: next.id)
            remember(next, seen: seen, seq: seq)
            settleWrites()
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
            awaitingSave = [:]
            awaitingDelete = []
            KeychainStore.writeSecret(KeychainStore.tokenKey, value: token)
            KeychainStore.deleteSecret(KeychainStore.issuedKey)
            issuedPassword = nil
            loadPending(for: next.id)
            remember(next, seen: seen)
            settleWrites()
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
                awaitingSave = [:]
                awaitingDelete = []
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
        awaitingSave = [:]
        awaitingDelete = []
        settling = false
        clearPending()
        if mocked {
            mocked = false
            return
        }
        KeychainStore.deleteSecret(KeychainStore.tokenKey)
        KeychainStore.deleteSecret(KeychainStore.issuedKey)
        KeychainStore.writeClubCache(nil)
    }

    func saveGame(_ game: Game, seen: Int? = nil) async -> WriteResult {
        let seen = seen ?? generation
        guard seen == generation else { return .failed }
        if mocked {
            guard var current = club else { return .failed }
            current.games.removeAll { $0.id == game.id }
            current.games.insert(game, at: 0)
            club = current
            return .ok
        }
        guard let token = sessionToken else { return .failed }
        do {
            let result: ClubResponse = try await APIClient.post(SaveBody(token: token, game: game))
            guard seen == generation, result.ok, let next = result.club else { return .failed }
            awaitingDelete.remove(game.id)
            awaitingSave[game.id] = game
            storePending(for: next.id)
            remember(next, seen: seen)
            settleWrites()
            return .ok
        } catch {
            return .failed
        }
    }

    func deleteGame(_ gameId: String) async -> WriteResult {
        if mocked {
            guard var current = club else { return .failed }
            current.games.removeAll { $0.id == gameId }
            club = current
            return .ok
        }
        guard let token = sessionToken else { return .failed }
        let seen = generation
        do {
            let result: ClubResponse = try await APIClient.post(DeleteBody(token: token, gameId: gameId))
            guard seen == generation, result.ok, let next = result.club else { return .failed }
            awaitingSave.removeValue(forKey: gameId)
            awaitingDelete.insert(gameId)
            storePending(for: next.id)
            remember(next, seen: seen)
            settleWrites()
            return .ok
        } catch {
            return .failed
        }
    }

    func saveAvatar(name: String, image: String, seen: Int? = nil) async -> Bool {
        let seen = seen ?? generation
        guard seen == generation else { return false }
        if mocked {
            guard Avatar.isImage(image), mocked else { return false }
            var next = club?.avatars ?? [:]
            next[Avatar.key(name)] = image
            club?.avatars = next
            return true
        }
        guard !mocked, let token = sessionToken else { return false }
        do {
            let result: ClubResponse = try await APIClient.post(AvatarBody(token: token, name: name, image: image))
            guard seen == generation, result.ok, let next = result.club else { return false }
            remember(next, seen: seen)
            return true
        } catch {
            return false
        }
    }

    func shareGame(_ gameId: String) async -> ShareContent? {
        if mocked {
            guard let game = club?.games.first(where: { $0.id == gameId }) else { return nil }
            return .gameSummary(game)
        }
        guard let token = sessionToken else { return nil }
        do {
            let result: ShareCreateResponse = try await APIClient.post(ShareGameBody(token: token, gameId: gameId))
            guard result.ok, let shareId = result.shareId else { return nil }
            return .link(Links.sharePageURL(kind: "game", shareId: shareId))
        } catch {
            return nil
        }
    }

    func shareClub() async -> ShareContent? {
        if mocked, let club {
            return .clubSummary(club)
        }
        guard let token = sessionToken else { return nil }
        do {
            let result: ShareCreateResponse = try await APIClient.post(ShareClubBody(token: token))
            guard result.ok, let shareId = result.shareId else { return nil }
            return .link(Links.sharePageURL(kind: "club", shareId: shareId))
        } catch {
            return nil
        }
    }

    func photoFor(_ name: String) -> String? {
        guard let avatars = club?.avatars else { return nil }
        let key = Avatar.key(name)
        if let image = avatars[key] { return image }
        return avatars.first { Avatar.key($0.key) == key }?.value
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
        var stored = reconciled(next)
        stored.avatars = Avatar.readMap(next.avatars)
        club = stored
        offline = false
        status = .ready
        if let data = try? JSONEncoder().encode(stored), let raw = String(data: data, encoding: .utf8) {
            KeychainStore.writeClubCache(raw)
        }
    }

    private func reconciled(_ next: ClubRecord) -> ClubRecord {
        confirmPending(against: next)
        return Ledger.applyingPending(club: next, saved: Array(awaitingSave.values), deleted: awaitingDelete)
    }

    private func confirmPending(against club: ClubRecord) {
        let ids = Set(club.games.map(\.id))
        for id in Array(awaitingSave.keys) where ids.contains(id) {
            awaitingSave.removeValue(forKey: id)
        }
        for id in Array(awaitingDelete) where !ids.contains(id) {
            awaitingDelete.remove(id)
        }
        storePending(for: club.id)
    }

    private func settleWrites() {
        guard !mocked, !settling, !awaitingSave.isEmpty || !awaitingDelete.isEmpty else { return }
        settling = true
        let seen = generation
        Task {
            for _ in 0..<12 {
                try? await Task.sleep(nanoseconds: 700_000_000)
                guard seen == generation else { break }
                await refresh()
                if awaitingSave.isEmpty && awaitingDelete.isEmpty { break }
            }
            if seen == generation { settling = false }
        }
    }

    private struct PendingWrites: Codable {
        var clubId: String
        var saved: [Game]
        var deleted: [String]
    }

    private func pendingKey(_ clubId: String) -> String {
        "pending-writes.\(clubId)"
    }

    private func loadPending(for clubId: String) {
        awaitingSave = [:]
        awaitingDelete = []
        guard let raw = UserDefaults.standard.string(forKey: pendingKey(clubId)),
              let data = raw.data(using: .utf8),
              let pending = try? JSONDecoder().decode(PendingWrites.self, from: data),
              pending.clubId == clubId else { return }
        awaitingSave = Dictionary(uniqueKeysWithValues: pending.saved.map { ($0.id, $0) })
        awaitingDelete = Set(pending.deleted)
    }

    private func storePending(for clubId: String) {
        if awaitingSave.isEmpty && awaitingDelete.isEmpty {
            UserDefaults.standard.removeObject(forKey: pendingKey(clubId))
            return
        }
        let pending = PendingWrites(clubId: clubId, saved: Array(awaitingSave.values), deleted: Array(awaitingDelete))
        guard let data = try? JSONEncoder().encode(pending), let raw = String(data: data, encoding: .utf8) else { return }
        UserDefaults.standard.set(raw, forKey: pendingKey(clubId))
    }

    private func clearPending() {
        for key in UserDefaults.standard.dictionaryRepresentation().keys where key.hasPrefix("pending-writes.") {
            UserDefaults.standard.removeObject(forKey: key)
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
        avatars: [
            "wei": portrait(skin: (0.93, 0.76, 0.62), hair: (0.18, 0.12, 0.10), shirt: (0.72, 0.28, 0.24)),
            "lin": portrait(skin: (0.86, 0.68, 0.54), hair: (0.12, 0.10, 0.09), shirt: (0.22, 0.42, 0.62)),
            "hao": portrait(skin: (0.78, 0.58, 0.44), hair: (0.28, 0.18, 0.12), shirt: (0.24, 0.48, 0.36)),
            "mei": portrait(skin: (0.95, 0.80, 0.68), hair: (0.42, 0.22, 0.16), shirt: (0.62, 0.32, 0.48)),
            "jun": portrait(skin: (0.70, 0.50, 0.38), hair: (0.08, 0.08, 0.08), shirt: (0.78, 0.58, 0.22)),
        ]
    )

    private static func portrait(skin: (CGFloat, CGFloat, CGFloat), hair: (CGFloat, CGFloat, CGFloat), shirt: (CGFloat, CGFloat, CGFloat)) -> String {
        let side: CGFloat = 96
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            UIColor(red: shirt.0, green: shirt.1, blue: shirt.2, alpha: 1).setFill()
            UIRectFill(CGRect(x: 0, y: 0, width: side, height: side))
            UIColor(red: hair.0, green: hair.1, blue: hair.2, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 18, y: 8, width: 60, height: 52)).fill()
            UIColor(red: skin.0, green: skin.1, blue: skin.2, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 24, y: 22, width: 48, height: 50)).fill()
            UIColor(red: hair.0, green: hair.1, blue: hair.2, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 22, y: 14, width: 52, height: 28)).fill()
            UIColor(red: 0.16, green: 0.12, blue: 0.10, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 36, y: 40, width: 6, height: 7)).fill()
            UIBezierPath(ovalIn: CGRect(x: 54, y: 40, width: 6, height: 7)).fill()
            UIColor(red: shirt.0, green: shirt.1, blue: shirt.2, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 16, y: 70, width: 64, height: 40)).fill()
        }
        return Avatar.jpegDataURL(from: image) ?? ""
    }
}
#endif
