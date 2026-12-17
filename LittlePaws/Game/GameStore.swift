import SwiftUI
import OSLog

@MainActor @Observable final class GameStore {
    var neighborhood: Neighborhood
    var game: GameState {
        get { neighborhood.activeGame }
        set { neighborhood.activeGame = newValue }
    }
    private(set) var calendarDate: Date
    #if DEBUG
    var sceneryDateOverride: Date?
    var reduceMotionForTesting = false
    /// UI journeys on slow simulators stretch each service tick so brief moments, such as a guest
    /// collecting a takeaway, outlast the gap between accessibility snapshots.
    var secondsPerServiceTick = 1.0
    #endif
    private var secondsPerTick: Double {
        #if DEBUG
        return secondsPerServiceTick
        #else
        return 1
        #endif
    }
    var season: CafeSeason {
        #if DEBUG
        if let sceneryDateOverride { return CafeSeason(date: sceneryDateOverride) }
        #endif
        return CafeSeason(date: calendarDate)
    }
    var weather: CafeWeather { neighborhood.weather ?? CafeWeather(seed: 17, season: season) }
    private var serviceStart = 0.0
    private var serviceUpdate = Date.distantPast
    var paused = false {
        willSet {
            guard paused != newValue, neighborhood.phase == .service else { return }
            let now = Date()
            if newValue {
                if neighborhood.pausedServiceTime == nil { neighborhood.pausedServiceTime = serviceTime(at: now) }
            } else {
                serviceStart = serviceTime(at: now)
                serviceUpdate = now
                neighborhood.pausedServiceTime = nil
            }
        }
    }

    /// Interpolate only between completed ticks. The clock can never invent a sale
    /// or progress while the app is away, even after a delayed timer callback.
    func serviceTime(at date: Date) -> Double {
        let end = Double(neighborhood.tick)
        if paused { return neighborhood.pausedServiceTime ?? end }
        let fraction = min(1, max(0, date.timeIntervalSince(serviceUpdate) / secondsPerTick))
        return serviceStart + (end - serviceStart) * fraction
    }

    var speed = 1
    var message: String?
    var selectedFurniture: String?
    var removing = false
    /// Restyle mode: tap a placed piece, then change its style and colour from the dock.
    var restyling = false
    var restyleTarget: String?
    /// The look the player last chose for each catalogue piece, used for previews and placing.
    var chosenLooks: [String: FurnitureLook] = [:]
    var isDecorating: Bool { selectedFurniture != nil || removing || restyling }
    var saveWarning: String?
    private(set) var hasStarted = false
    var location: CafeLocation { neighborhood.locations[neighborhood.activeIndex] }
    let library: SaveLibrary
    private(set) var slot: SaveSlot = .first
    private var lastSave: Data?
    var sandbox: Bool { slot == .sandbox }
    // Replenish after each transaction. Even a full street of purchases fits within this allowance.
    let creativePurse = 1_000_000
    /// Decorating undo and redo for the café on screen. Not saved: a relaunch starts fresh.
    var designHistory = DesignHistory()
    var designBaseline: DesignSnapshot?
    private let logger = Logger(subsystem: "uk.co.kylescudder.littlepaws", category: "Save")
    init(saveURL: URL? = nil, date: Date = Date()) {
        calendarDate = date
        library = SaveLibrary(original: saveURL ?? URL.documentsDirectory.appending(path: "little-paws-v1.json"))
        neighborhood = Neighborhood()
        let preferred = library.lastPlayed
        if !selectSlot(preferred) {
            slot = preferred
            saveWarning = "This save could not be read. It has been kept on disk. Open Save slots to recover it or choose another café."
            message = nil
        }
    }

    @discardableResult func selectSlot(_ target: SaveSlot, restore: Bool = false) -> Bool {
        if hasStarted && saveWarning == nil && !save() { return false }
        do {
            if restore { try library.restore(target) }
            let (world, bytes) = try library.read(target)
            slot = target
            neighborhood = world
            lastSave = bytes
            hasStarted = bytes != nil
            saveWarning = nil
            message = nil
            stopDecorating()
            chosenLooks = [:]
            speed = 1
            if sandbox { neighborhood.coins = creativePurse }
            prepareLoadedGame(date: calendarDate)
            designHistory = DesignHistory()
            designBaseline = nil
            trackDesign()
            return true
        } catch {
            message = "Couldn’t load this café. Your other saves are safe."
            logger.error("Save load failed: \(error.localizedDescription)")
            return false
        }
    }

    private func prepareLoadedGame(date: Date) {
        if neighborhood.weather == nil {
            let parts = Calendar.current.dateComponents([.year,.month,.day], from: date)
            let seed = (parts.year ?? 2026) * 10000 + (parts.month ?? 1) * 100 + (parts.day ?? 1)
            neighborhood.weather = CafeWeather(seed: UInt64(max(0,seed)), season: CafeSeason(date: date))
        }
        neighborhood.weather?.adapt(to:CafeSeason(date:date))
        neighborhood.migrateLegacyStaff()
        neighborhood.migrateLegacyDecor()
        // Older saves collect stamps and thank-you cards they have already earned, once.
        neighborhood.recordVillageProgress()
        paused = neighborhood.phase == .service
    }
    func enterCafe() {
        refreshCalendar()
        if !hasStarted {
            hasStarted = true
            if !sandbox, game.day == 1, game.phase == .preparation {
                neighborhood.firstDayGuide = FirstDayGuide()
            }
            save()
        }
        if !sandbox, saveWarning == nil, lastSave != nil, library.lastPlayed != slot {
            do { try slot.rawValue.write(to: library.selector, atomically: true, encoding: .utf8) }
            catch { message = "Continue couldn’t be updated. Find this café in Save slots." }
        }
    }
    /// Leaving the sandbox returns to the last regular café, so Continue never opens the sandbox.
    func leaveSandbox() {
        guard sandbox else { return }
        let regular = library.lastPlayed
        if !selectSlot(regular) {
            slot = regular
            neighborhood = Neighborhood()
            hasStarted = false
            saveWarning = "This save could not be read. It has been kept on disk. Open Save slots to recover it or choose another café."
        }
    }
    /// Empties a slot the player has confirmed, then opens it fresh. Other slots are untouched.
    @discardableResult func startOver(_ target: SaveSlot) -> Bool {
        if target != slot, hasStarted, saveWarning == nil, !save() { return false }
        do { try library.reset(target) }
        catch {
            message = "That slot couldn’t be cleared. Your saves are unchanged."
            logger.error("Slot reset failed: \(error.localizedDescription)")
            return false
        }
        if target == slot { hasStarted = false; saveWarning = nil; lastSave = nil }
        return selectSlot(target)
    }
    func visitedPanel(_ panel: GamePanel) {
        guard game.phase == .preparation, var guide = neighborhood.firstDayGuide,
              let topic = FirstDayGuide.Topic.allCases.first(where: { $0.panel == panel }),
              guide.visited.insert(topic).inserted else { return }
        neighborhood.firstDayGuide = guide
        save()
    }
    func skipTutorial() {
        neighborhood.firstDayGuide = nil
        save()
    }
    func refreshCalendar(_ date: Date = Date()) {
        if !Calendar.current.isDate(date, inSameDayAs: calendarDate) {
            calendarDate = date
            let previous = neighborhood.weather
            neighborhood.weather?.adapt(to:season)
            if previous != neighborhood.weather { save() }
        }
    }
    @discardableResult func save() -> Bool {
        trackDesign()
        guard saveWarning == nil else { return false }
        if sandbox { neighborhood.coins = creativePurse }
        do {
            lastSave = try library.write(neighborhood, slot: slot, previous: lastSave)
            return true
        }
        catch {
            message = "Your café could not be saved. Please check device storage."
            logger.error("Save failed: \(error.localizedDescription)")
            return false
        }
    }
    func perform(_ action: (inout GameState) -> String?) {
        var current = game
        if let error = action(&current) { message = error }
        game = current
        save()
    }
    func manage(_ action: (inout Neighborhood) -> String?) {
        if let error = action(&neighborhood) { message = error }
        save()
    }
    func visit(_ id: String) {
        manage { $0.visit(id) }
        stopDecorating()
    }
    func stopDecorating() {
        selectedFurniture = nil
        removing = false
        restyling = false
        restyleTarget = nil
    }
    func startPlacing(_ id: String) { stopDecorating(); selectedFurniture = id }
    func startRemoving() { stopDecorating(); removing = true }
    func startRestyling() { stopDecorating(); restyling = true }
    func look(for id: String) -> FurnitureLook {
        let item = Furniture.find(id)
        return item.validLook(style: chosenLooks[id]?.style, palette: chosenLooks[id]?.palette)
    }
    func choose(_ look: FurnitureLook, for id: String) { chosenLooks[id] = Furniture.find(id).validLook(style: look.style, palette: look.palette) }
    var restyleTargetPiece: PlacedFurniture? { game.furniture.first { $0.id == restyleTarget } }
    /// Restyling a placed piece is free and also remembers the look for the next one placed.
    func restyle(_ look: FurnitureLook) {
        guard let target = restyleTargetPiece else { return }
        perform { $0.restyle(target.id, look: look) }
        choose(look, for: target.furnitureID)
    }
    func buy(_ id: String) {
        let before = game.owned[id, default: 0]
        perform { $0.buy(id) }
        if game.owned[id, default: 0] > before { startPlacing(id) }
    }
    func hire(_ id: String) { manage { $0.hire(id) } }
    func tick() {
        guard !paused, neighborhood.phase == .service else { return }
        if secondsPerTick > 1, Date().timeIntervalSince(serviceUpdate) < secondsPerTick - 0.5 { return }
        serviceStart = Double(neighborhood.tick)
        serviceUpdate = Date()
        neighborhood.advance(speed)
        if neighborhood.phase == .review { recordDayMemory() }
        if neighborhood.tick % 5 == 0 || neighborhood.phase == .review { save() }
    }
    func open() {
        manage { $0.openDay() }
        if neighborhood.phase == .service { paused = false }
    }
    func toggleServicePause() {
        paused.toggle()
        if !paused, neighborhood.firstDayGuide?.serviceLesson == .pause {
            neighborhood.firstDayGuide?.serviceLesson = .speed
        }
        save()
    }
    func cycleServiceSpeed() {
        speed = speed == 1 ? 2 : speed == 2 ? 4 : 1
        if let guide = neighborhood.firstDayGuide, guide.serviceLesson != .done {
            neighborhood.firstDayGuide?.serviceLesson = .done
            save()
        }
    }
    func nextDay() { refreshCalendar(); neighborhood.nextDay(season: season); paused = false; save() }
    func place(column: Int, row: Int) {
        if removing {
            if let item = game.furniture.first(where: { $0.column == column && $0.row == row }) { game.storeFurniture(item.id); save() }
        } else if restyling {
            restyleTarget = game.furniture.first(where: { $0.column == column && $0.row == row })?.id ?? restyleTarget
        } else if let selectedFurniture {
            perform { $0.place(selectedFurniture, look: look(for: selectedFurniture), column: column, row: row) }
            if game.owned[selectedFurniture, default: 0] == 0 { self.selectedFurniture = nil }
        }
    }
}
