#if DEBUG
import Foundation

/// Debug-only furnished rooms for screenshot evidence of the customisation catalogue.
/// Launch with `-decor-room-<name>` alongside `-ui-testing`.
enum DecorShowcase {
    struct Room {
        var floor: String
        var wall: String
        var pieces: [(String, String, String, Int, Int)]
        var furniture: [PlacedFurniture] { pieces.map { .init(furnitureID: $0.0, column: $0.3, row: $0.4, look: .init(style: $0.1, palette: $0.2)) } }
    }
    static let rooms: [String: Room] = [
        "library": .init(floor: "planks.walnut", wall: "wainscot.forest", pieces: [
            ("framed-print", "moonrise", "gold", 6, 0), ("menu-board", "letter", "walnut", 3, 0),
            ("bookshelf", "antique", "walnut", 0, 2), ("bookshelf", "messy", "cherry", 0, 4),
            ("wood-table", "farmhouse", "walnut", 3, 2), ("wood-table", "bistro", "walnut", 5, 4),
            ("armchair", "wingback", "emerald", 6, 2), ("floor-lamp", "library", "emerald", 7, 2),
            ("armchair", "velvet", "plum", 8, 3), ("table-lamp", "bankers", "emerald", 9, 2),
            ("rug", "kilim", "plum", 3, 4), ("cubby", "records", "walnut", 7, 4), ("plant-large", "palm", "cream", 9, 4)
        ]),
        "garden": .init(floor: "checker.mint", wall: "floral.cream", pieces: [
            ("bunting", "pennants", "rainbow", 6, 0), ("framed-print", "botanical", "white", 3, 0),
            ("plant-large", "olive", "sage", 0, 2), ("cloth-table", "floral", "sage", 2, 2), ("cloth-table", "gingham", "strawberry", 5, 2),
            ("cloth-table", "lace", "cream", 2, 4), ("plant-small", "fern", "speckled", 4, 3), ("round-rug", "flower", "meadow", 5, 4),
            ("plant-small", "wildflowers", "rose", 6, 4), ("wicker-chair", "peacock", "natural", 7, 2), ("floor-lamp", "lantern", "cream", 8, 2),
            ("wicker-chair", "egg", "cream", 9, 3), ("plant-large", "monstera", "basket", 9, 4)
        ]),
        "bakery": .init(floor: "checker.classic", wall: "stripes.candy", pieces: [
            ("menu-board", "doodle", "rose", 6, 0), ("wall-clock", "station", "white", 3, 0),
            ("counter", "fluted", "mint", 0, 3), ("pastry-case", "cakes", "cream", 2, 3),
            ("stone-table", "marble", "cream", 4, 2), ("stone-table", "terrazzo", "pink", 6, 2), ("stone-table", "mosaic", "butter", 4, 4),
            ("stool", "bar", "mustard", 5, 3), ("rug", "checks", "strawberry", 6, 4), ("mushroom-chair", "spotted", "scarlet", 8, 3),
            ("table-lamp", "mini-mushroom", "rose", 9, 3), ("plant-small", "cactus", "rose", 9, 2), ("plant-large", "snake", "mustard", 9, 4)
        ]),
        "modern": .init(floor: "concrete.cool", wall: "subway.white", pieces: [
            ("framed-print", "shapes", "black", 6, 0), ("noticeboard", "photos", "black", 3, 0),
            ("plant-large", "snake", "charcoal", 0, 2), ("cubby", "plants", "whitewash", 0, 4),
            ("wood-table", "bistro", "ebony", 2, 2), ("stone-table", "marble", "charcoal", 5, 2), ("stone-table", "terrazzo", "charcoal", 2, 4),
            ("stool", "bar", "ebony", 3, 3), ("round-rug", "braided", "oat", 5, 4), ("armchair", "velvet", "teal", 7, 3),
            ("floor-lamp", "globe", "amber", 8, 2), ("wood-chair", "cushioned", "birch", 6, 3), ("plant-large", "monstera", "charcoal", 9, 4)
        ]),
        "cabin": .init(floor: "planks.cherry", wall: "brick.red", pieces: [
            ("wall-clock", "cuckoo", "walnut", 6, 0), ("gallery-trio", "drawings", "oak", 3, 0),
            ("bookshelf", "stacked", "oak", 0, 2), ("plant-small", "ivy", "basket", 0, 4),
            ("wood-table", "picnic", "honey", 2, 2), ("wood-table", "farmhouse", "chestnut", 5, 2), ("wood-chair", "ladder", "honey", 3, 3),
            ("rug", "patchwork", "clay", 5, 4), ("armchair", "plaid", "rust", 7, 2), ("floor-lamp", "mushroom", "terracotta", 8, 2),
            ("mushroom-chair", "smooth", "porcini", 8, 4), ("table-lamp", "candle", "amber", 9, 4), ("plant-large", "fern", "terracotta", 9, 2)
        ])
    ]
    @MainActor static func apply(_ name: String, to store: GameStore) {
        guard let room = rooms[name] else { return }
        store.game.floorID = room.floor
        store.game.wallpaper = room.wall
        store.game.furniture = room.furniture
        store.save()
    }
}
#endif
