import Foundation

enum SaveSlot: String, CaseIterable, Sendable {
    case first, second, third, sandbox
    var title: String {
        switch self {
        case .first: "Slot 1"
        case .second: "Slot 2"
        case .third: "Slot 3"
        case .sandbox: "Creative sandbox"
        }
    }
}

/// Slot one stays at the original URL. The selector contains only the last regular slot.
struct SaveLibrary {
    let original: URL
    var selector: URL { original.appendingPathExtension("continue") }
    var lastPlayed: SaveSlot {
        guard let name = try? String(contentsOf: selector, encoding: .utf8),
              let slot = SaveSlot(rawValue: name), slot != .sandbox else { return .first }
        return slot
    }
    func url(_ slot: SaveSlot) -> URL {
        slot == .first ? original : original.appendingPathExtension(slot.rawValue)
    }
    func backup(_ slot: SaveSlot) -> URL { url(slot).appendingPathExtension("previous") }

    func read(_ slot: SaveSlot) throws -> (Neighborhood, Data?) {
        let path = url(slot)
        guard FileManager.default.fileExists(atPath: path.path) else {
            guard !FileManager.default.fileExists(atPath: backup(slot).path) else { throw CocoaError(.fileNoSuchFile) }
            return (Neighborhood(), nil)
        }
        let data = try Data(contentsOf: path)
        return (try decode(data), data)
    }

    private func decode(_ data: Data) throws -> Neighborhood {
        let decoder = JSONDecoder()
        let world: Neighborhood
        if let decoded = try? decoder.decode(Neighborhood.self, from: data) {
            world = decoded
        } else {
            let legacy = try decoder.decode(GameState.self, from: data)
            guard legacy.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
            world = Neighborhood(legacy: legacy)
        }
        guard world.version == 2, world.locations.contains(where: { $0.id == world.activeID }),
              Set(world.locations.map(\.id)).count == world.locations.count,
              (0...GameState.dayLength).contains(world.tick) else { throw CocoaError(.fileReadCorruptFile) }
        for location in world.locations {
            let game = location.state
            guard location.regularVisits >= 0, (1...1_000_000_000).contains(game.day),
                  (0...GameState.dayLength).contains(game.tick),
                  game.owned.values.allSatisfy({ (0...1_000_000_000).contains($0) }) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            var plots = CafeRoom.original
            for plot in game.extraPlots ?? [] {
                guard CafeRoom.problem(buying: plot, owned: plots) == nil else { throw CocoaError(.fileReadCorruptFile) }
                plots.insert(plot)
            }
            guard game.furniture.allSatisfy({ game.contains(column: $0.column, row: $0.row) }),
                  game.exterior?.isValid ?? true else {
                throw CocoaError(.fileReadCorruptFile)
            }
        }
        return world
    }

    /// Photos for one slot live beside the save, so slots and the sandbox never share an album.
    func album(_ slot: SaveSlot) -> PhotoAlbum {
        let name = original.deletingPathExtension().lastPathComponent + "-album"
        return PhotoAlbum(directory: original.deletingLastPathComponent().appending(path: name).appending(path: slot.rawValue))
    }
    /// The last café replaced with Start over, kept once per slot in case of a mistaken tap.
    func replaced(_ slot: SaveSlot) -> URL { url(slot).appendingPathExtension("replaced") }

    /// Empties a slot after the player confirms. The old save is set aside, never merged.
    func reset(_ slot: SaveSlot) throws {
        let fm = FileManager.default
        let destination = url(slot)
        if fm.fileExists(atPath: destination.path) {
            try? fm.removeItem(at: replaced(slot))
            try fm.moveItem(at: destination, to: replaced(slot))
        }
        try? fm.removeItem(at: backup(slot))
        album(slot).removeAll()
    }

    /// Never replace a file that changed since loading, even if it was empty on first launch.
    func write(_ world: Neighborhood, slot: SaveSlot, previous: Data?) throws -> Data {
        let data = try JSONEncoder().encode(world)
        let destination = url(slot)
        if let previous {
            guard try Data(contentsOf: destination) == previous else { throw CocoaError(.fileWriteFileExists) }
            try previous.write(to: backup(slot), options: .atomic)
            try data.write(to: destination, options: .atomic)
        } else {
            try data.write(to: destination, options: .withoutOverwriting)
            try data.write(to: backup(slot), options: .atomic)
        }
        return data
    }

    func canRestore(_ slot: SaveSlot) -> Bool {
        (try? decode(Data(contentsOf: backup(slot)))) != nil
    }

    func restore(_ slot: SaveSlot) throws {
        guard (try? read(slot)) == nil else { throw CocoaError(.fileWriteFileExists) }
        let data = try Data(contentsOf: backup(slot))
        _ = try decode(data)
        let destination = url(slot)
        if FileManager.default.fileExists(atPath: destination.path) {
            try FileManager.default.copyItem(at: destination, to: destination.appendingPathExtension(UUID().uuidString))
        }
        try data.write(to: destination, options: .atomic)
    }

    #if DEBUG
    func clearFixtures() {
        for slot in SaveSlot.allCases {
            for path in [url(slot), backup(slot), replaced(slot)] { try? FileManager.default.removeItem(at: path) }
            album(slot).removeAll()
        }
        try? FileManager.default.removeItem(at: selector)
    }
    #endif
}
