import Foundation

/// A read-only staging of the last few batches. Rebuilt on game changes, outside
/// TimelineView. All routes use the same floor coordinates as placement and taps.
struct ServicePlan {
    typealias Tile = CafeLayout.Tile

    struct Visit {
        let batch: ServiceBatch
        let index: Int
        let table: Tile?
        let seat: CGPoint
        let path: [CGPoint]
        let server: String?
        let delivery: [CGPoint]
        let paired: Bool

        var fulfilled: Bool { server != nil }
        var companion: Bool { paired && delivery.isEmpty }
        /// Served at the counter in a paper cup or bag and carried out, never seated.
        var takeaway: Bool { fulfilled && table == nil }

    }

    struct Station {
        let cat: CatStaff
        let tile: Tile
        var point: CGPoint { tile.floorPoint }
    }

    private(set) var visits = [Visit]()
    private(set) var stations = [Station]()
    struct ActivityArrival {
        let id: String
        let start: Double
        let path: [CGPoint]
    }
    private(set) var arrivals = [ActivityArrival]()
    let open: Bool
    let activities: [FurnitureActivity]

    init(_ game: GameState, layout: CafeLayout, operating: Bool, weather: WeatherKind,
         neighbours: [CafeLocation.NeighbourTable] = []) {
        open = game.phase == .service && operating
        let floor = ServiceFloor(game, layout, weather: weather)
        activities = floor.activities
        guard game.phase != .service || operating else { return }
        let staff = game.staff.filter { !$0.resting }
        // If a dense layout cuts off the kitchen, run tray service from the front aisle.
        for (i, cat) in staff.enumerated() {
            let back = Tile(column: open ? i : 2 + i, row: 1)
            let tile = floor.fromDoor[back] == nil ? Tile(column: i, row: 5) : back
            stations.append(Station(cat: cat, tile: tile))
        }
        guard open else { return }

        for group in activities where group.sleeper == nil {
            for (index, place) in group.places.enumerated() {
                let tile = Tile(column: place.column, row: place.row)
                guard let approach = tile.adjacent.first(where: { floor.fromDoor[$0] != nil }) else { continue }
                let anchor = layout.anchor(column: tile.column, row: tile.row)
                let seat = ServiceFloor.Seat(approach: approach, point: CGPoint(x: anchor.x, y: anchor.y + 8))
                arrivals.append(.init(id: place.id, start: Double(group.kind.arrival) + Double(index) * 0.6,
                                      path: floor.arrival(at: seat)))
            }
        }
        for batch in game.serviceBatches ?? [] {
            let wave = batch.tick / 8
            // Reserve a favourite table before the preceding group arrives.
            // Older visits must keep the same seat while they finish leaving.
            var places = floor.places.filter { place in
                !neighbours.contains { table in
                    table.guest.arrival <= batch.tick + 8 && place.tile == Tile(column: table.column, row: table.row)
                }
            }
            if !places.isEmpty {
                let split = (wave + game.day) % places.count
                places = Array(places[split...] + places[..<split])
                if weather == .rain { places.sort { $0.windowDistance < $1.windowDistance } }
            }
            let role = batch.pastry ? "Baker" : "Barista"
            var team = stations.sorted { $0.cat.role == role && $1.cat.role != role }
            let served = batch.served - (batch.neighbourServed == true ? 1 : 0)
            let missed = batch.missed - (batch.neighbourServed == false ? 1 : 0)
            var remaining = served
            var counterFree = true
            // One tray per worker, with two orders on a shared table. At high
            // throughput we show a sample of the batch, never speculative sales.
            while remaining > 0, !team.isEmpty {
                // On dry days a drink sometimes goes out to go. When the seats
                // run out, the overflow collects from the counter instead.
                let dry = weather != .rain && weather != .snow
                let toGo = counterFree && dry && !batch.pastry && remaining == served && (wave + game.day) % 3 == 0
                guard toGo || !places.isEmpty || counterFree else { break }
                let worker = team.removeFirst()
                let place = toGo || places.isEmpty ? floor.pickup : places.removeFirst()
                if place.tile == nil { counterFree = false }
                let pair = remaining >= 2 && place.seats.count == 2 && (wave % 2 == 1 || remaining > team.count + 1)
                let coworkers = stations.filter { $0.cat.id != worker.cat.id }.map(\.tile)
                let delivery = floor.delivery(from: worker.tile, to: place, avoiding: coworkers)
                for i in 0..<(pair ? 2 : 1) {
                    let seat = place.seats[i]
                    let index = served - remaining
                    visits.append(Visit(batch: batch, index: index, table: place.tile, seat: seat.point,
                                        path: floor.arrival(at: seat), server: worker.cat.id,
                                        delivery: i == 0 ? delivery : [], paired: pair))
                    remaining -= 1
                }
            }
            if missed > 0 {
                let seat = ServiceFloor.Seat(approach: Tile(column: 9, row: 5), point: Tile(column: 9, row: 5).floorPoint)
                visits.append(Visit(batch: batch, index: served, table: nil, seat: seat.point,
                                    path: floor.arrival(at: seat), server: nil, delivery: [], paired: false))
            }
        }
    }
}

extension CafeLayout.Tile {
    var floorPoint: CGPoint { .init(x: CafeLayout.x(column) + 22, y: CafeLayout.y(row) + 23) }
    var adjacent: [Self] {
        [.init(column: column, row: row - 1), .init(column: column - 1, row: row),
         .init(column: column + 1, row: row), .init(column: column, row: row + 1)]
    }
}

struct ServiceFloor {
    typealias Tile = CafeLayout.Tile
    struct Seat {
        let approach: Tile
        let point: CGPoint
        var outdoors = false
    }
    struct Place {
        let tile: Tile?
        let seats: [Seat]
        let windowDistance: Double
        let handoff: [Tile]
    }
    let walkable: Set<Tile>
    let fromDoor: [Tile: Tile]
    let places: [Place]
    let pickup: Place
    static let door = Tile(column: 7, row: CafeLayout.doorRow)

    let activities: [FurnitureActivity]

    init(_ game: GameState, _ layout: CafeLayout, weather: WeatherKind) {
        var floor = layout.tiles.subtracting(layout.walls.keys)
        for piece in game.furniture where piece.item.category != .rugs {
            floor.remove(Tile(column: piece.column, row: piece.row))
        }
        walkable = floor
        let reached = Self.routes(from: Self.door, on: floor)
        fromDoor = reached
        // Two places to wait at the counter, so friends getting coffee to go stand side by side.
        let counter = Tile(column: 6, row: 5), spot = counter.floorPoint
        pickup = Place(tile: nil, seats: [Seat(approach: counter, point: spot),
                                          Seat(approach: counter, point: CGPoint(x: spot.x + 16, y: spot.y))],
                       windowDistance: .infinity, handoff: [Tile(column: 5, row: 5)])

        let groups = game.arrangements(weather: weather, reachable: Set(reached.keys))
        activities = groups
        let reserved = Set(game.readingNooks.map(\.id) + groups.flatMap(\.places).map(\.id))
        places = game.furniture.compactMap { piece -> Place? in
            if piece.furnitureID == "garden-table" {
                let tile = Tile(column: piece.column, row: piece.row)
                guard CafeLayout.garden.contains(tile) else { return nil }
                let at = CafeLayout.gardenAnchor(tile)
                let seats = [-16.0, 16.0].map {
                    Seat(approach: Self.door, point: CGPoint(x: at.x + $0, y: at.y + 8), outdoors: true)
                }
                return Place(tile: tile, seats: seats, windowDistance: .infinity, handoff: [Self.door])
            }
            let table = piece.item.category == .tables
            guard (table || piece.item.category == .chairs), !reserved.contains(piece.id),
                  layout.contains(piece.column, piece.row), !layout.isWall(piece.column, piece.row) else { return nil }
            let tile = Tile(column: piece.column, row: piece.row)
            let center = tile.floorPoint
            let approaches = tile.adjacent.filter { reached[$0] != nil }
            guard let first = approaches.first else { return nil }
            var seats = [Seat]()
            if table {
                // The side stools in the table art sit on the tile edges.
                for side in [-1, 1] {
                    let beside = Tile(column: tile.column + side, row: tile.row)
                    if reached[beside] != nil {
                        seats.append(Seat(approach: beside, point: CGPoint(x: center.x + Double(side * 21), y: center.y)))
                    }
                }
            } else {
                seats.append(Seat(approach: first, point: center))
            }
            guard !seats.isEmpty else { return nil }
            let distance: Double = layout.windows.map { window -> Double in
                hypot(Double(center.x) - (window.x + 29.5), Double(center.y) - (window.dy + 94))
            }.min() ?? Double.infinity
            return Place(tile: tile, seats: seats, windowDistance: distance, handoff: approaches)
        }.sorted { ($0.seats[0].point.y, $0.seats[0].point.x) < ($1.seats[0].point.y, $1.seats[0].point.x) }
    }

    /// A predecessor tree also rules out disconnected islands and enclosed furniture.
    private static func routes(from start: Tile, on floor: Set<Tile>) -> [Tile: Tile] {
        var queue = [start], previous = [start: start]
        var index = 0
        while index < queue.count {
            let current = queue[index]
            index += 1
            for next in current.adjacent where floor.contains(next) && previous[next] == nil {
                previous[next] = current
                queue.append(next)
            }
        }
        return previous
    }

    private func path(to goal: Tile, via previous: [Tile: Tile]) -> [CGPoint] {
        var point = goal, result = [point.floorPoint]
        while let parent = previous[point], parent != point {
            result.append(parent.floorPoint)
            point = parent
        }
        return result.reversed()
    }

    func arrival(at seat: Seat) -> [CGPoint] {
        let step = CGPoint(x: Self.door.floorPoint.x, y: 302)
        if seat.outdoors {
            return [step, CGPoint(x: seat.point.x, y: step.y), seat.point]
        }
        return [step] + path(to: seat.approach, via: fromDoor) + [seat.point]
    }

    func delivery(from station: Tile, to place: Place, avoiding coworkers: [Tile]) -> [CGPoint] {
        // Prefer an unoccupied aisle. A staff station is passable in a narrow layout.
        for floor in [walkable.subtracting(coworkers), walkable] {
            let tree = Self.routes(from: station, on: floor)
            let paths = place.handoff.filter { tree[$0] != nil }.map { path(to: $0, via: tree) }
            if let shortest = paths.min(by: { $0.count < $1.count }) {
                if let tile = place.tile, CafeLayout.garden.contains(tile) {
                    let at = CafeLayout.gardenAnchor(tile)
                    return shortest + [CGPoint(x: Self.door.floorPoint.x, y: 302),
                                       CGPoint(x: at.x, y: 302), CGPoint(x: at.x, y: at.y - 10)]
                }
                return shortest
            }
        }
        return [station.floorPoint]
    }
}
