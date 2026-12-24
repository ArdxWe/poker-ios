import XCTest
@testable import PokerClub

final class LedgerTests: XCTestCase {
    private let alex = Player(id: "a", name: "Alex", buyIns: 3, left: 450)
    private let sam = Player(id: "s", name: "Sam", buyIns: 1, left: 350)

    func testNetIsStackMinusBuyInsTimesTheUnit() {
        XCTAssertEqual(Ledger.playerNet(alex, oneBuyIn: 200), -150)
        XCTAssertEqual(Ledger.playerNet(sam, oneBuyIn: 200), 150)
    }

    func testOffByComparesChipsLeftWithChipsBought() {
        let session = Session(oneBuyIn: 200, players: [alex, sam])
        XCTAssertEqual(Ledger.summarize(session), Summary(totalBuyIns: 4, totalIn: 800, totalLeft: 800, offBy: 0))
    }

    func testMissingStackShowsUpAsOffBy() {
        let session = Session(oneBuyIn: 100, players: [Player(id: "a", name: "Alex", buyIns: 2, left: 100)])
        XCTAssertEqual(Ledger.summarize(session).offBy, -100)
    }

    func testEmptyOrPartialStackDoesNotBecomeZero() {
        XCTAssertNil(Ledger.chipsLeft(""))
        XCTAssertNil(Ledger.chipsLeft(" "))
        XCTAssertNil(Ledger.chipsLeft("1."))
        XCTAssertNil(Ledger.chipsLeft("1e2"))
        XCTAssertEqual(Ledger.chipsLeft("0"), 0)
        XCTAssertEqual(Ledger.chipsLeft("1200"), 1200)
    }

    func testEmptyLeftIsNotANet() {
        let open = Player(id: "a", name: "Alex", buyIns: 2, left: nil)
        XCTAssertNil(Ledger.playerNet(open, oneBuyIn: 100))
        XCTAssertEqual(Ledger.playerNet(Player(id: "a", name: "Alex", buyIns: 2, left: 0), oneBuyIn: 100), -200)
    }

    func testEmptyLeftIsLeftOutOfTheTableResult() {
        let open = Player(id: "a", name: "Alex", buyIns: 2, left: nil)
        let counted = Player(id: "s", name: "Sam", buyIns: 1, left: 350)
        XCTAssertEqual(
            Ledger.summarize(Session(oneBuyIn: 200, players: [open, counted])),
            Summary(totalBuyIns: 3, totalIn: 600, totalLeft: 350, offBy: 150)
        )
    }

    func testEmptyStacksDoNotCountAsALoss() {
        let session = Session(oneBuyIn: 200, players: [
            Player(id: "a", name: "Alex", buyIns: 1, left: nil),
            Player(id: "s", name: "Sam", buyIns: 1, left: nil),
        ])
        XCTAssertEqual(Ledger.summarize(session), Summary(totalBuyIns: 2, totalIn: 400, totalLeft: 0, offBy: 0))
    }

    func testSavingSkipsAPlayerWhoseLeftIsEmpty() {
        let session = Session(oneBuyIn: 200, players: [
            Player(id: "1", name: "Alex", buyIns: 2, left: nil),
            Player(id: "2", name: "Sam", buyIns: 1, left: 500),
            Player(id: "3", name: "alex", buyIns: 1, left: nil),
        ])
        XCTAssertEqual(
            Ledger.recordGame(session, playedAt: "2026-11-04T06:00:00.000Z", id: "g1"),
            Game(id: "g1", title: "", playedAt: "2026-11-04T06:00:00.000Z", oneBuyIn: 200, players: [
                GamePlayer(name: "Sam", buyIns: 1, left: 500, net: 300),
            ])
        )
    }

    func testNamesWithAnEmptyLeftAreNotAGame() {
        let session = Session(oneBuyIn: 200, players: [Player(id: "1", name: "Alex", buyIns: 1, left: nil)])
        XCTAssertNil(Ledger.recordGame(session, playedAt: "2026-11-04T06:00:00.000Z", id: "g1"))
    }

    func testPlayerIdCanBeMade() {
        XCTAssertNotNil(UUID(uuidString: Ledger.newId()))
    }

    func testOneGameMergesTheSameNameAndSkipsBlanks() {
        let session = Session(oneBuyIn: 200, players: [
            Player(id: "1", name: "Alex", buyIns: 1, left: 300),
            Player(id: "2", name: " alex ", buyIns: 2, left: 100),
            Player(id: "3", name: "  ", buyIns: 1, left: 200),
        ])
        XCTAssertEqual(
            Ledger.recordGame(session, playedAt: "2026-11-04T06:00:00.000Z", id: "g1", title: " Friday "),
            Game(id: "g1", title: "Friday", playedAt: "2026-11-04T06:00:00.000Z", oneBuyIn: 200, players: [
                GamePlayer(name: "Alex", buyIns: 3, left: 400, net: -200),
            ])
        )
    }

    func testTableWithNoNamesIsNotAGame() {
        let session = Session(oneBuyIn: 200, players: [Player(id: "1", name: " ", buyIns: 1, left: 200)])
        XCTAssertNil(Ledger.recordGame(session, playedAt: "2026-11-04T06:00:00.000Z", id: "g1"))
    }

    func testStandingsAddTheSamePlayerAcrossGames() {
        let first = Ledger.recordGame(Session(oneBuyIn: 100, players: [Player(id: "1", name: "Alex", buyIns: 1, left: 200)]), playedAt: "2026-11-04T06:00:00.000Z", id: "g1")
        let second = Ledger.recordGame(Session(oneBuyIn: 100, players: [Player(id: "2", name: "alex", buyIns: 2, left: 50)]), playedAt: "2026-11-04T08:00:00.000Z", id: "g2")
        XCTAssertEqual(Ledger.standings([first!, second!]), [Standing(name: "Alex", net: -50, games: 2)])
    }

    func testSavedGameListsTheBiggestWinnerFirst() {
        let names = Ledger.playersByNet([
            GamePlayer(name: "Sam", buyIns: 1, left: 0, net: -50),
            GamePlayer(name: "Alex", buyIns: 1, left: 0, net: 200),
            GamePlayer(name: "Bea", buyIns: 1, left: 0, net: 200),
            GamePlayer(name: "Rio", buyIns: 1, left: 0, net: 0),
        ]).map(\.name)
        XCTAssertEqual(names, ["Alex", "Bea", "Rio", "Sam"])
    }

    func testSignedAmountsUseAMinusGlyph() {
        XCTAssertEqual(Ledger.formatSigned(-1500), "−1,500")
        XCTAssertEqual(Ledger.formatSigned(40), "+40")
        XCTAssertEqual(Ledger.formatSigned(0), "0")
    }

    func testBuyInLabelUsesSingularForOne() {
        XCTAssertEqual(Ledger.buyInLabel(1), "1 buy-in")
        XCTAssertEqual(Ledger.buyInLabel(2), "2 buy-ins")
    }

    func testDuplicateNamesIgnoreCaseAndSpaces() {
        let players = [
            Player(id: "1", name: "Ada", buyIns: 1, left: 200),
            Player(id: "2", name: " ada ", buyIns: 1, left: 200),
        ]
        XCTAssertTrue(Ledger.hasDuplicateNames(players))
        XCTAssertFalse(Ledger.hasDuplicateNames([Player(id: "1", name: "Ada", buyIns: 1, left: 200)]))
    }

    func testPendingSaveStaysVisibleWhenTheClubListIsStale() {
        let saved = Game(
            id: "g-new",
            title: "Tonight",
            playedAt: "2026-12-24T10:00:00.000Z",
            oneBuyIn: 200,
            players: [GamePlayer(name: "Ada", buyIns: 1, left: 200, net: 0)]
        )
        let stale = ClubRecord(
            id: "club",
            name: "Friday",
            readHash: "read",
            writeHash: "write",
            readerId: "reader",
            writerId: "writer",
            games: [],
            avatars: nil
        )
        let merged = Ledger.applyingPending(club: stale, saved: [saved], deleted: [])
        XCTAssertEqual(merged.games.map(\.id), ["g-new"])
        let deleted = Ledger.applyingPending(club: merged, saved: [], deleted: ["g-new"])
        XCTAssertEqual(deleted.games, [])
    }

    func testPendingWritesStayAliveUntilTheirDeadline() {
        XCTAssertTrue(Ledger.pendingAlive(until: 100, now: 99))
        XCTAssertFalse(Ledger.pendingAlive(until: 100, now: 100))
        XCTAssertEqual(Ledger.pendingLifetime, 90)
    }

    func testClubShareRetriesWhileTheSavedGameListIsStillEmpty() {
        XCTAssertTrue(Ledger.shouldRetryClubShare(reason: "empty", localGameCount: 1))
        XCTAssertFalse(Ledger.shouldRetryClubShare(reason: "empty", localGameCount: 0))
        XCTAssertFalse(Ledger.shouldRetryClubShare(reason: "denied", localGameCount: 1))
    }

    func testPendingAvatarSurvivesAStaleClubSnapshot() {
        let photo = "data:image/jpeg;base64,/9j/AAAA"
        let merged = Ledger.applyingAvatars(server: [:], pending: ["Ada": photo])
        XCTAssertEqual(merged["ada"], photo)
        let replaced = Ledger.applyingAvatars(server: ["ada": "data:image/jpeg;base64,/9j/BBBB"], pending: ["ada": photo])
        XCTAssertEqual(replaced["ada"], photo)
    }

    #if DEBUG
    func testDemoSharesOnlyRankedResults() {
        XCTAssertEqual(ShareContent.clubSummary(MockClub.record), .summary("""
        Friday night · Ranking
        HomePoker Demo

        1. Wei  +160
        2. Mei  +60
        3. Lin  +30
        4. Jun  0
        5. Hao  −250
        """))
    }

    func testDemoGameShareUsesOnlyTheSelectedGame() {
        let game = MockClub.record.games[0]
        XCTAssertEqual(ShareContent.gameSummary(game), .summary("""
        Friday night · \(Ledger.formatPlayedAt(game.playedAt))
        HomePoker Demo

        Wei  +220
        Hao  −100
        Lin  −120
        """))
    }
    #endif

    func testShareLinksMatchTheWebsiteHash() {
        XCTAssertEqual(Links.sharePageURL(kind: "game", shareId: "Abcd1234abcd_-90", origin: "https://example.com"), "https://example.com/#s=Abcd1234abcd_-90")
        XCTAssertEqual(Links.sharePageURL(kind: "club", shareId: "Abcd1234abcd_-90", origin: "https://example.com"), "https://example.com/#cs=Abcd1234abcd_-90")
    }

    func testSavedPlayersArePeopleWhoHavePlayedByName() {
        let friday = Game(
            id: "g1",
            title: "Friday",
            playedAt: "2026-12-01T12:00:00.000Z",
            oneBuyIn: 200,
            players: [
                GamePlayer(name: "Alice", buyIns: 1, left: 300, net: 100),
                GamePlayer(name: "Bob", buyIns: 1, left: 100, net: -100),
            ]
        )
        let saturday = Game(
            id: "g2",
            title: "",
            playedAt: "2026-12-08T12:00:00.000Z",
            oneBuyIn: 200,
            players: [
                GamePlayer(name: "alice", buyIns: 1, left: 250, net: 50),
                GamePlayer(name: "Cara", buyIns: 1, left: 150, net: -50),
            ]
        )
        let players = Ledger.savedPlayers([friday, saturday])
        XCTAssertEqual(players.map(\.name), ["Alice", "Bob", "Cara"])
        XCTAssertEqual(players[0].games, 2)
        XCTAssertEqual(players[0].net, 150)
        XCTAssertEqual(Ledger.savedPlayers([]), [])
    }

    func testSavedPlayerListsGamesNewestFirst() {
        let friday = Game(
            id: "g1",
            title: "Friday",
            playedAt: "2026-12-01T12:00:00.000Z",
            oneBuyIn: 200,
            players: [GamePlayer(name: "Alice", buyIns: 1, left: 300, net: 100)]
        )
        let saturday = Game(
            id: "g2",
            title: "",
            playedAt: "2026-12-08T12:00:00.000Z",
            oneBuyIn: 200,
            players: [GamePlayer(name: "alice", buyIns: 1, left: 250, net: 50)]
        )
        XCTAssertEqual(
            Ledger.playerGames("Alice", games: [friday, saturday]),
            [
                PlayerGame(id: "g2", title: "", playedAt: saturday.playedAt, net: 50),
                PlayerGame(id: "g1", title: "Friday", playedAt: friday.playedAt, net: 100),
            ]
        )
        XCTAssertEqual(Ledger.playerGames(" ", games: [friday]), [])
    }

    func testSavedPlayerSumsDuplicateRowsInOneGame() {
        let duplicated = Game(
            id: "g3",
            title: "Sunday",
            playedAt: "2026-12-09T12:00:00.000Z",
            oneBuyIn: 200,
            players: [
                GamePlayer(name: "Alice", buyIns: 1, left: 300, net: 100),
                GamePlayer(name: " alice ", buyIns: 2, left: 250, net: -150),
                GamePlayer(name: "Bob", buyIns: 1, left: 250, net: 50),
            ]
        )
        XCTAssertEqual(
            Ledger.playerGames("Alice", games: [duplicated]),
            [PlayerGame(id: "g3", title: "Sunday", playedAt: duplicated.playedAt, net: -50)]
        )
        XCTAssertEqual(Ledger.savedPlayers([duplicated]).first { $0.name == "Alice" }?.net, -50)
    }

    func testClubPasswordIsSixDigits() {
        for _ in 0..<20 {
            let password = ClubPassword.generate()
            XCTAssertEqual(password.count, 6)
            XCTAssertNotNil(Int(password))
        }
    }
}
