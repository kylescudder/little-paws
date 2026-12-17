import Foundation

// Creative tooling: the street-facing exterior, reusable layouts and presets, favourite looks,
// the photo album's records and decorating history. Everything here is additive: older saves
// decode with these fields missing and look exactly as they did.

/// The street side of a café. Paint, awning, sign, beds and paving are free finishes. Patio
/// pieces come from the café's own stored collection, exactly like indoor furniture, and go back
/// to storage when moved. Patio seats are exposed for outdoor dining; they never add indoor seats.
struct CafeExterior: Codable, Equatable, Sendable {
    enum Paint: String, Codable, CaseIterable, Sendable, Identifiable {
        case walnut, cream, sage, berry, blue, honey, lilac, brick
        var id: String { rawValue }
        var name: String { rawValue.prefix(1).uppercased() + rawValue.dropFirst() }
        /// Main colour, then a shade for edges and a highlight. Walnut matches the original walls.
        var tones: (main: String, shade: String, light: String) {
            switch self {
            case .walnut: ("A7835E", "9F7B55", "C1A179")
            case .cream: ("E3CFA6", "CDB68B", "F3E4C2")
            case .sage: ("8FA083", "7F9275", "ADBBA0")
            case .berry: ("B77F73", "A06A5F", "CF9C90")
            case .blue: ("8F9FA9", "7A8B96", "AFBDC4")
            case .honey: ("C9A46A", "B99B63", "E0C189")
            case .lilac: ("A08BA5", "8C7792", "BCA9C0")
            case .brick: ("A5634B", "8E523D", "C07F63")
            }
        }
    }
    enum Awning: String, Codable, CaseIterable, Sendable, Identifiable {
        case striped, scalloped, plain, none
        var id: String { rawValue }
        var name: String { switch self { case .striped: "Striped"; case .scalloped: "Scalloped"; case .plain: "Plain canvas"; case .none: "No awning" } }
    }
    enum SignStyle: String, Codable, CaseIterable, Sendable, Identifiable {
        case board, hanging, brass, chalk
        var id: String { rawValue }
        var name: String { switch self { case .board: "Painted board"; case .hanging: "Hanging sign"; case .brass: "Brass letters"; case .chalk: "Chalkboard" } }
    }
    enum Bed: String, Codable, CaseIterable, Sendable, Identifiable {
        case meadow, roses, lavender, ferns, herbs, empty
        var id: String { rawValue }
        var name: String { switch self { case .meadow: "Meadow"; case .roses: "Roses"; case .lavender: "Lavender"; case .ferns: "Ferns"; case .herbs: "Herbs"; case .empty: "Bare soil" } }
    }
    enum Paving: String, Codable, CaseIterable, Sendable, Identifiable {
        case brick, slate, decking, gravel
        var id: String { rawValue }
        var name: String { switch self { case .brick: "Brick"; case .slate: "Slate"; case .decking: "Decking"; case .gravel: "Gravel" } }
    }
    /// Six spots on the patio, three either side of the path to the door.
    static let patioSpots = 6
    static let patioCategories: Set<DecorCategory> = [.tables, .chairs, .plants, .lamps]
    static let signColors = ["7F9275", "B77F73", "8F9FA9", "B99B63", "A08BA5", "6B4A35", "C46A4F", "4E6E68"]

    var facade = Paint.walnut
    var awning = Awning.striped
    var awningColor = Paint.berry
    var sign = SignStyle.board
    var leftBed = Bed.meadow
    var rightBed = Bed.ferns
    var paving = Paving.brick
    /// Each piece's column is its patio spot; its row is always 0.
    var patio: [PlacedFurniture] = []

    var patioSeats: Int { patio.reduce(0) { $0 + $1.item.seats } }
    func piece(at spot: Int) -> PlacedFurniture? { patio.first { $0.column == spot } }

    init() {}
    /// Missing keys fall back to defaults so later additions never make a save unreadable.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = CafeExterior()
        facade = try c.decodeIfPresent(Paint.self, forKey: .facade) ?? d.facade
        awning = try c.decodeIfPresent(Awning.self, forKey: .awning) ?? d.awning
        awningColor = try c.decodeIfPresent(Paint.self, forKey: .awningColor) ?? d.awningColor
        sign = try c.decodeIfPresent(SignStyle.self, forKey: .sign) ?? d.sign
        leftBed = try c.decodeIfPresent(Bed.self, forKey: .leftBed) ?? d.leftBed
        rightBed = try c.decodeIfPresent(Bed.self, forKey: .rightBed) ?? d.rightBed
        paving = try c.decodeIfPresent(Paving.self, forKey: .paving) ?? d.paving
        patio = try c.decodeIfPresent([PlacedFurniture].self, forKey: .patio) ?? []
    }
    var isValid: Bool {
        patio.allSatisfy { (0..<Self.patioSpots).contains($0.column) && $0.row == 0 && Furniture.exists($0.furnitureID) && Self.patioCategories.contains($0.item.category) }
            && Set(patio.map(\.column)).count == patio.count
    }
}

extension PlacedFurniture: Equatable {
    static func == (a: PlacedFurniture, b: PlacedFurniture) -> Bool {
        a.id == b.id && a.furnitureID == b.furnitureID && a.column == b.column && a.row == b.row
            && a.rotated == b.rotated && a.style == b.style && a.palette == b.palette
    }
}

/// Everything a player arranges in one café: placed pieces, finishes, sign colour and the outside.
struct CafeDesign: Codable, Equatable, Sendable {
    var pieces: [PlacedFurniture]
    var floor: String
    var walls: String
    var signColor: String
    var exterior: CafeExterior

    init(_ game: GameState) {
        pieces = game.furniture
        floor = game.floorID
        walls = game.wallpaper
        signColor = game.signColor
        exterior = game.exterior ?? CafeExterior()
    }
    /// How many of each piece the design places, inside and out.
    var pieceCounts: [String: Int] { (pieces + exterior.patio).reduce(into: [:]) { $0[$1.furnitureID, default: 0] += 1 } }
}

struct SavedLayout: Identifiable, Codable, Sendable {
    var id = UUID().uuidString
    var name: String
    var design: CafeDesign
}

/// A starting point the player can apply to any café that still has the original room.
struct LayoutPreset: Identifiable, Sendable {
    var id: String
    var name: String
    var blurb: String
    var design: CafeDesign

    static let all: [LayoutPreset] = [classic, reading, garden, bakery]
    private static func piece(_ id: String, _ style: String, _ palette: String, _ column: Int, _ row: Int) -> PlacedFurniture {
        PlacedFurniture(furnitureID: id, column: column, row: row, look: .init(style: style, palette: palette))
    }
    private static func design(_ build: (inout CafeDesign) -> Void) -> CafeDesign {
        var design = CafeDesign(GameState())
        build(&design)
        return design
    }
    static let classic = LayoutPreset(id: "classic", name: "First morning", blurb: "The café as it was on the very first day.", design: design { _ in })
    static let reading = LayoutPreset(id: "reading", name: "Reading corner", blurb: "Walnut boards, a lamplit armchair and a shelf of stories.", design: design {
        $0.floor = "planks.walnut"
        $0.walls = "wainscot.blue"
        $0.signColor = "8F9FA9"
        $0.pieces += [piece("armchair", "velvet", "rose", 7, 2), piece("bookshelf", "very-neat", "walnut", 0, 3)]
        $0.exterior.facade = .cream
        $0.exterior.awning = .plain
        $0.exterior.awningColor = .blue
        $0.exterior.sign = .hanging
        $0.exterior.leftBed = .lavender
        $0.exterior.rightBed = .lavender
        $0.exterior.paving = .slate
    })
    static let garden = LayoutPreset(id: "garden", name: "Garden tearoom", blurb: "Sage tiles, floral walls and a sunny patio with a table for two.", design: design {
        $0.floor = "checker.sage"
        $0.walls = "floral.sage"
        $0.signColor = "7F9275"
        $0.pieces[5] = piece("plant-large", "olive", "sage", 8, 4)
        $0.pieces.append(piece("plant-small", "fern", "terracotta", 0, 3))
        $0.exterior.facade = .sage
        $0.exterior.awning = .scalloped
        $0.exterior.awningColor = .cream
        $0.exterior.leftBed = .roses
        $0.exterior.rightBed = .herbs
        $0.exterior.paving = .decking
        $0.exterior.patio = [piece("wood-chair", "spindle", "honey", 0, 0), piece("wood-table", "picnic", "honey", 1, 0),
                             piece("plant-large", "wildflowers", "basket", 5, 0)]
    })
    static let bakery = LayoutPreset(id: "bakery", name: "Corner bakery", blurb: "Classic checks, candy stripes and a pastry case by the window.", design: design {
        $0.floor = "checker.classic"
        $0.walls = "stripes.candy"
        $0.signColor = "C46A4F"
        $0.pieces[7] = piece("menu-board", "doodle", "rose", 3, 0)
        $0.exterior.facade = .brick
        $0.exterior.awning = .striped
        $0.exterior.awningColor = .berry
        $0.exterior.sign = .chalk
        $0.exterior.leftBed = .meadow
        $0.exterior.rightBed = .meadow
    })
}

/// A favourite piece in a favourite look, kept across the whole neighbourhood.
struct FavouriteLook: Codable, Hashable, Sendable, Identifiable {
    var furnitureID: String
    var look: FurnitureLook
    var id: String { "\(furnitureID).\(look.style).\(look.palette)" }
}

/// One entry in the photo album. The picture itself is a PNG beside the save.
struct CafeMemory: Identifiable, Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable { case photo, day }
    var id = UUID().uuidString
    var kind: Kind
    var day: Int
    var cafeName: String
    var caption: String
    var taken: Date
}

/// Layouts, favourites and the album index for one save. Stored on the neighbourhood.
struct CreativeRecord: Codable, Sendable {
    static let maxLayouts = 12
    static let maxFavourites = 40
    static let maxPhotos = 60
    static let maxDayMemories = 30
    var layouts: [SavedLayout] = []
    var favourites: [FavouriteLook] = []
    var album: [CafeMemory] = []
    init() {}
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        layouts = try c.decodeIfPresent([SavedLayout].self, forKey: .layouts) ?? []
        favourites = try c.decodeIfPresent([FavouriteLook].self, forKey: .favourites) ?? []
        album = try c.decodeIfPresent([CafeMemory].self, forKey: .album) ?? []
    }
}

struct LayoutProblem: LocalizedError, Equatable {
    var reason: String
    var errorDescription: String? { reason }
}

extension GameState {
    var exteriorOrDefault: CafeExterior { exterior ?? CafeExterior() }
    var patioSeats: Int { exterior?.patioSeats ?? 0 }

    /// Arranges a design on a copy, using the same rules as buying and placing one piece at a
    /// time. Pieces already in the café go to storage first; missing pieces are bought at the
    /// catalogue price. Layouts never buy land or change the room's shape.
    private func arranged(_ design: CafeDesign) throws -> GameState {
        guard phase == .preparation else { throw LayoutProblem(reason: "Decorate before opening.") }
        let all = design.pieces + design.exterior.patio
        guard Set(all.map(\.id)).count == all.count, design.exterior.isValid,
              all.allSatisfy({ Furniture.exists($0.furnitureID) }) else {
            throw LayoutProblem(reason: "This layout couldn’t be read.")
        }
        var result = self
        for piece in furniture { result.storeFurniture(piece.id) }
        for spot in 0..<CafeExterior.patioSpots { result.storeOutside(spot: spot) }
        for piece in design.pieces {
            let id = piece.furnitureID
            if result.owned[id, default: 0] == 0, let error = result.buy(id) { throw LayoutProblem(reason: error) }
            if let error = result.place(id, look: piece.look, column: piece.column, row: piece.row) {
                throw LayoutProblem(reason: "This layout doesn’t fit this room. " + error)
            }
            result.furniture[result.furniture.count - 1].id = piece.id
        }
        var outside = design.exterior
        outside.patio = []
        result.exterior = outside
        for piece in design.exterior.patio {
            let id = piece.furnitureID
            if result.owned[id, default: 0] == 0, let error = result.buy(id) { throw LayoutProblem(reason: error) }
            if let error = result.placeOutside(id, look: piece.look, spot: piece.column) { throw LayoutProblem(reason: error) }
            if var placed = result.exterior, !placed.patio.isEmpty {
                placed.patio[placed.patio.count - 1].id = piece.id
                result.exterior = placed
            }
        }
        result.setFloor(design.floor)
        result.setWall(design.walls)
        if design.signColor.count == 6, UInt64(design.signColor, radix: 16) != nil { result.signColor = design.signColor }
        return result
    }

    /// The coins needed to buy the pieces this design uses that the café doesn't own.
    func layoutCost(_ design: CafeDesign) throws -> Int { try coins - arranged(design).coins }
    /// Pieces the design needs that would have to be bought.
    func missingPieces(_ design: CafeDesign) -> [String: Int] {
        var available = owned
        for piece in furniture + exteriorOrDefault.patio { available[piece.furnitureID, default: 0] += 1 }
        return design.pieceCounts.reduce(into: [:]) { result, entry in
            let short = entry.value - available[entry.key, default: 0]
            if short > 0 { result[entry.key] = short }
        }
    }

    /// Applies a design only at the price the player was shown.
    mutating func applyLayout(_ design: CafeDesign, approvedCost: Int) throws {
        let candidate = try arranged(design)
        guard coins - candidate.coins == approvedCost else { throw LayoutProblem(reason: "The price changed. Check the layout again.") }
        self = candidate
    }

    mutating func placeOutside(_ id: String, look: FurnitureLook? = nil, spot: Int) -> String? {
        guard phase == .preparation else { return "Arrange the patio before opening." }
        guard (0..<CafeExterior.patioSpots).contains(spot) else { return "Choose a spot on the patio." }
        let item = Furniture.find(id)
        guard Furniture.exists(id), CafeExterior.patioCategories.contains(item.category) else { return "Tables, chairs, plants and lamps can go outside." }
        guard owned[id, default: 0] > 0 else { return "Choose a piece from your collection first." }
        var outside = exteriorOrDefault
        guard outside.piece(at: spot) == nil else { return "That spot is taken. Store the piece there first." }
        owned[id, default: 0] -= 1
        outside.patio.append(PlacedFurniture(furnitureID: id, column: spot, row: 0, look: item.validLook(style: look?.style, palette: look?.palette)))
        exterior = outside
        return nil
    }
    mutating func storeOutside(spot: Int) {
        guard phase == .preparation, var outside = exterior, let piece = outside.piece(at: spot) else { return }
        owned[piece.furnitureID, default: 0] += 1
        outside.patio.removeAll { $0.id == piece.id }
        exterior = outside
    }
    /// Paint, awning, sign, beds and paving are free to change before opening.
    mutating func finishExterior(_ edit: (inout CafeExterior) -> Void) -> String? {
        guard phase == .preparation else { return "Freshen up the outside before opening." }
        var outside = exteriorOrDefault
        let patio = outside.patio
        edit(&outside)
        outside.patio = patio
        exterior = outside
        return nil
    }
}

/// Decorating history for the café on screen. Only decoration is recorded: purchases stay owned,
/// so undoing a purchase puts the piece in storage rather than refunding it. Building work and
/// visiting another café start a fresh history.
struct DesignHistory: Sendable {
    static let limit = 30
    var past: [CafeDesign] = []
    var future: [CafeDesign] = []
    mutating func record(_ design: CafeDesign) {
        past = Array((past + [design]).suffix(Self.limit))
        future = []
    }
}

/// What the café looked like at the last save, to notice decorating changes wherever they come from.
struct DesignSnapshot: Sendable {
    var location: String
    var plots: Set<RoomPlot>
    var design: CafeDesign
}
