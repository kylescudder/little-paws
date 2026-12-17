import XCTest
@testable import AppUnderTest

@MainActor final class CreativeTests: XCTestCase {
    private let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    private var url: URL { directory.appending(path: "original.json") }

    override func setUp() async throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }
    override func tearDown() async throws {
        try FileManager.default.removeItem(at: directory)
    }

    func testLegacyContinueAndIndependentSlots() throws {
        var legacy = GameState()
        legacy.cafeName = "Apricot"
        legacy.coins = 62
        try JSONEncoder().encode(legacy).write(to: url)
        let store = GameStore(saveURL: url)
        XCTAssertTrue(store.selectSlot(.second))
        store.enterCafe()
        XCTAssertEqual(store.game.coins, 900)
        store.game.cafeName = "Berry"
        store.open()
        XCTAssertTrue(store.selectSlot(.sandbox))
        store.enterCafe()
        for _ in 0..<40 { store.buy("wood-table") }
        XCTAssertEqual(store.game.owned["wood-table"], 40)
        let restored = GameStore(saveURL: url)
        XCTAssertEqual(restored.game.cafeName, "Berry")
        XCTAssertTrue(restored.paused)
        XCTAssertTrue(restored.selectSlot(.first))
        XCTAssertEqual(restored.game.cafeName, "Apricot")
        XCTAssertEqual(restored.game.coins, 62)
        XCTAssertFalse(restored.isDecorating)
        XCTAssertTrue(restored.selectSlot(.sandbox))
        XCTAssertEqual(restored.game.owned["wood-table"], 40)
    }

    func testRestoresOnlyFromValidBackupAndKeepsUnreadableData() throws {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        store.game.cafeName = "Daisy"
        store.save()
        store.save()
        let bad = Data("broken".utf8)
        try bad.write(to: url)
        XCTAssertFalse(store.save())
        let recovered = GameStore(saveURL: url)
        XCTAssertNotNil(recovered.saveWarning)
        XCTAssertTrue(recovered.selectSlot(.first, restore: true))
        XCTAssertEqual(recovered.game.cafeName, "Daisy")
        XCTAssertFalse(recovered.selectSlot(.first, restore: true))
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
            .contains { try Data(contentsOf: $0) == bad })
        try FileManager.default.removeItem(at: url)
        XCTAssertNotNil(GameStore(saveURL: url).saveWarning)
        XCTAssertTrue(GameStore(saveURL: url).selectSlot(.first, restore: true))
    }

    func testLayoutPurchaseUndoAndRedoKeepOwnershipAndSpending() throws {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        let original = CafeDesign(store.game)
        let nook = LayoutPreset.reading.design
        XCTAssertEqual(try store.game.layoutCost(nook), 85, "An armchair and a bookshelf")
        XCTAssertEqual(store.game.missingPieces(nook), ["armchair": 1, "bookshelf": 1])
        store.applyLayout(nook, approvedCost: 0)
        XCTAssertEqual(CafeDesign(store.game), original, "A price the player never saw is refused")
        XCTAssertNotNil(store.message)
        store.applyLayout(nook, approvedCost: 85)
        XCTAssertEqual(store.game.readingNooks.count, 1)
        XCTAssertEqual(store.game.floorID, "planks.walnut")
        XCTAssertEqual(store.game.exterior?.sign, .hanging)
        store.undoDesign()
        XCTAssertEqual(CafeDesign(store.game), original)
        XCTAssertEqual(store.game.owned["armchair"], 1, "Undo puts bought pieces in storage")
        XCTAssertEqual(store.game.coins, 815, "Undo never refunds or charges")
        XCTAssertEqual(store.game.report.investments, 85)
        store.redoDesign()
        XCTAssertEqual(store.game.readingNooks.count, 1)
        XCTAssertEqual(store.game.owned["armchair"], 0)
        XCTAssertEqual(store.game.coins, 815)
        store.undoDesign()
        store.perform { $0.expand(.init(x: 1, y: -1)) }
        XCTAssertFalse(store.canRedo, "Building work starts a fresh history")
        XCTAssertFalse(store.canUndo)
        XCTAssertThrowsError(try store.game.layoutCost(original), "The menu board's wall moved back")
        let reloaded = GameStore(saveURL: url)
        XCTAssertEqual(reloaded.game.owned["armchair"], 1)
        XCTAssertFalse(reloaded.canUndo, "History is not saved")
    }

    func testEveryKindOfDecoratingCanBeUndoneOnlyBeforeOpening() {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        store.buy("plant-small")
        store.place(column: 6, row: 3)
        store.stopDecorating()
        store.game.setWall("stripes.candy"); store.save()
        store.finishExterior { $0.facade = .sage }
        store.perform { $0.signColor = "C46A4F"; return nil }
        XCTAssertEqual(store.designHistory.past.count, 4)
        store.undoDesign(); store.undoDesign(); store.undoDesign()
        XCTAssertEqual(store.game.wall.id, "pinstripe.buttermilk")
        XCTAssertEqual(store.game.furniture.count, 9)
        store.undoDesign()
        XCTAssertEqual(store.game.furniture.count, 8)
        XCTAssertEqual(store.game.owned["plant-small"], 1)
        XCTAssertEqual(store.designHistory.future.count, 4)
        store.redoDesign()
        XCTAssertEqual(store.game.furniture.count, 9)
        store.game.setFloor("checker.sage"); store.save()
        XCTAssertFalse(store.canRedo, "A new change clears the redo steps")
        store.open()
        XCTAssertFalse(store.canUndo)
        store.undoDesign()
        XCTAssertEqual(store.game.floorID, "checker.sage")
    }

    func testPatioUsesStoredPiecesAndFinishesAreFree() {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        let seats = store.game.seats
        store.finishExterior { $0.awning = .scalloped; $0.leftBed = .roses; $0.paving = .slate }
        XCTAssertEqual(store.game.coins, 900, "Outside finishes are free")
        store.placeOutside("plant-small", spot: 0)
        XCTAssertNotNil(store.message, "Nothing stored to set outside")
        store.message = nil
        store.buy("wood-table")
        store.stopDecorating()
        store.placeOutside("wood-table", spot: 1)
        XCTAssertEqual(store.game.owned["wood-table"], 0)
        XCTAssertEqual(store.game.patioSeats, 2)
        XCTAssertEqual(store.game.seats, seats, "Patio seats are for outdoor dining, not the room")
        store.buy("framed-print")
        store.stopDecorating()
        XCTAssertNotNil(store.game.placeOutside("framed-print", spot: 2))
        store.buy("plant-small")
        store.stopDecorating()
        XCTAssertNotNil(store.game.placeOutside("plant-small", spot: 1), "One piece per spot")
        XCTAssertNotNil(store.game.placeOutside("plant-small", spot: 6))
        store.placeOutside("plant-small", spot: 5)
        XCTAssertEqual(store.game.exterior?.patio.count, 2)
        store.storeOutside(spot: 1)
        XCTAssertEqual(store.game.owned["wood-table"], 1)
        let reloaded = GameStore(saveURL: url)
        XCTAssertEqual(reloaded.game.exterior?.awning, .scalloped)
        XCTAssertEqual(reloaded.game.exterior?.leftBed, .roses)
        XCTAssertEqual(reloaded.game.exterior?.piece(at: 5)?.furnitureID, "plant-small")
        reloaded.enterCafe()
        reloaded.open()
        reloaded.finishExterior { $0.facade = .berry }
        XCTAssertEqual(reloaded.game.exteriorOrDefault.facade, .walnut, "The outside waits until before opening")
    }

    func testSavedLayoutsGuardNamesAndPresetsPriceMissingPieces() throws {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        XCTAssertTrue(store.saveLayout("  Morning  "))
        XCTAssertFalse(store.saveLayout("morning"), "An existing name needs confirmation")
        store.game.setFloor("checker.sage"); store.save()
        XCTAssertTrue(store.saveLayout("MORNING", replacing: true))
        XCTAssertEqual(store.creative.layouts.map(\.name), ["Morning"])
        XCTAssertEqual(store.creative.layouts[0].design.floor, "checker.sage")
        let garden = LayoutPreset.garden.design
        XCTAssertEqual(store.game.missingPieces(garden), ["wood-table": 1, "plant-large": 1, "plant-small": 1, "wood-chair": 1])
        XCTAssertEqual(try store.game.layoutCost(garden), 65 + 32 + 18 + 25)
        XCTAssertEqual(try store.game.layoutCost(LayoutPreset.bakery.design), 0)
        store.applyLayout(garden, approvedCost: 140)
        XCTAssertEqual(store.game.patioSeats, 2)
        XCTAssertEqual(store.game.coins, 760)
        store.applyLayout(store.creative.layouts[0].design, approvedCost: 0)
        XCTAssertEqual(store.game.exterior?.patio.count, 0)
        XCTAssertEqual(store.game.owned["wood-chair"], 1, "Pieces from the old layout are stored, not sold")
        store.deleteLayout(store.creative.layouts[0].id)
        XCTAssertTrue(GameStore(saveURL: url).creative.layouts.isEmpty)
        var poor = store.game
        poor.coins = 10
        XCTAssertThrowsError(try poor.layoutCost(LayoutPreset.reading.design))
    }

    func testFavouritesBelongToTheirSave() {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        let look = FurnitureLook(style: "wingback", palette: "emerald")
        store.toggleFavourite("armchair", look: look)
        store.toggleFavourite("armchair", look: FurnitureLook(style: "made-up", palette: "emerald"))
        XCTAssertTrue(store.isFavourite("armchair", look: look))
        XCTAssertEqual(store.creative.favourites.count, 2)
        store.toggleFavourite("armchair", look: look)
        XCTAssertEqual(store.creative.favourites.count, 1)
        XCTAssertTrue(store.selectSlot(.second))
        XCTAssertTrue(store.creative.favourites.isEmpty)
        XCTAssertTrue(store.selectSlot(.first))
        XCTAssertEqual(store.creative.favourites.first?.look.style, Furniture.find("armchair").styles[0].id)
    }

    func testPhotosAndDayMemoriesStayInTheirSlotAlbum() throws {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        let before = store.neighborhood.tick
        XCTAssertTrue(store.takePhoto(outside: false, camera: CafeCamera(), size: CGSize(width: 320, height: 180), caption: true))
        XCTAssertTrue(store.takePhoto(outside: true, camera: CafeCamera(), size: CGSize(width: 320, height: 180), caption: false))
        XCTAssertEqual(store.neighborhood.tick, before, "Photos never move the clock")
        XCTAssertEqual(store.photoCount, 2)
        let first = try XCTUnwrap(store.creative.album.first)
        let image = try XCTUnwrap(store.album.image(first.id))
        XCTAssertEqual(image.size.width * image.scale, 640, accuracy: 1)
        store.open()
        for _ in 0..<GameState.dayLength + 5 { store.tick() }
        XCTAssertEqual(store.game.phase, .review)
        let memories = store.creative.album.filter { $0.kind == .day }
        XCTAssertEqual(memories.count, 1)
        XCTAssertTrue(memories[0].caption.hasPrefix("Day 1 at Little Paws:"))
        store.recordDayMemory()
        XCTAssertEqual(store.creative.album.filter { $0.kind == .day }.count, 1, "One memory a day")
        XCTAssertNotNil(store.album.image(memories[0].id))

        let relaunched = GameStore(saveURL: url)
        XCTAssertEqual(relaunched.photoCount, 3)
        XCTAssertTrue(relaunched.selectSlot(.sandbox))
        relaunched.enterCafe()
        XCTAssertEqual(relaunched.photoCount, 0)
        relaunched.takePhoto(outside: false, camera: CafeCamera(), size: CGSize(width: 200, height: 100), caption: false)
        XCTAssertTrue(relaunched.selectSlot(.first))
        XCTAssertEqual(relaunched.photoCount, 3)
        relaunched.deleteMemory(first.id)
        XCTAssertNil(relaunched.album.image(first.id))
        XCTAssertEqual(relaunched.photoCount, 2)
        // A picture missing from disk leaves a placeholder rather than breaking the save.
        relaunched.album.delete(relaunched.creative.album[0].id)
        XCTAssertNil(GameStore(saveURL: url).saveWarning)
    }

    func testSandboxNeverChangesContinueAndStartOverAsksForOneSlot() {
        let store = GameStore(saveURL: url)
        store.enterCafe()
        store.game.cafeName = "Apricot"
        store.save()
        XCTAssertTrue(store.selectSlot(.sandbox))
        store.enterCafe()
        XCTAssertNil(store.neighborhood.firstDayGuide, "No tutorial in the sandbox")
        store.perform { $0.expand(.init(x: 5, y: 0)) }
        XCTAssertEqual(store.game.coins, store.creativePurse)
        XCTAssertEqual(store.game.expansionCount, 1)
        store.leaveSandbox()
        XCTAssertEqual(store.slot, .first)
        XCTAssertEqual(store.game.cafeName, "Apricot")
        XCTAssertEqual(GameStore(saveURL: url).slot, .first)

        XCTAssertTrue(store.selectSlot(.second))
        store.enterCafe()
        store.game.cafeName = "Berry"
        store.takePhoto(outside: true, camera: CafeCamera(), size: CGSize(width: 100, height: 60), caption: false)
        let photo = store.creative.album[0].id
        XCTAssertTrue(store.startOver(.second))
        XCTAssertEqual(store.game.cafeName, "Little Paws")
        XCTAssertFalse(store.hasStarted)
        XCTAssertNil(store.album.image(photo))
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.library.replaced(.second).path), "The replaced café is set aside")
        XCTAssertTrue(store.selectSlot(.first))
        XCTAssertEqual(store.game.cafeName, "Apricot")
        XCTAssertTrue(store.selectSlot(.sandbox))
        XCTAssertEqual(store.game.expansionCount, 1)
    }

    func testDamagedOutsideIsRejectedAndOlderSavesLookTheSame() throws {
        var world = Neighborhood()
        var outside = CafeExterior()
        outside.patio = [PlacedFurniture(furnitureID: "plant-small", column: 9, row: 0)]
        world.locations[0].state.exterior = outside
        try JSONEncoder().encode(world).write(to: url)
        let store = GameStore(saveURL: url)
        XCTAssertNotNil(store.saveWarning)
        XCTAssertFalse(store.save(), "An unreadable save is never overwritten")

        var older = Neighborhood()
        older.locations[0].state.cafeName = "Oak"
        let data = try JSONEncoder().encode(older)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("exterior"))
        try data.write(to: url)
        let loaded = GameStore(saveURL: url)
        XCTAssertNil(loaded.saveWarning)
        XCTAssertNil(loaded.game.exterior, "Cafés that never chose an outside keep the original look")
        XCTAssertEqual(CafeDesign(loaded.game).exterior, CafeExterior())
        // Unknown future keys in the outside are ignored, and missing ones take defaults.
        let partial = try JSONDecoder().decode(CafeExterior.self, from: Data(#"{"facade":"sage","future":1}"#.utf8))
        XCTAssertEqual(partial.facade, .sage)
        XCTAssertEqual(partial.paving, .brick)
    }
}
