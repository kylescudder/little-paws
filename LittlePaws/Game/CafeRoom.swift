import Foundation

/// One 2×2 square of café floor. Square (0, 0) holds tiles (0…1, 0…1) of the original room;
/// squares can sit at negative positions once the café grows left or back.
struct RoomPlot: Codable, Hashable, Sendable, Comparable {
    var x: Int
    var y: Int
    static let size = 2
    var columns: ClosedRange<Int> { x * Self.size...x * Self.size + Self.size - 1 }
    var rows: ClosedRange<Int> { y * Self.size...y * Self.size + Self.size - 1 }
    static func containing(column: Int, row: Int) -> RoomPlot {
        RoomPlot(x: floorDiv(column, size), y: floorDiv(row, size))
    }
    static func < (a: RoomPlot, b: RoomPlot) -> Bool { (a.y, a.x) < (b.y, b.x) }
    var neighbours: [RoomPlot] { [.init(x: x - 1, y: y), .init(x: x + 1, y: y), .init(x: x, y: y - 1), .init(x: x, y: y + 1)] }
    private static func floorDiv(_ a: Int, _ b: Int) -> Int { Int((Double(a) / Double(b)).rounded(.down)) }
}

/// The shape rules for growing a café one square at a time.
enum CafeRoom {
    /// The original room: ten tiles wide and six deep, counting the back wall row.
    static let original: Set<RoomPlot> = Set((0...2).flatMap { y in (0...4).map { RoomPlot(x: $0, y: y) } })
    /// How far the street lets a café spread: two squares out to each side, back and front.
    static let lotX = -2...6
    static let lotY = -2...4
    /// The kitchen keeps its back wall, and the path to the front door stays open.
    static let reserved: [RoomPlot: String] = [
        RoomPlot(x: 0, y: -1): "The kitchen needs its back wall.",
        RoomPlot(x: 3, y: 3): "Keep the path to the front door clear.",
        RoomPlot(x: 4, y: 3): "Keep the path to the front door clear."
    ]
    /// The aisle behind the counter and the one by the door run the whole length of the café.
    static let walkways: Set<Int> = [1, 5]
    /// The first square costs this much; each one after costs another share (1×, 2×, 3×…).
    static let baseCost = 500
    static func cost(number: Int) -> Int { baseCost * max(1, number) }
    static var lot: [RoomPlot] { lotY.flatMap { y in lotX.map { RoomPlot(x: $0, y: y) } } }

    /// Why a square cannot be bought, or nil if it can.
    static func problem(buying plot: RoomPlot, owned: Set<RoomPlot>) -> String? {
        guard lotX.contains(plot.x), lotY.contains(plot.y) else { return "The street ends there." }
        guard !owned.contains(plot) else { return "That square is already part of the café." }
        if let reason = reserved[plot] { return reason }
        guard plot.neighbours.contains(where: owned.contains) else { return "Choose a square that touches the café." }
        return nil
    }
    /// Where a square sits relative to the original room, for the plan's preview.
    static func describe(_ plot: RoomPlot) -> String {
        var parts: [String] = []
        if plot.y < 0 { parts.append("at the back") } else if plot.y > 2 { parts.append("at the front") }
        if plot.x < 0 { parts.append("on the left") } else if plot.x > 4 { parts.append("on the right") }
        return parts.isEmpty ? "inside the café" : parts.joined(separator: ", ")
    }
}
