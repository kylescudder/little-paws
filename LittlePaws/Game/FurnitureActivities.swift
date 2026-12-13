import Foundation

extension Furniture {
    static let activityPieces: [Furniture] = [
        .init(id: "window-counter", name: "Window counter", category: .activities, price: 55, styleLabel: "Sill",
              styles: [.init(id: "sprig", name: "Sprig"), .init(id: "lamp", name: "Candle"), .init(id: "books", name: "Books")],
              paletteLabel: "Wood", palettes: DecorPalettes.woods),
        .init(id: "garden-table", name: "Garden table", category: .activities, price: 90, seats: 2, styleLabel: "Parasol",
              styles: [.init(id: "stripe", name: "Stripes"), .init(id: "daisy", name: "Daisies"), .init(id: "dots", name: "Dots")],
              paletteLabel: "Canvas", palettes: DecorPalettes.shades),
        .init(id: "piano", name: "Upright piano", category: .activities, price: 145, styleLabel: "Music stand",
              styles: [.init(id: "score", name: "Sheet music"), .init(id: "candles", name: "Candles"), .init(id: "roses", name: "Roses")],
              paletteLabel: "Case", palettes: DecorPalettes.woodsAndPaints),
        .init(id: "game-table", name: "Game table", category: .activities, price: 65, styleLabel: "Board",
              styles: [.init(id: "checks", name: "Checkers"), .init(id: "trail", name: "Paw trail"), .init(id: "go", name: "Go")],
              paletteLabel: "Wood", palettes: DecorPalettes.woods),
        .init(id: "fireplace", name: "Fireplace", category: .activities, price: 110, styleLabel: "Surround",
              styles: [.init(id: "brick", name: "Brick"), .init(id: "tiles", name: "Tiles"), .init(id: "arch", name: "Arch")],
              paletteLabel: "Stone", palettes: DecorPalettes.pots),
        .init(id: "record-player", name: "Record player", category: .activities, price: 80, styleLabel: "Sleeve",
              styles: [.init(id: "sun", name: "Sunset"), .init(id: "moon", name: "Moon"), .init(id: "leaf", name: "Leaf")],
              paletteLabel: "Cabinet", palettes: DecorPalettes.woodsAndPaints),
        .init(id: "cat-bed", name: "Cat bed", category: .activities, price: 35, styleLabel: "Quilt",
              styles: [.init(id: "patch", name: "Patchwork"), .init(id: "stars", name: "Stars"), .init(id: "stripes", name: "Stripes")],
              paletteLabel: "Fabric", palettes: DecorPalettes.fabrics)
    ]
}

/// Derived entirely from a café's current arrangement. A host either includes its own
/// place (bench, cushion or standing room) or borrows two distinct neighbouring chairs.
struct FurnitureActivity: Identifiable, Sendable {
    enum Kind: String, CaseIterable, Sendable {
        case bookClub = "Book club", games = "Board games", fire = "Fireside chat"
        case piano = "Piano recital", records = "Listening corner", pastry = "Pastry browsing"
        case rain = "Rain watching", request = "Neighbour request", nap = "Paid nap"

        var pieceID: String {
            switch self {
            case .bookClub: "bookshelf"
            case .games: "game-table"
            case .fire: "fireplace"
            case .piano: "piano"
            case .records: "record-player"
            case .pastry: "pastry-case"
            case .rain: "window-counter"
            case .request: "noticeboard"
            case .nap: "cat-bed"
            }
        }
        var arrival: Int {
            switch self {
            case .nap: 1
            case .rain: 24
            case .request: 12
            case .pastry: 20
            case .bookClub: 32
            case .piano: 44
            case .fire: 52
            case .games: 64
            case .records: 76
            }
        }
    }
    let kind: Kind
    let host: PlacedFurniture
    let places: [PlacedFurniture]
    var sleeper: CatStaff?
    var id: String { host.id }

    func isActive(in game: GameState, operating: Bool) -> Bool {
        operating && game.phase != .preparation && game.tick >= kind.arrival
    }
}

extension GameState {
    func activities(weather: WeatherKind) -> [FurnitureActivity] {
        ServiceFloor(self, CafeLayout(self), weather: weather).activities
    }

    func arrangements(weather: WeatherKind, reachable: Set<CafeLayout.Tile>) -> [FurnitureActivity] {
        func accessible(_ piece: PlacedFurniture) -> Bool {
            CafeLayout.Tile(column: piece.column, row: piece.row).adjacent.contains(where: reachable.contains)
        }
        let pieces = furniture.sorted { ($0.row, $0.column) < ($1.row, $1.column) }
        var taken = Set(readingNooks.map(\.id))
        var sleepers = staff.filter(\.resting).makeIterator()
        var groups: [FurnitureActivity] = []
        for host in pieces {
            guard let kind = FurnitureActivity.Kind.allCases.first(where: { $0.pieceID == host.furnitureID }),
                  kind != .rain || weather == .rain, accessible(host) else { continue }
            if kind == .nap {
                guard let cat = sleepers.next() else { continue }
                groups.append(.init(kind: kind, host: host, places: [host], sleeper: cat))
                continue
            }
            // One party of each kind per café. A half-complete arrangement holds no seats.
            guard !groups.contains(where: { $0.kind == kind }) else { continue }
            var places = [host]
            if [.bookClub, .games, .fire].contains(kind) {
                let chairs = pieces.filter {
                    $0.item.category == .chairs && !taken.contains($0.id) && accessible($0) &&
                    abs($0.column - host.column) <= 1 && abs($0.row - host.row) <= 1
                }
                guard chairs.count >= 2 else { continue }
                places = Array(chairs.prefix(2))
                taken.formUnion(places.map(\.id))
            }
            groups.append(.init(kind: kind, host: host, places: places))
        }
        return groups
    }
}

extension GameState {
    /// One request shared by all boards, rotating through the local recipe book.
    var boardRequest: MenuItem? {
        guard !menu.isEmpty, furniture.contains(where: { $0.furnitureID == "noticeboard" }) else { return nil }
        return menu[(day - 1) % menu.count]
    }

    mutating func serveFurnitureVisit() {
        let kind: FurnitureActivity.Kind = tick == FurnitureActivity.Kind.request.arrival ? .request : .pastry
        // Neither visit depends on the forecast. Only a reachable host can take an order.
        guard furniture.contains(where: { $0.furnitureID == kind.pieceID }),
              activities(weather: .clear).contains(where: { $0.kind == kind }) else { return }
        if kind == .request, let request = boardRequest, let sale = serveOptionalOrder([request.id]) {
            report.requestServed = sale.name
            note("A little thank-you appeared on the board for the \(sale.name).")
        } else if kind == .pastry {
            let sweets = menu.filter {
                guard let recipe = Recipe.find($0.id) else { return false }
                return recipe.chapter == .pastry || recipe.chapter == .dessert
            }
            if let sale = serveOptionalOrder(sweets.map(\.id)) {
                report.pastrySold = sale.name
                note("After a good look through the glass, a guest chose \(sale.name).")
            }
        }
    }
}

extension CafeLayout {
    func suggestedTiles(for id: String, game: GameState) -> [Tile] {
        let occupied = Set(game.furniture.map { Tile(column: $0.column, row: $0.row) })
        let candidates = id == "garden-table" ? Self.garden : Array(tiles)
        let category = Furniture.find(id).category
        return candidates.filter { tile in
            guard !game.isWalkway(tile.row), !occupied.contains(tile) else { return false }
            if id == "window-counter" { return hasWindow(tile.column, tile.row) }
            return isWall(tile.column, tile.row) == (category == .boards || category == .art)
        }.sorted { ($0.row, $0.column) < ($1.row, $1.column) }
    }
}

#if DEBUG
@MainActor extension GameStore {
    func activityAfternoon() {
        var cafe = GameState()
        cafe.furniture = []
        cafe.staff[1].resting = true
        for (id,c,r) in [
            ("window-counter",5,0), ("noticeboard",7,0),
            ("wood-chair",0,2), ("bookshelf",1,2), ("wood-chair",2,2),
            ("stool",4,2), ("game-table",5,2), ("stool",6,2),
            ("wood-chair",7,2), ("fireplace",8,2), ("armchair",9,2),
            ("table-lamp",1,3), ("table-lamp",5,3),
            ("piano",0,4), ("record-player",2,4), ("pastry-case",4,4), ("cat-bed",6,4),
            ("garden-table",6,7)
        ] {
            cafe.owned[id] = 1
            _ = cafe.place(id, column: c, row: r)
        }
        game = cafe
        open()
        neighborhood.advance(78)
        paused = true
        save()
    }
}
#endif
