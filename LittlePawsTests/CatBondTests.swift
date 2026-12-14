import XCTest
@testable import AppUnderTest

final class CatBondTests: XCTestCase {
    func testPettingIsPersonalAndRemembersTheFirstMomentWithoutAffectingCare() throws {
        var game = GameState()
        game.staff[1].resting = true
        let pay = game.payroll
        let ollie = try XCTUnwrap(game.spendTime(with: "ollie", doing: .pet))
        let freddie = try XCTUnwrap(game.spendTime(with: "freddie", doing: .pet))
        XCTAssertNotEqual(ollie.text, freddie.text)
        game.day = 2
        XCTAssertEqual(game.spendTime(with: "ollie", doing: .pet)?.text, ollie.text)
        XCTAssertEqual(game.staff[0].memories?.map(\.day), [1])
        XCTAssertEqual(game.staff[1].memories?.first, freddie)
        XCTAssertTrue(game.staff[1].resting)
        XCTAssertEqual(game.payroll, pay)
        XCTAssertEqual(game.coins, 900)
        XCTAssertNil(game.spendTime(with: "sal", doing: .pet))
        game.phase = .service
        XCTAssertNil(game.spendTime(with: "ollie", doing: .pet))
    }
}

extension CatBondTests {
    func testEveryFriendHasTheirOwnBirthdayStoryAndPreferences() throws {
        var game = GameState()
        game.staff = CatStaff.candidates
        var world = Neighborhood()
        world.activeGame = game
        var stories = Set<String>(), birthdays = Set<Int>(), talents = Set<String>()
        for cat in game.staff {
            birthdays.insert(try XCTUnwrap(world.nextStaffBirthday(for: cat.id)))
            XCTAssertNil(cat.story)
            let profile = cat.profile
            talents.insert(profile.talent)
            let refusal = try XCTUnwrap(game.spendTime(with: cat.id, doing: profile.pass))
            XCTAssertTrue(refusal.text.contains("passes"))
            XCTAssertEqual(game.staff.first { $0.id == cat.id }?.morale, 90)
            XCTAssertNotNil(game.spendTime(with: cat.id, doing: profile.treat))
            XCTAssertNil(game.staff.first { $0.id == cat.id }?.story)
            XCTAssertNotNil(game.spendTime(with: cat.id, doing: profile.toy))
            let friend = try XCTUnwrap(game.staff.first { $0.id == cat.id })
            stories.insert(try XCTUnwrap(friend.story))
            XCTAssertNotNil(game.spendTime(with: cat.id, doing: .quiet))
        }
        XCTAssertEqual(stories.count, 8)
        XCTAssertEqual(birthdays, [3, 6, 9, 12, 15, 18, 21, 24])
        world.activeGame.day = 3
        XCTAssertEqual(world.nextStaffBirthday(for: "ollie"), 3)
        world.activeGame.day = 4
        XCTAssertEqual(world.nextStaffBirthday(for: "ollie"), 31)
        XCTAssertEqual(talents.count, 8)
        XCTAssertEqual(game.coins, 900)
        XCTAssertEqual(game.tick, 0)
    }
}

@MainActor final class CatFriendshipTests: XCTestCase {
    func testSharedTalentFollowsBothFriendsThroughMigrationTransferAndRelaunch() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        var legacy = GameState()
        legacy.staff[0].id = "miso"
        legacy.staff[0].accessory = "Bow"
        legacy.staff[0].skill = 4
        legacy.staff[0].resting = true
        legacy.staff[1].id = "mochi"
        legacy.staff.append(.init(id: "juniper", name: "Juniper", personality: "Shy",
                                  color: "AABBCC", favorite: "Host", role: "Host"))
        legacy.reputation = 24
        try JSONEncoder().encode(legacy).write(to: url)
        let store = GameStore(saveURL: url)
        XCTAssertNil(store.game.spendTime(with: "ollie", doing: .talent, inviting: "freddie"))
        for action in [CatActivity.pet, .quiet] {
            XCTAssertNotNil(store.game.spendTime(with: "ollie", doing: action))
        }
        XCTAssertNil(store.game.spendTime(with: "ollie", doing: .talent, inviting: "ollie"))
        XCTAssertNil(store.game.spendTime(with: "ollie", doing: .pet, inviting: "freddie"))
        for _ in 0..<2 {
            let scene = try XCTUnwrap(store.game.spendTime(with: "ollie", doing: .talent, inviting: "freddie"))
            XCTAssertTrue(scene.text.contains("Freddie"))
        }
        XCTAssertEqual(store.game.staff[0].memories?.count, 3)
        XCTAssertEqual(store.game.staff[1].memories?.count, 1)
        XCTAssertNil(store.game.staff[1].story)
        XCTAssertNotNil(store.game.spendTime(with: "juniper", doing: .quiet))
        XCTAssertNil(store.neighborhood.expand("bookshop"))
        XCTAssertNil(store.neighborhood.transfer("ollie", to: "bookshop"))
        store.save()
        let loaded = GameStore(saveURL: url)
        XCTAssertNil(loaded.saveWarning)
        XCTAssertEqual(loaded.game.staff[0].friendIDs, ["ollie"])
        XCTAssertEqual(loaded.game.staff[1].name, "Juniper")
        XCTAssertEqual(loaded.game.staff[1].memories?.count, 1)
        loaded.visit("bookshop")
        let ollie = try XCTUnwrap(loaded.game.staff.first { $0.id == "ollie" })
        XCTAssertEqual(ollie.friendIDs, ["freddie"])
        XCTAssertEqual(ollie.accessory, "Bow")
        XCTAssertTrue(ollie.resting)
        XCTAssertEqual(ollie.skill, 4)
        XCTAssertEqual(ollie.appearance, .ollie)
        XCTAssertNotNil(ollie.story)
        XCTAssertNil(loaded.game.spendTime(with: "ollie", doing: .talent, inviting: "freddie"))
        XCTAssertNotNil(loaded.game.spendTime(with: "ollie", doing: .talent, inviting: "echo"))
        XCTAssertEqual(loaded.game.staff.last?.friendIDs, ["freddie", "echo"])
    }
}

extension CatBondTests {
    func testEveryTalentWorksAloneAndWithATeammateWithoutChangingManagement() throws {
        var lines = Set<String>()
        for cat in CatStaff.candidates {
            var world = Neighborhood()
            let friend = cat.id == "ollie" ? "freddie" : "ollie"
            world.activeGame.staff = [cat, try XCTUnwrap(CatStaff.candidates.first { $0.id == friend })]
            world.activeGame.staff[0].skill = 2
            XCTAssertNil(world.promote(cat.id))
            world.activeGame.staff[0].resting = true
            world.locations[0].policy.arrangeRest = false
            var game = world.activeGame
            let payroll = game.payroll
            let coins = game.coins
            let stock = game.stored
            for action in [CatActivity.pet, .quiet] {
                XCTAssertNotNil(game.spendTime(with: cat.id, doing: action))
                XCTAssertNotNil(game.spendTime(with: friend, doing: action))
            }
            let solo = try XCTUnwrap(game.spendTime(with: cat.id, doing: .talent))
            XCTAssertTrue(solo.text.contains("you"))
            lines.insert(solo.text)
            XCTAssertNotNil(game.spendTime(with: cat.id, doing: .talent, inviting: friend))
            XCTAssertNotNil(game.spendTime(with: friend, doing: .talent, inviting: cat.id))
            XCTAssertEqual(game.staff[0].friendIDs, [friend])
            XCTAssertEqual(game.staff[1].friendIDs, [cat.id])
            XCTAssertEqual(game.staff[0].memories?.suffix(2).map(\.isGuest), [false, true])
            XCTAssertEqual(game.staff[1].memories?.suffix(2).map(\.isGuest), [true, false])
            XCTAssertEqual(game.payroll, payroll)
            XCTAssertEqual(game.coins, coins)
            XCTAssertEqual(game.stored, stock)
            XCTAssertEqual(game.staff[0].role, "Manager")
            XCTAssertTrue(game.staff[0].resting)
            XCTAssertEqual(game.staff[0].skill, 2)
            XCTAssertEqual(game.staff[1].role, game.staff[1].favorite)
            world.activeGame = game
            XCTAssertEqual(world.locations[0].managerID, cat.id)
            XCTAssertNil(world.openDay())
            world.advance(GameState.dayLength)
            XCTAssertEqual(world.activeGame.report.wages, payroll)
            world.nextDay()
            XCTAssertEqual(world.activeGame.staff[0].friendIDs, [friend])
        }
        XCTAssertEqual(lines.count, 8)
    }
}
