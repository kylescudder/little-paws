import XCTest
import UIKit
@testable import AppUnderTest

final class StaffProgressionTests: XCTestCase {
    func testEveryCatHasABundledCreditsPhoto() {
        for cat in CatStaff.candidates {
            XCTAssertNotNil(UIImage(named: "cat-\(cat.id)")?.cgImage, cat.name)
        }
    }

    func testExactRosterAndStartingPair() {
        XCTAssertEqual(CatStaff.candidates.map(\.name), ["Ollie","Freddie","Eddie","Echo","Snips","Duffy","Charlie","Sal"])
        XCTAssertEqual(GameState().staff.map(\.id), ["ollie","freddie"])
        XCTAssertEqual(Set(CatStaff.candidates.map(\.id)).count, 8)
        XCTAssertEqual(CatStaff.candidates.map(\.unlockGoodwill), [0,0,12,24,40,55,70,90])
        XCTAssertTrue(CatStaff.candidates.allSatisfy { $0.appearance != nil })
    }
    func testGoodwillBoundariesAndWelcomeOrder() {
        var world = Neighborhood()
        world.locations.append(.init(id:"test-room", state:GameState()))
        world.locations[1].state.staff = []
        for cat in CatStaff.candidates.dropFirst(2) {
            world.locations[0].state.reputation = cat.unlockGoodwill - 1
            let before = world.welcomedCatIDs
            XCTAssertNotNil(world.hire(cat.id), cat.name)
            XCTAssertEqual(world.welcomedCatIDs, before)
            world.locations[0].state.reputation += 1
            if let later = world.unassignedCats.dropFirst().first { XCTAssertNotNil(world.hire(later.id)) }
            if world.activeGame.staff.count == 6 { XCTAssertNil(world.visit("test-room")) }
            XCTAssertNil(world.hire(cat.id), cat.name)
        }
        XCTAssertTrue(world.unassignedCats.isEmpty)
        XCTAssertEqual(world.welcomedCatIDs.count, 8)
    }
    func testHighGoodwillCannotSkipEarlierFriendsEvenInDirectCafeModel() {
        var game = GameState()
        game.reputation = 100
        XCTAssertNotNil(game.hire("sal"))
        XCTAssertNotNil(game.hire("echo"))
        XCTAssertEqual(game.staff.count, 2)
        XCTAssertNil(game.hire("eddie"))
        XCTAssertNil(game.hire("echo"))
    }
    func testExpansionWelcomesOnlyEligibleCatsInOrder() {
        var world = Neighborhood()
        world.coins = 4000
        world.locations[0].state.reputation = 24
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertEqual(world.locations[1].state.staff.map(\.id), ["eddie","echo"])
        world.locations[0].state.reputation = 70
        XCTAssertNil(world.expand("garden"))
        XCTAssertEqual(world.locations[2].state.staff.map(\.id), ["snips","duffy"])
        XCTAssertNotNil(world.hire("sal"))
        XCTAssertNil(world.hire("charlie"))
        world.locations[0].state.reputation = 90
        XCTAssertNil(world.hire("sal"))
        XCTAssertEqual(world.welcomedCatIDs.count, 8)
    }
    func testExpansionCannotBypassNextCatsGoodwillAfterEarlyHiring() {
        var world = Neighborhood()
        world.locations[0].state.reputation = 24
        XCTAssertNil(world.hire("eddie"))
        XCTAssertNil(world.hire("echo"))
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertTrue(world.locations[1].state.staff.isEmpty)
        XCTAssertNotNil(world.hire("snips"))
    }
    func testGlobalProgressSurvivesTransfers() {
        var world = Neighborhood()
        world.locations[0].state.reputation = 90
        world.coins = 4000
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.transfer("ollie",to:"bookshop"))
        XCTAssertNil(world.hire("snips")) // Ollie is welcomed, even though he moved.
        XCTAssertNil(world.visit("bookshop"))
        XCTAssertNil(world.hire("duffy"))
        XCTAssertNil(world.hire("charlie"))
        XCTAssertNil(world.hire("sal"))
        XCTAssertEqual(world.activeGame.staff.count, 6)
        XCTAssertNotNil(world.hire("ollie"))
        XCTAssertEqual(world.welcomedCatIDs.count, 8)
    }
    func testFullCafeDoesNotConsumeNextFriendAndExpansionCanWelcomeThem() {
        var world = Neighborhood()
        world.coins = 4000
        world.locations[0].state.reputation = 90
        for id in ["eddie","echo","snips","duffy"] { XCTAssertNil(world.hire(id)) }
        XCTAssertNotNil(world.hire("charlie"))
        XCTAssertEqual(world.activeGame.staff.count, 6)
        XCTAssertEqual(world.unassignedCats.first?.id,"charlie")
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertEqual(world.locations[1].state.staff.map(\.id),["charlie","sal"])
        XCTAssertEqual(world.welcomedCatIDs.count, 8)
    }
}

@MainActor final class StaffMigrationTests: XCTestCase {
    private func legacyCat(_ id: String) -> CatStaff {
        .init(id:id, name:"Old name", personality:"Old personality", color:"AAAAAA", favorite:"Baker", role:"Manager", skill:4, morale:72, energy:63, payBand:2, resting:true, accessory:"Bow")
    }
    func testVersionTwoSaveMigratesStaffAndManagersAcrossLocations() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        var world=Neighborhood()
        world.coins=2345
        world.locations[0].state.staff=[legacyCat("miso"),legacyCat("mochi"),legacyCat("juniper")]
        world.locations[0].managerID="miso"
        world.locations[0].state.menu[0].name="Miso's special"
        var second=GameState()
        second.staff=["pepper","clover","pudding","fig","biscuit","maple"].map(legacyCat)
        world.locations.append(.init(id:"bookshop",state:second,managerID:"clover"))
        try JSONEncoder().encode(world).write(to:url)
        let store=GameStore(saveURL:url)
        XCTAssertNil(store.saveWarning)
        XCTAssertEqual(store.neighborhood.coins,2345)
        XCTAssertEqual(store.neighborhood.locations[0].state.staff.map(\.id),["ollie","freddie","juniper"])
        XCTAssertEqual(store.neighborhood.locations[1].state.staff.map(\.id),["eddie","echo","snips","duffy","charlie","sal"])
        XCTAssertEqual(store.neighborhood.locations.map(\.managerID),["ollie","echo"])
        XCTAssertEqual(store.game.menu[0].name,"Miso's special")
        for cat in store.neighborhood.locations.flatMap({ $0.state.staff }) {
            XCTAssertEqual(cat.skill,4); XCTAssertEqual(cat.morale,72); XCTAssertEqual(cat.energy,63)
            XCTAssertEqual(cat.role,"Manager"); XCTAssertEqual(cat.payBand,2)
            XCTAssertTrue(cat.resting); XCTAssertEqual(cat.accessory,"Bow")
        }
        XCTAssertEqual(store.game.staff[0].name,"Ollie")
        XCTAssertEqual(store.game.staff[0].color,CatStaff.candidates[0].color)
        store.save()
        let loaded=GameStore(saveURL:url)
        XCTAssertEqual(loaded.neighborhood.locations.map(\.managerID),["ollie","echo"])
        XCTAssertEqual(loaded.game.staff.count,3)
        XCTAssertEqual(loaded.game.staff[0].skill,4)
    }
    func testVersionOneSaveMigratesIdentityAndKeepsServicePaused() throws {
        let url=FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".json")
        defer { try? FileManager.default.removeItem(at:url) }
        var game=GameState()
        game.staff=[legacyCat("miso"),legacyCat("mochi")]
        game.phase = .service
        game.tick=42
        try JSONEncoder().encode(game).write(to:url)
        let store=GameStore(saveURL:url)
        XCTAssertNil(store.saveWarning)
        XCTAssertEqual(store.game.staff.map(\.id),["ollie","freddie"])
        XCTAssertTrue(store.paused)
        XCTAssertEqual(store.game.tick,42)
        XCTAssertEqual(store.game.staff[0].skill,4)
    }
    func testMixedSaveNeverDuplicatesOrDeletesAnEmployee() {
        var world=Neighborhood()
        world.locations[0].state.staff.append(legacyCat("miso"))
        world.locations[0].managerID="miso"
        world.migrateLegacyStaff()
        world.migrateLegacyStaff()
        XCTAssertEqual(world.gameStaffIDs,["ollie","freddie","miso"])
        XCTAssertEqual(world.locations[0].managerID,"miso")
    }
}

private extension Neighborhood {
    var gameStaffIDs: [String] { locations[0].state.staff.map(\.id) }
}
