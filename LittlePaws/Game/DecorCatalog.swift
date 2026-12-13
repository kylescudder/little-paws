import Foundation

// The decoration catalogue. Each piece comes in a set of styles (shape, pattern, what fills it)
// and a set of colourways that make sense for that particular thing. Floors and walls work the
// same way: a pattern, then a colourway. Hex colours are authored for the pixel painter.

enum DecorCategory: String, CaseIterable, Codable, Sendable {
    case shelves = "Shelves", tables = "Tables", chairs = "Chairs", lamps = "Lamps", plants = "Plants", art = "Wall art", counters = "Counters", rugs = "Rugs", boards = "Menu boards", activities = "Activities"
}
struct DecorStyle: Identifiable, Hashable, Sendable {
    var id: String
    var name: String
}
/// A named colourway. `colors[0]` is the main colour; any further colours are accents.
struct DecorPalette: Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var colors: [String]
    init(_ id: String, _ name: String, _ colors: String...) { self.id = id; self.name = name; self.colors = colors }
    var main: String { colors[0] }
    func color(_ index: Int) -> String { colors[min(index, colors.count - 1)] }
}
struct Furniture: Identifiable, Sendable {
    var id: String
    var name: String
    var category: DecorCategory
    var price: Int
    var seats = 0
    /// Deep, soft chairs a reader will happily sink into for an afternoon.
    var isComfy = false
    var styleLabel: String
    var styles: [DecorStyle]
    var paletteLabel: String
    var palettes: [DecorPalette]
    var looks: Int { styles.count * palettes.count }
    func style(_ id: String?) -> DecorStyle { styles.first { $0.id == id } ?? styles[0] }
    func palette(_ id: String?) -> DecorPalette { palettes.first { $0.id == id } ?? palettes[0] }
    var defaultLook: FurnitureLook { .init(style: styles[0].id, palette: palettes[0].id) }
    /// Keeps a requested look only when this piece actually offers it.
    func validLook(style: String?, palette: String?) -> FurnitureLook { .init(style: self.style(style).id, palette: self.palette(palette).id) }

    static func find(_ id: String) -> Furniture {
        all.first { $0.id == id } ?? LegacyDecor.furniture[id].flatMap { legacy in all.first { $0.id == legacy.piece } } ?? all[0]
    }
    static func exists(_ id: String) -> Bool { all.contains { $0.id == id } }
}
struct FurnitureLook: Codable, Hashable, Sendable {
    var style: String
    var palette: String
}

// MARK: Shared colourways

enum DecorPalettes {
    static let woods: [DecorPalette] = [
        .init("oak", "Oak", "C59A5E"), .init("honey", "Honey oak", "B97A42"), .init("chestnut", "Chestnut", "AE7D4D"),
        .init("walnut", "Walnut", "775345"), .init("cherry", "Cherry", "9C5A45"), .init("birch", "Birch", "DDC49A"),
        .init("ebony", "Ebony", "4E3B33"), .init("whitewash", "Whitewashed", "E6DCC8")
    ]
    static let paints: [DecorPalette] = [
        .init("sage", "Painted sage", "90A07F"), .init("cream", "Painted cream", "E9DCC0"), .init("rose", "Painted rose", "C9958F"),
        .init("navy", "Painted navy", "5D6C82"), .init("mint", "Painted mint", "8BAC96"), .init("mustard", "Painted mustard", "D2A54B"),
        .init("lilac", "Painted lilac", "A895B4"), .init("terracotta", "Painted terracotta", "C0704F")
    ]
    static let woodsAndPaints = woods + paints
    static let fabrics: [DecorPalette] = [
        .init("rose", "Dusky rose", "B78591"), .init("emerald", "Emerald", "4F7D62"), .init("mustard", "Mustard", "D2A54B"),
        .init("navy", "Midnight", "4F5D7A"), .init("plum", "Plum", "7E5470"), .init("oat", "Oatmeal", "D6C3A0"),
        .init("rust", "Rust", "B5653F"), .init("teal", "Teal", "4E8A8A"), .init("blush", "Blush", "E2B4AE"), .init("forest", "Forest", "556B4A")
    ]
    static let shades: [DecorPalette] = [
        .init("terracotta", "Terracotta", "D27B49"), .init("cream", "Cream", "E9CE8C"), .init("sage", "Sage", "77936E"),
        .init("rose", "Rose", "C795AF"), .init("amber", "Amber", "DAAB59"), .init("butter", "Butter", "E8CF87"),
        .init("blue", "Cornflower", "8AAFC4"), .init("plum", "Plum", "8F6A93"), .init("emerald", "Emerald", "4F7D62")
    ]
    static let pots: [DecorPalette] = [
        .init("terracotta", "Terracotta", "BB825B"), .init("cream", "Cream glaze", "E9E0CC"), .init("sage", "Sage glaze", "8FA382"),
        .init("blue", "Blue glaze", "6E8FAE"), .init("rose", "Rose glaze", "D39C9A"), .init("charcoal", "Charcoal", "4A4644"),
        .init("basket", "Woven basket", "C5A06A"), .init("speckled", "Speckled stoneware", "E3D8C4"), .init("mustard", "Mustard glaze", "D2A54B")
    ]
    static let frames: [DecorPalette] = [
        .init("oak", "Oak frame", "C59A5E"), .init("walnut", "Walnut frame", "6E4B3B"), .init("gold", "Gold frame", "C9A04E"),
        .init("black", "Black frame", "3A3533"), .init("white", "White frame", "EDE6D8"), .init("sage", "Sage frame", "7F906E"),
        .init("rose", "Rose frame", "C08A86")
    ]
    /// Rugs: main colour, ground, accent.
    static let rugs: [DecorPalette] = [
        .init("clay", "Clay", "B88474", "D8BA91", "8E5E52"), .init("meadow", "Meadow", "9CA67D", "D8BA91", "C58D9C"),
        .init("strawberry", "Strawberry", "CD8C8B", "D8BA91", "8FA374"), .init("oat", "Woven oat", "CCB184", "D8BA91", "9C8460"),
        .init("night", "Night garden", "9095AB", "D8BA91", "E2C07A"), .init("ocean", "Ocean", "6F95A8", "E7E1CF", "3F5E70"),
        .init("sunset", "Sunset", "D98A5A", "F2D7A6", "A8584A"), .init("plum", "Plum & gold", "8C6482", "E6D4C8", "C9A04E"),
        .init("forest", "Forest", "5F7A55", "E5DAC0", "B5653F")
    ]
}

// MARK: The catalogue

extension Furniture {
    private static func styles(_ pairs: [(String, String)]) -> [DecorStyle] { pairs.map { DecorStyle(id: $0.0, name: $0.1) } }
    private static let leaves = styles([
        ("monstera", "Monstera"), ("fern", "Fern"), ("olive", "Olive tree"), ("wildflowers", "Wildflowers"),
        ("ivy", "Trailing ivy"), ("cactus", "Cactus"), ("snake", "Snake plant"), ("palm", "Parlour palm")
    ])
    static let all: [Furniture] = [
        // Shelves
        .init(id: "bookshelf", name: "Bookshelf", category: .shelves, price: 40, styleLabel: "Books", styles: styles([
            ("very-neat", "Very neat"), ("neat", "Neat"), ("messy", "Slightly messy"), ("stacked", "Stacked & leaning"),
            ("rainbow", "Rainbow sorted"), ("trinkets", "Books & trinkets"), ("antique", "Leather-bound")
        ]), paletteLabel: "Wood", palettes: DecorPalettes.woodsAndPaints),
        .init(id: "cubby", name: "Cubby shelf", category: .shelves, price: 35, styleLabel: "Filled with", styles: styles([
            ("jars", "Jars & tins"), ("plants", "Little plants"), ("records", "Records"), ("teacups", "Teacups"), ("yarn", "Yarn balls")
        ]), paletteLabel: "Wood", palettes: DecorPalettes.woodsAndPaints),
        // Tables
        .init(id: "wood-table", name: "Wooden table", category: .tables, price: 65, seats: 2, styleLabel: "Shape", styles: styles([
            ("bistro", "Bistro"), ("farmhouse", "Farmhouse"), ("picnic", "Picnic bench")
        ]), paletteLabel: "Wood", palettes: DecorPalettes.woodsAndPaints),
        .init(id: "stone-table", name: "Stone-top table", category: .tables, price: 75, seats: 2, styleLabel: "Stone", styles: styles([
            ("terrazzo", "Terrazzo"), ("marble", "Marble"), ("mosaic", "Mosaic tile")
        ]), paletteLabel: "Colour", palettes: [
            .init("pink", "Pink", "D99F9A", "F0D2BE", "B47878"), .init("cream", "Cloud white", "E9DCC0", "FFF0D5", "C9B79A"),
            .init("sage", "Sage", "A9B89A", "E6EAD6", "6F8060"), .init("charcoal", "Charcoal", "5D5A58", "B8B2A8", "8A847C"),
            .init("blue", "Powder blue", "9DB3C2", "E8EEF0", "5E7C92"), .init("butter", "Butter", "E7CF8A", "FFF3CC", "C9A25A")
        ]),
        .init(id: "cloth-table", name: "Tablecloth table", category: .tables, price: 70, seats: 2, styleLabel: "Cloth", styles: styles([
            ("plain", "Plain linen"), ("gingham", "Gingham"), ("floral", "Little flowers"), ("lace", "Lace edge"), ("stripe", "Ticking stripe")
        ]), paletteLabel: "Colour", palettes: [
            .init("cream", "Cream", "EFE3C8", "B9A27C"), .init("strawberry", "Strawberry", "C46C5E", "F6E6D2"),
            .init("cornflower", "Cornflower", "7E9CC8", "F3EEE3"), .init("sage", "Sage", "9CAF88", "F3EEE3"),
            .init("mustard", "Mustard", "D7AE50", "FFF3D6"), .init("lilac", "Lilac", "B9A3C9", "F7F0F6")
        ]),
        // Chairs
        .init(id: "wood-chair", name: "Wooden chair", category: .chairs, price: 25, styleLabel: "Back", styles: styles([
            ("spindle", "Spindle"), ("ladder", "Ladder-back"), ("cushioned", "Cushioned")
        ]), paletteLabel: "Wood", palettes: DecorPalettes.woodsAndPaints),
        .init(id: "stool", name: "Stool", category: .chairs, price: 20, styleLabel: "Shape", styles: styles([
            ("round", "Round top"), ("saddle", "Saddle seat"), ("bar", "Tall bar stool")
        ]), paletteLabel: "Finish", palettes: [DecorPalettes.paints[4]] + DecorPalettes.woods.prefix(5) + DecorPalettes.paints.filter { $0.id != "mint" }),
        .init(id: "armchair", name: "Armchair", category: .chairs, price: 45, isComfy: true, styleLabel: "Upholstery", styles: styles([
            ("velvet", "Tufted velvet"), ("wingback", "Wingback"), ("plaid", "Tartan"), ("floral", "Chintz floral")
        ]), paletteLabel: "Fabric", palettes: DecorPalettes.fabrics),
        .init(id: "wicker-chair", name: "Wicker chair", category: .chairs, price: 40, isComfy: true, styleLabel: "Weave", styles: styles([
            ("bucket", "Bucket"), ("peacock", "Peacock"), ("egg", "Egg")
        ]), paletteLabel: "Cane & cushion", palettes: [
            .init("natural", "Natural & sage", "CDAE71", "9CAF88"), .init("honey", "Honey & rose", "B98A4F", "D9A0A0"),
            .init("white", "White & cornflower", "E9E0CC", "8FA9C4"), .init("dark", "Dark cane & mustard", "7A5B3E", "D2A54B"),
            .init("cream", "Natural & cream", "CDAE71", "EFE3C8"), .init("plum", "White & plum", "E9E0CC", "8C6482")
        ]),
        .init(id: "mushroom-chair", name: "Mushroom chair", category: .chairs, price: 45, isComfy: true, styleLabel: "Cap", styles: styles([
            ("spotted", "Spotted toadstool"), ("smooth", "Smooth cap"), ("frilled", "Frilly gills")
        ]), paletteLabel: "Cap colour", palettes: [
            .init("toadstool", "Toadstool", "C87860", "F3E6CC"), .init("scarlet", "Scarlet", "C2493F", "FFF3DD"),
            .init("porcini", "Porcini", "9A6A4A", "E6CFA8"), .init("lilac", "Lilac", "A98DBE", "F3E6F3"),
            .init("butter", "Butter", "E4C26A", "FFF5D6"), .init("bluebell", "Bluebell", "6F95B8", "EAF2F6")
        ]),
        // Lamps
        .init(id: "floor-lamp", name: "Floor lamp", category: .lamps, price: 25, styleLabel: "Shade", styles: styles([
            ("mushroom", "Mushroom"), ("lantern", "Paper lantern"), ("library", "Library"), ("tulip", "Tulip"), ("globe", "Glass globe"), ("star", "Star")
        ]), paletteLabel: "Shade colour", palettes: DecorPalettes.shades),
        .init(id: "table-lamp", name: "Side-table lamp", category: .lamps, price: 30, styleLabel: "Lamp", styles: styles([
            ("bankers", "Banker's"), ("candle", "Candlestick"), ("dome", "Dome"), ("mini-mushroom", "Mini mushroom")
        ]), paletteLabel: "Shade colour", palettes: DecorPalettes.shades),
        // Plants
        .init(id: "plant-small", name: "Small potted plant", category: .plants, price: 18, styleLabel: "Leaves", styles: leaves, paletteLabel: "Pot", palettes: DecorPalettes.pots),
        .init(id: "plant-large", name: "Large potted plant", category: .plants, price: 32, styleLabel: "Leaves", styles: leaves, paletteLabel: "Pot", palettes: DecorPalettes.pots),
        // Wall art
        .init(id: "framed-print", name: "Framed print", category: .art, price: 25, styleLabel: "Picture", styles: styles([
            ("cat", "Sleepy cat"), ("botanical", "Botanical"), ("moonrise", "Moonrise"), ("seaside", "Tiny seaside"),
            ("croissant", "Croissant club"), ("mountains", "Mountains"), ("shapes", "Shapes")
        ]), paletteLabel: "Frame", palettes: DecorPalettes.frames),
        .init(id: "gallery-trio", name: "Gallery trio", category: .art, price: 40, styleLabel: "Pictures", styles: styles([
            ("drawings", "Little drawings"), ("botanical", "Pressed flowers"), ("cats", "Cat portraits")
        ]), paletteLabel: "Frames", palettes: DecorPalettes.frames),
        .init(id: "bunting", name: "Bunting", category: .art, price: 20, styleLabel: "Flags", styles: styles([
            ("pennants", "Pennants"), ("scallops", "Scallops"), ("hearts", "Hearts")
        ]), paletteLabel: "Colours", palettes: [
            .init("strawberry", "Strawberries & cream", "D98E8E", "F3E6CC"), .init("rainbow", "Rainbow", "D98E8E", "E7C46A", "9CAF88", "8AA6C8", "B9A3C9"),
            .init("garden", "Sage & mustard", "9CAF88", "D7AE50"), .init("sea", "Seaside blues", "6F95A8", "EDE6D8", "AFC3CF"),
            .init("autumn", "Autumn", "B5653F", "D7AE50", "8E5E52")
        ]),
        .init(id: "wall-clock", name: "Wall clock", category: .art, price: 30, styleLabel: "Face", styles: styles([
            ("station", "Station"), ("sunburst", "Sunburst"), ("cuckoo", "Cuckoo")
        ]), paletteLabel: "Finish", palettes: DecorPalettes.frames),
        // Counters
        .init(id: "counter", name: "Bakery counter", category: .counters, price: 100, styleLabel: "Front", styles: styles([
            ("panelled", "Panelled"), ("tiled", "Tiled"), ("fluted", "Fluted"), ("planked", "Planked")
        ]), paletteLabel: "Colour", palettes: DecorPalettes.woodsAndPaints),
        .init(id: "pastry-case", name: "Pastry case", category: .counters, price: 120, styleLabel: "Treats", styles: styles([
            ("cakes", "Cakes"), ("buns", "Buns & loaves"), ("cookies", "Cookie jars")
        ]), paletteLabel: "Cabinet", palettes: DecorPalettes.woodsAndPaints),
        // Rugs
        .init(id: "rug", name: "Rug", category: .rugs, price: 30, styleLabel: "Pattern", styles: styles([
            ("bordered", "Bordered"), ("patchwork", "Patchwork"), ("stripes", "Stripes"), ("checks", "Checks"),
            ("meadow", "Meadow flowers"), ("kilim", "Diamond kilim")
        ]), paletteLabel: "Colours", palettes: DecorPalettes.rugs),
        .init(id: "round-rug", name: "Round rug", category: .rugs, price: 28, styleLabel: "Pattern", styles: styles([
            ("braided", "Braided"), ("sunburst", "Sunburst"), ("flower", "Flower")
        ]), paletteLabel: "Colours", palettes: DecorPalettes.rugs),
        // Menu boards
        .init(id: "menu-board", name: "Menu board", category: .boards, price: 30, styleLabel: "Board", styles: styles([
            ("train", "Train board"), ("paper", "Brown paper"), ("chalk", "Chalkboard"), ("letter", "Letter board"), ("doodle", "Doodled specials")
        ]), paletteLabel: "Frame", palettes: DecorPalettes.frames),
        .init(id: "noticeboard", name: "Noticeboard", category: .boards, price: 25, styleLabel: "Pinned up", styles: styles([
            ("notes", "Notes"), ("postcards", "Postcards"), ("photos", "Photos")
        ]), paletteLabel: "Frame", palettes: DecorPalettes.frames)
    ] + activityPieces
}

// MARK: Floors and walls

/// A floor or wall pattern and its colourways. Finishes are free; choose as often as you like.
struct SurfacePattern: Identifiable, Sendable {
    var id: String
    var name: String
    var palettes: [DecorPalette]
}
struct SurfaceFinish: Sendable {
    var pattern: SurfacePattern
    var palette: DecorPalette
    var id: String { "\(pattern.id).\(palette.id)" }
    var name: String { "\(palette.name) \(pattern.name.lowercased())" }
    static func resolve(_ id: String, in patterns: [SurfacePattern], legacy: [String: String]) -> SurfaceFinish {
        let key = legacy[id] ?? id
        let parts = key.split(separator: ".", maxSplits: 1).map(String.init)
        let pattern = patterns.first { $0.id == parts.first } ?? patterns[0]
        let palette = pattern.palettes.first { parts.count > 1 && $0.id == parts[1] } ?? pattern.palettes[0]
        return .init(pattern: pattern, palette: palette)
    }
}
enum FloorStyle {
    static let woods: [DecorPalette] = [
        .init("honey", "Honey oak", "D5A05E", "C28A4F"), .init("walnut", "Walnut", "A48065", "94735D"),
        .init("ash", "Pale ash", "E2CDA4", "D3BB8F"), .init("cherry", "Cherry", "B7745A", "A5654D"),
        .init("whitewash", "Whitewashed", "E8DFCC", "D9CFBA"), .init("smoked", "Smoked oak", "86705D", "776251"),
        .init("ebony", "Ebony", "5B4A40", "4F4038")
    ]
    static let all: [SurfacePattern] = [
        .init(id: "planks", name: "Wood planks", palettes: woods),
        .init(id: "parquet", name: "Basketweave parquet", palettes: woods.filter { ["honey", "walnut", "ash", "smoked", "cherry"].contains($0.id) }),
        .init(id: "checker", name: "Checkerboard", palettes: [
            .init("sage", "Sage & cream", "EBDDCA", "ACA67F"), .init("rose", "Rose tile", "E8C6B7", "CCAA9C"),
            .init("butter", "Buttercream", "EFE1B9", "DACA9F"), .init("blue", "Blue quilt", "CBD4CC", "A1B5BA"),
            .init("classic", "Black & white", "F2ECE0", "45403E"), .init("terracotta", "Terracotta & sand", "EED9BF", "C27F5C"),
            .init("mint", "Mint & cream", "EFE7D6", "9FC2AE"), .init("mustard", "Mustard & cream", "F1E6CC", "D5A84E")
        ]),
        .init(id: "concrete", name: "Polished concrete", palettes: [
            .init("warm", "Warm grey", "B9AFA3", "AFA599"), .init("cool", "Cool grey", "AAB0B0", "A0A6A7"),
            .init("charcoal", "Charcoal", "6F6C6A", "666361"), .init("sand", "Sand", "D3C5AC", "C9BBA2"),
            .init("blush", "Blush", "D2B6AC", "C8ACA2")
        ]),
        .init(id: "terrazzo", name: "Terrazzo", palettes: [
            .init("cream", "Cream", "EDE3D0", "C98B78", "8FA382"), .init("pink", "Pink", "E9C9C0", "F7E8DF", "B47878"),
            .init("sage", "Sage", "C9D0B8", "F1EEE0", "7E8F6C"), .init("charcoal", "Charcoal", "6E6A68", "D8D0C4", "C98B78"),
            .init("blue", "Blue", "C7D3D9", "F4F1EA", "6C8799")
        ]),
        .init(id: "quarry", name: "Quarry tile", palettes: [
            .init("terracotta", "Terracotta", "C27F5C", "B47252"), .init("sand", "Sand", "DCC6A0", "CFB892"),
            .init("slate", "Slate", "7E8689", "737A7D"), .init("green", "Green glaze", "8FAE97", "829F89"),
            .init("blue", "Blue glaze", "93AFC2", "86A2B5")
        ]),
        .init(id: "carpet", name: "Cosy carpet", palettes: [
            .init("oat", "Oatmeal", "D9C7A6", "CDBB98"), .init("moss", "Moss", "9AA27B", "8E9670"),
            .init("plum", "Plum", "9C7C92", "907085"), .init("cornflower", "Cornflower", "A9B8CF", "9DACC3"),
            .init("rose", "Rose", "D8AFA8", "CCA29B")
        ])
    ]
    /// Floors saved before patterns had colourways.
    static let legacy = ["oak": "planks.honey", "walnut": "planks.walnut", "checker": "checker.sage", "rose": "checker.rose", "butter": "checker.butter", "blue": "checker.blue"]
    static func resolve(_ id: String) -> SurfaceFinish { SurfaceFinish.resolve(id, in: all, legacy: legacy) }
}
enum WallStyle {
    static let all: [SurfacePattern] = [
        .init(id: "paint", name: "Paint", palettes: [
            .init("buttermilk", "Buttermilk", "F1D09A"), .init("cream", "Cream", "F3E6CC"), .init("sage", "Sage", "C9C8A0"),
            .init("blush", "Blush", "E3B9A8"), .init("duckegg", "Duck egg", "BDCBCD"), .init("peach", "Peach", "F0C3A0"),
            .init("terracotta", "Terracotta", "CF8E6E"), .init("mustard", "Mustard", "DDB262"), .init("lilac", "Lilac", "C8B7CC"),
            .init("mint", "Mint", "BFD6C4"), .init("forest", "Forest green", "6F8466"), .init("navy", "Navy", "5E6E86")
        ]),
        .init(id: "pinstripe", name: "Pinstripe", palettes: [
            .init("buttermilk", "Buttermilk", "F1D09A", "E1CEAB"), .init("rose", "Rose linen", "DDAF95", "E1CEAB"),
            .init("sage", "Sage", "C9C8A0", "A1B18C"), .init("blue", "Blue mist", "BDCBCD", "E1CEAB"),
            .init("navy", "Navy & cream", "5E6E86", "C9C2B0")
        ]),
        .init(id: "stripes", name: "Wide stripes", palettes: [
            .init("candy", "Candy", "F4DED8", "D99A94"), .init("mint", "Mint", "E9F0E2", "A8C9B2"),
            .init("mustard", "Mustard", "F3E6CC", "D8B060"), .init("navy", "Navy", "E9E2D2", "6E7E96"),
            .init("sage", "Sage", "EDE6D2", "A8B48E")
        ]),
        .init(id: "dots", name: "Polka dots", palettes: [
            .init("sage", "Cream & sage", "F3E6CC", "9CAF88"), .init("rose", "Blush & rose", "F2D6CC", "C9727A"),
            .init("blue", "Duck egg & cream", "BDCBCD", "F6F1E7"), .init("tomato", "Butter & tomato", "F3DFA6", "C8583E"),
            .init("mint", "Mint & white", "C6DCCB", "FBF8F0"), .init("navy", "Navy & cream", "5E6E86", "F0E6CF")
        ]),
        .init(id: "floral", name: "Floral sprigs", palettes: [
            .init("cream", "Cream", "F3E6CC", "D98E8E", "8FA382"), .init("sage", "Sage", "C9D0B8", "F6F1E7", "6F8060"),
            .init("blue", "Duck egg", "BDCBCD", "F6F1E7", "7E9A8A"), .init("blush", "Blush", "EBC9C0", "C9606A", "8FA382"),
            .init("navy", "Night", "5E6E86", "F2D58A", "A9C4A0"), .init("butter", "Butter", "F1D9A0", "C0704F", "7E8F6C")
        ]),
        .init(id: "gingham", name: "Gingham", palettes: [
            .init("red", "Strawberry", "F6EDE0", "D98E8E"), .init("blue", "Cornflower", "F6EDE0", "8AA6C8"),
            .init("sage", "Sage", "F6EDE0", "9CAF88"), .init("butter", "Butter", "F6EDE0", "E0B95E"), .init("lilac", "Lilac", "F6EDE0", "B9A3C9")
        ]),
        .init(id: "harlequin", name: "Harlequin", palettes: [
            .init("rose", "Rose & cream", "F3E6CC", "DDA9A0"), .init("sage", "Sage & cream", "F3E6CC", "AEB993"),
            .init("blue", "Blue & cream", "F3E6CC", "A9BDCB"), .init("mustard", "Mustard & cream", "F3E6CC", "DDB467"),
            .init("plum", "Plum & blush", "EBCFC6", "9C7488")
        ]),
        .init(id: "panelling", name: "Wood panelling", palettes: [
            .init("oak", "Oak", "C59A5E"), .init("honey", "Honey oak", "B97A42"), .init("walnut", "Walnut", "84604C"),
            .init("cherry", "Cherry", "9C5A45"), .init("birch", "Birch", "DDC49A"), .init("sage", "Painted sage", "9FAE8C"),
            .init("navy", "Painted navy", "5D6C82"), .init("cream", "Painted cream", "EDE2C9")
        ]),
        .init(id: "wainscot", name: "Painted wainscot", palettes: [
            .init("sage", "Cream over sage", "F3E6CC", "9FAE8C"), .init("walnut", "Buttermilk over walnut", "F1D09A", "8A6550"),
            .init("blush", "Blush over cream", "EBC9C0", "EFE3C8"), .init("blue", "White over blue", "F4EFE4", "8EA6BA"),
            .init("navy", "Mustard over navy", "E6C27A", "5D6C82"), .init("forest", "Cream over forest", "F3E6CC", "5F7458")
        ]),
        .init(id: "brick", name: "Exposed brick", palettes: [
            .init("red", "Red brick", "B5654A", "D9C6AE"), .init("whitewash", "Whitewashed", "EDE6DA", "D4CCBE"),
            .init("sandstone", "Sandstone", "D8B98C", "EFE2CC"), .init("grey", "London stock", "A59C8C", "D3CDC2")
        ]),
        .init(id: "subway", name: "Subway tile", palettes: [
            .init("white", "White", "F2EEE6"), .init("sage", "Sage", "B9C8AE"), .init("blue", "Blue", "AFC3CF"),
            .init("pink", "Pink", "EBC3BD"), .init("butter", "Butter", "F1DDA4"), .init("green", "Bottle green", "7F9E86")
        ])
    ]
    /// Wallpapers saved by name before patterns had colourways.
    static let legacy = ["Buttermilk": "pinstripe.buttermilk", "Rose linen": "pinstripe.rose", "Sage stripe": "pinstripe.sage", "Blue mist": "pinstripe.blue"]
    static func resolve(_ id: String) -> SurfaceFinish { SurfaceFinish.resolve(id, in: all, legacy: legacy) }
}

// MARK: Saves from before customisable pieces

/// Each original catalogue piece becomes a customisable piece with the closest matching look.
enum LegacyDecor {
    struct Mapping: Sendable { var piece: String; var style: String; var palette: String }
    static let furniture: [String: Mapping] = {
        func m(_ piece: String, _ style: String, _ palette: String) -> Mapping { .init(piece: piece, style: style, palette: palette) }
        return [
            "Shelves-0": m("bookshelf", "messy", "chestnut"), "Shelves-1": m("bookshelf", "neat", "oak"),
            "Shelves-2": m("bookshelf", "very-neat", "walnut"), "Shelves-3": m("cubby", "plants", "sage"),
            "Shelves-4": m("cubby", "records", "walnut"),
            "Tables-0": m("wood-table", "bistro", "honey"), "Tables-1": m("cloth-table", "gingham", "strawberry"),
            "Tables-2": m("wood-table", "bistro", "sage"), "Tables-3": m("stone-table", "terrazzo", "pink"),
            "Tables-4": m("wood-table", "farmhouse", "walnut"), "Tables-5": m("stone-table", "marble", "cream"),
            "Chairs-0": m("wood-chair", "spindle", "honey"), "Chairs-1": m("armchair", "velvet", "rose"),
            "Chairs-2": m("stool", "round", "mint"), "Chairs-3": m("wicker-chair", "bucket", "natural"),
            "Chairs-4": m("mushroom-chair", "spotted", "toadstool"),
            "Lamps-0": m("floor-lamp", "mushroom", "terracotta"), "Lamps-1": m("floor-lamp", "lantern", "cream"),
            "Lamps-2": m("floor-lamp", "library", "sage"), "Lamps-3": m("floor-lamp", "tulip", "rose"),
            "Lamps-4": m("floor-lamp", "globe", "amber"), "Lamps-5": m("floor-lamp", "star", "butter"),
            "Plants-0": m("plant-large", "monstera", "terracotta"), "Plants-1": m("plant-small", "fern", "terracotta"),
            "Plants-2": m("plant-large", "olive", "terracotta"), "Plants-3": m("plant-small", "wildflowers", "terracotta"),
            "Plants-4": m("plant-large", "ivy", "terracotta"), "Plants-5": m("plant-small", "cactus", "terracotta"),
            "Wall art-0": m("framed-print", "cat", "walnut"), "Wall art-1": m("framed-print", "botanical", "walnut"),
            "Wall art-2": m("framed-print", "moonrise", "walnut"), "Wall art-3": m("framed-print", "seaside", "walnut"),
            "Wall art-4": m("framed-print", "croissant", "walnut"), "Wall art-5": m("gallery-trio", "drawings", "walnut"),
            "Counters-0": m("counter", "panelled", "oak"), "Counters-1": m("counter", "panelled", "sage"),
            "Counters-2": m("counter", "tiled", "rose"), "Counters-3": m("counter", "panelled", "walnut"),
            "Rugs-0": m("rug", "bordered", "clay"), "Rugs-1": m("rug", "bordered", "meadow"), "Rugs-2": m("rug", "bordered", "strawberry"),
            "Rugs-3": m("rug", "bordered", "oat"), "Rugs-4": m("rug", "bordered", "night"),
            "Menu boards-0": m("menu-board", "train", "walnut"), "Menu boards-1": m("menu-board", "paper", "oak"),
            "Menu boards-2": m("menu-board", "chalk", "walnut"), "Menu boards-3": m("menu-board", "letter", "oak")
        ]
    }()
}
