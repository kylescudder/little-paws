import SwiftUI
import XCTest
@testable import AppUnderTest

final class DecorCatalogueTests: XCTestCase {
    func testEveryPieceOffersSeveralStylesAndColourways() {
        for item in Furniture.all {
            XCTAssertGreaterThanOrEqual(item.styles.count, 3, item.id)
            XCTAssertGreaterThanOrEqual(item.palettes.count, 5, item.id)
            XCTAssertEqual(Set(item.styles.map(\.id)).count, item.styles.count, "\(item.id) style ids")
            XCTAssertEqual(Set(item.palettes.map(\.id)).count, item.palettes.count, "\(item.id) palette ids")
        }
        XCTAssertGreaterThanOrEqual(Furniture.all.reduce(0) { $0 + $1.looks }, 1000)
    }
    func testRequestedVarietyIsRepresented() {
        let bookshelf = Furniture.find("bookshelf")
        XCTAssertTrue(Set(bookshelf.styles.map(\.id)).isSuperset(of: ["very-neat", "neat", "messy"]))
        XCTAssertTrue(bookshelf.palettes.contains { $0.id == "walnut" } && bookshelf.palettes.contains { $0.id == "cherry" })
        // Small and large potted plants share the same leaves, and pots come in many colours.
        XCTAssertEqual(Furniture.find("plant-small").styles, Furniture.find("plant-large").styles)
        XCTAssertGreaterThanOrEqual(Furniture.find("plant-small").styles.count, 6)
        let floors = Set(FloorStyle.all.map(\.id))
        XCTAssertTrue(floors.isSuperset(of: ["planks", "checker", "concrete", "parquet", "terrazzo"]))
        XCTAssertGreaterThanOrEqual(FloorStyle.all.first { $0.id == "planks" }!.palettes.count, 6, "Several wood types")
        XCTAssertGreaterThanOrEqual(FloorStyle.all.first { $0.id == "checker" }!.palettes.count, 6, "Several checker combinations")
        let walls = Set(WallStyle.all.map(\.id))
        XCTAssertTrue(walls.isSuperset(of: ["paint", "pinstripe", "floral", "gingham", "panelling", "brick"]))
        XCTAssertGreaterThanOrEqual(WallStyle.all.first { $0.id == "paint" }!.palettes.count, 10)
        for pattern in FloorStyle.all + WallStyle.all {
            XCTAssertGreaterThanOrEqual(pattern.palettes.count, 4, pattern.id)
            XCTAssertEqual(Set(pattern.palettes.map(\.id)).count, pattern.palettes.count, pattern.id)
        }
    }
    func testEveryOriginalPieceMapsToARealLook() {
        XCTAssertEqual(LegacyDecor.furniture.count, 47)
        for (id, mapping) in LegacyDecor.furniture {
            let item = Furniture.find(id)
            XCTAssertEqual(item.id, mapping.piece, id)
            XCTAssertEqual(item.validLook(style: mapping.style, palette: mapping.palette), .init(style: mapping.style, palette: mapping.palette), id)
        }
        XCTAssertEqual(Set(LegacyDecor.furniture.filter { Furniture.find($0.key).isComfy }.keys), ["Chairs-1", "Chairs-3", "Chairs-4"])
    }
    func testFinishesResolveLegacyNamesAndRejectUnknownColours() {
        XCTAssertEqual(FloorStyle.resolve("oak").id, "planks.honey")
        XCTAssertEqual(FloorStyle.resolve("blue").id, "checker.blue")
        XCTAssertEqual(WallStyle.resolve("Blue mist").id, "pinstripe.blue")
        XCTAssertEqual(FloorStyle.resolve("concrete.charcoal").id, "concrete.charcoal")
        XCTAssertEqual(FloorStyle.resolve("concrete.nonsense").id, "concrete.warm")
        var game = GameState()
        game.setWall("brick.whitewash")
        XCTAssertEqual(game.wallpaper, "brick.whitewash")
        game.setFloor("nothing.at.all")
        XCTAssertEqual(game.floorID, FloorStyle.all[0].id + "." + FloorStyle.all[0].palettes[0].id)
    }
}

final class DecorCustomisationTests: XCTestCase {
    func testPlacedPieceKeepsItsChosenLookThroughSaving() throws {
        var game = GameState()
        XCTAssertNil(game.buy("bookshelf"))
        XCTAssertNil(game.place("bookshelf", look: .init(style: "messy", palette: "cherry"), column: 0, row: 3))
        let restored = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        let shelf = try XCTUnwrap(restored.furniture.last)
        XCTAssertEqual(shelf.furnitureID, "bookshelf")
        XCTAssertEqual(shelf.look, .init(style: "messy", palette: "cherry"))
    }
    func testUnknownLooksFallBackToThePiecesOwnOptions() {
        var game = GameState()
        game.owned["armchair"] = 1
        XCTAssertNil(game.place("armchair", look: .init(style: "bucket", palette: "walnut"), column: 7, row: 3))
        XCTAssertEqual(game.furniture.last?.look, Furniture.find("armchair").defaultLook)
    }
    func testRestylingIsFreeKeepsPositionAndWaitsForPreparation() throws {
        var game = GameState()
        let table = try XCTUnwrap(game.furniture.first { $0.furnitureID == "wood-table" })
        let coins = game.coins
        XCTAssertNil(game.restyle(table.id, look: .init(style: "picnic", palette: "cherry")))
        let changed = try XCTUnwrap(game.furniture.first { $0.id == table.id })
        XCTAssertEqual(changed.look, .init(style: "picnic", palette: "cherry"))
        XCTAssertEqual(changed.column, table.column)
        XCTAssertEqual(changed.row, table.row)
        XCTAssertEqual(game.coins, coins)
        XCTAssertEqual(game.seats, GameState().seats, "Restyling never changes seating")
        XCTAssertNotNil(game.restyle("missing", look: changed.look))
        XCTAssertNil(game.open())
        XCTAssertNotNil(game.restyle(table.id, look: .init(style: "bistro", palette: "oak")))
        XCTAssertEqual(game.furniture.first { $0.id == table.id }?.look.style, "picnic")
    }
    func testStoringAndPlacingAgainUsesTheNewLook() {
        var game = GameState()
        let lamp = game.furniture.first { $0.furnitureID == "floor-lamp" }!
        game.storeFurniture(lamp.id)
        XCTAssertEqual(game.owned["floor-lamp"], 1)
        XCTAssertNil(game.place("floor-lamp", look: .init(style: "star", palette: "plum"), column: lamp.column, row: lamp.row))
        XCTAssertEqual(game.furniture.last?.look, .init(style: "star", palette: "plum"))
        XCTAssertEqual(game.readingNooks.count, 0)
    }
    func testMigrationRewritesOriginalPiecesOnceAndKeepsCounts() {
        var game = GameState()
        game.furniture = [.init(furnitureID: "Chairs-1", column: 7, row: 2), .init(furnitureID: "Lamps-2", column: 8, row: 2), .init(furnitureID: "bookshelf", column: 0, row: 3, look: .init(style: "rainbow", palette: "mint"))]
        game.owned = ["Plants-1": 2, "Plants-3": 1, "Rugs-0": 0, "stool": 1]
        game.floorID = "walnut"
        game.wallpaper = "Rose linen"
        XCTAssertEqual(game.readingNooks.count, 1, "Original saves already make nooks before migrating")
        game.migrateLegacyDecor()
        let once = game
        game.migrateLegacyDecor()
        for state in [once, game] {
            XCTAssertEqual(state.furniture.map(\.furnitureID), ["armchair", "floor-lamp", "bookshelf"])
            XCTAssertEqual(state.furniture.map(\.look), [.init(style: "velvet", palette: "rose"), .init(style: "library", palette: "sage"), .init(style: "rainbow", palette: "mint")])
            XCTAssertEqual(state.owned, ["plant-small": 3, "stool": 1])
            XCTAssertEqual(state.floorID, "planks.walnut")
            XCTAssertEqual(state.wallpaper, "pinstripe.rose")
            XCTAssertEqual(state.readingNooks.count, 1)
        }
    }
    func testNewCafesArriveDressedInTheirOwnStyle() {
        var world = Neighborhood()
        world.coins = 4000
        world.locations[0].state.reputation = 80
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.expand("garden"))
        for cafe in world.locations.dropFirst() {
            for piece in cafe.state.furniture { XCTAssertTrue(Furniture.exists(piece.furnitureID), piece.furnitureID); XCTAssertNotNil(piece.style) }
            XCTAssertEqual(cafe.state.floor.id, cafe.state.floorID)
            XCTAssertEqual(cafe.state.wall.id, cafe.state.wallpaper)
        }
        XCTAssertTrue(world.locations[1].state.furniture.contains { $0.furnitureID == "bookshelf" })
    }
}

@MainActor final class DecorStoreTests: XCTestCase {
    private func store() -> (GameStore, URL) {
        let url = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString + ".json")
        return (GameStore(saveURL: url), url)
    }
    func testChosenLookIsUsedWhenBuyingAndPlacing() {
        let (store, url) = store()
        defer { try? FileManager.default.removeItem(at: url) }
        store.choose(.init(style: "snake", palette: "speckled"), for: "plant-large")
        store.buy("plant-large")
        XCTAssertEqual(store.selectedFurniture, "plant-large")
        store.place(column: 0, row: 4)
        XCTAssertEqual(store.game.furniture.last?.look, .init(style: "snake", palette: "speckled"))
        XCTAssertNil(store.selectedFurniture)
    }
    func testRestyleModeTargetsTheTappedPiece() {
        let (store, url) = store()
        defer { try? FileManager.default.removeItem(at: url) }
        store.startRestyling()
        XCTAssertTrue(store.isDecorating)
        store.place(column: 5, row: 4)
        XCTAssertEqual(store.restyleTargetPiece?.furnitureID, "stone-table")
        store.restyle(.init(style: "marble", palette: "charcoal"))
        XCTAssertEqual(store.restyleTargetPiece?.look, .init(style: "marble", palette: "charcoal"))
        XCTAssertEqual(store.look(for: "stone-table"), .init(style: "marble", palette: "charcoal"))
        store.place(column: 9, row: 3)
        XCTAssertEqual(store.restyleTargetPiece?.furnitureID, "stone-table", "Tapping an empty tile keeps the current piece")
        let reloaded = GameStore(saveURL: url)
        XCTAssertTrue(reloaded.game.furniture.contains { $0.furnitureID == "stone-table" && $0.look.style == "marble" })
        store.stopDecorating()
        XCTAssertFalse(store.isDecorating)
        XCTAssertNil(store.restyleTarget)
    }
    /// Draws every style and colourway, plus every floor and wall, so a bad pixel range traps here.
    func testEveryLookAndFinishRenders() {
        for item in Furniture.all {
            for style in item.styles { for palette in item.palettes {
                let renderer = ImageRenderer(content: FurniturePortrait(item: item, look: .init(style: style.id, palette: palette.id)).frame(width: 60, height: 62))
                XCTAssertNotNil(renderer.cgImage, "\(item.id) \(style.id) \(palette.id)")
            } }
        }
        for pattern in FloorStyle.all { for palette in pattern.palettes {
            XCTAssertNotNil(ImageRenderer(content: SurfaceSwatch(kind: .floor, finish: .init(pattern: pattern, palette: palette)).frame(width: 88, height: 62)).cgImage)
        } }
        for pattern in WallStyle.all { for palette in pattern.palettes {
            XCTAssertNotNil(ImageRenderer(content: SurfaceSwatch(kind: .wall, finish: .init(pattern: pattern, palette: palette)).frame(width: 66, height: 54)).cgImage)
        } }
    }
}
