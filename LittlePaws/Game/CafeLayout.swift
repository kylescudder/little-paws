import SwiftUI

/// Scene geometry for a café of any shape. Tile (c, r) covers x 30+44c and y 100+31r in scene
/// points, so the original room keeps its exact layout. A tile with no café above it carries a
/// stretch of back wall drawn above it; side walls and front walls follow the room's outline.
/// The kitchen, entrance and door stay where the original room had them.
struct CafeLayout {
    struct Tile: Hashable { var column: Int; var row: Int }
    /// The back wall face above a wall tile, in scene y.
    struct Wall { var tile: Tile; var top: Double; var bottom: Double }
    /// A window frame's left edge, and how far its wall sits from the original back wall.
    struct Window: Equatable { var x: Double; var dy: Double }
    static let wallHeight = 65.0
    /// The front door's gap in the original front wall.
    static let door = 340.0...420.0
    static let doorRow = 5

    let tiles: Set<Tile>
    let walls: [Tile: Wall]
    let windows: [Window]
    let sign: Window?
    /// The whole drawing, with the same margins the original 500 × 310 scene had.
    let bounds: CGRect

    static func x(_ column: Int) -> Double { 30 + 44 * Double(column) }
    static func y(_ row: Int) -> Double { 100 + 31 * Double(row) }

    // The two unbuildable plots in front of the entrance have room beside the steps.
    static let garden = [Tile(column: 6, row: 7), Tile(column: 9, row: 7)]
    let showsGarden: Bool

    /// Keep stools clear of walls built right up to either side of the path.
    static func gardenAnchor(_ tile: Tile) -> CGPoint {
        CGPoint(x: x(tile.column) + 22 + (tile.column == 6 ? 16 : -16), y: y(tile.row) + 15)
    }

    init(_ game: GameState, placingGarden: Bool = false) {
        showsGarden = placingGarden || game.furniture.contains { $0.furnitureID == "garden-table" }
        var tiles = Set<Tile>()
        for plot in game.plots { for c in plot.columns { for r in plot.rows { tiles.insert(Tile(column: c, row: r)) } } }
        self.tiles = tiles
        var walls: [Tile: Wall] = [:]
        for tile in tiles where !tiles.contains(Tile(column: tile.column, row: tile.row - 1)) {
            let bottom = Self.y(tile.row)
            // Over a courtyard, the wall stops short of the room behind it.
            let above = tiles.filter { $0.column == tile.column && $0.row < tile.row }.map(\.row).max()
            let top = max(bottom - Self.wallHeight, above.map { Self.y($0) + 31 + 8 } ?? -.infinity)
            walls[tile] = Wall(tile: tile, top: top, bottom: bottom)
        }
        self.walls = walls
        let columns = tiles.map(\.column), rows = tiles.map(\.row)
        let minC = columns.min() ?? 0, maxC = columns.max() ?? 9, minR = rows.min() ?? 0, maxR = max(rows.max() ?? 5, showsGarden ? 7 : 5)
        bounds = CGRect(x: Self.x(minC) - 30, y: Self.y(minR) - Self.wallHeight - 35,
                        width: 44 * Double(maxC - minC + 1) + 60, height: 31 * Double(maxR - minR + 1) + Self.wallHeight + 35 + 24)

        // Full-height stretches of back wall, left to right, carry the sign and windows.
        var runs: [(row: Int, first: Int, last: Int)] = []
        for wall in walls.values.sorted(by: { ($0.tile.row, $0.tile.column) < ($1.tile.row, $1.tile.column) })
        where wall.bottom - wall.top >= Self.wallHeight {
            if let last = runs.last, last.row == wall.tile.row, last.last == wall.tile.column - 1 { runs[runs.count - 1].last = wall.tile.column }
            else { runs.append((wall.tile.row, wall.tile.column, wall.tile.column)) }
        }
        let wide = runs.filter { $0.last - $0.first >= 2 }
        let signRun = wide.first { (($0.first)...($0.last)).contains(8) } ?? wide.max { ($0.last - $0.first, $0.last) < ($1.last - $1.first, $1.last) }
        if let run = signRun {
            let left = Self.x(run.first), right = Self.x(run.last) + 44
            sign = Window(x: max(left + 10, right - 38 - 113), dy: Self.y(run.row) - 100)
        } else { sign = nil }
        var windows: [Window] = []
        for run in runs {
            let left = Self.x(run.first), dy = Self.y(run.row) - 100
            var limit = Self.x(run.last) + 44 - 10
            if let sign, sign.dy == dy, (left...limit).contains(sign.x) { limit = sign.x - 10 }
            for x in stride(from: left + 53, through: limit - 65, by: 131) { windows.append(Window(x: x, dy: dy)) }
        }
        self.windows = windows
    }

    /// Only full window frames count, and the kitchen keeps its counter space.
    func hasWindow(_ column: Int, _ row: Int) -> Bool {
        guard isWall(column, row), !(row == 0 && (0...1).contains(column)) else { return false }
        let center = Self.x(column) + 22
        return windows.contains { $0.dy == Self.y(row) - 100 && ($0.x...($0.x + 59)).contains(center) }
    }

    func contains(_ column: Int, _ row: Int) -> Bool { tiles.contains(Tile(column: column, row: row)) }
    func isWall(_ column: Int, _ row: Int) -> Bool { walls[Tile(column: column, row: row)] != nil }
    /// A tile's full drawn area: the floor tile, plus its stretch of back wall.
    func cell(_ tile: Tile) -> CGRect {
        let top = walls[tile]?.top ?? Self.y(tile.row)
        return CGRect(x: Self.x(tile.column), y: top, width: 44, height: Self.y(tile.row) + 31 - top)
    }
    /// Where a piece stands: wall pieces hang on their wall, everything else sits on the floor.
    func anchor(column: Int, row: Int) -> CGPoint {
        let tile = Tile(column: column, row: row)
        if Self.garden.contains(tile) { return Self.gardenAnchor(tile) }
        if let wall = walls[tile] { return CGPoint(x: Self.x(column) + 22, y: wall.bottom - 17) }
        return CGPoint(x: Self.x(column) + 22, y: Self.y(row) + 15)
    }
    /// The tile under a scene point, including taps on a stretch of back wall.
    func tile(at point: CGPoint) -> Tile? {
        let column = Int(floor((point.x - 30) / 44)), row = Int(floor((point.y - 100) / 31))
        let tile = Tile(column: column, row: row)
        if contains(column, row) { return tile }
        if showsGarden {
            for spot in Self.garden {
                let at = Self.gardenAnchor(spot)
                if CGRect(x: at.x-24, y: at.y-33, width: 48, height: 50).contains(point) { return spot }
            }
        }
        for below in 1...3 {
            if let wall = walls[Tile(column: column, row: row + below)], point.y >= wall.top { return wall.tile }
        }
        return nil
    }
    /// The right end of an aisle the cats walk, following the room as it grows right.
    func aisleEnd(row: Int) -> Double {
        var column = 2
        while contains(column + 1, row) { column += 1 }
        return 256 + 44 * Double(column - 9)
    }
    /// Everything indoors, for the dim lighting layer.
    var interior: Path {
        var path = Path()
        for tile in tiles {
            var rect = cell(tile)
            if !contains(tile.column, tile.row + 1) { rect.size.height -= 4 }
            path.addRect(rect)
        }
        return path
    }
}
