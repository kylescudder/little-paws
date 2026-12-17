import SwiftUI

/// Creative actions on the main actor: decorating history, layouts, favourites, the outside of the
/// café and the photo album. Economic rules stay in GameState; this layer records and saves.
extension GameStore {
    var creative: CreativeRecord { neighborhood.creative ?? CreativeRecord() }
    var album: PhotoAlbum { library.album(slot) }

    // MARK: Undo and redo

    /// Called on every save. Any change to the arrangement since the last save becomes one step.
    func trackDesign() {
        let current = DesignSnapshot(location: neighborhood.activeID, plots: game.plots, design: CafeDesign(game))
        defer { designBaseline = current }
        guard let previous = designBaseline, previous.location == current.location, previous.plots == current.plots else {
            designHistory = DesignHistory()
            return
        }
        if previous.design != current.design { designHistory.record(previous.design) }
    }
    var canUndo: Bool { !designHistory.past.isEmpty && game.phase == .preparation }
    var canRedo: Bool { !designHistory.future.isEmpty && game.phase == .preparation }
    func undoDesign() { stepDesign(back: true) }
    func redoDesign() { stepDesign(back: false) }
    private func stepDesign(back: Bool) {
        guard game.phase == .preparation, let target = back ? designHistory.past.last : designHistory.future.last else { return }
        let current = CafeDesign(game)
        do {
            // Every piece in an earlier arrangement is already owned, so a step never spends coins.
            try game.applyLayout(target, approvedCost: 0)
        } catch {
            message = error.localizedDescription
            return
        }
        if back { designHistory.past.removeLast(); designHistory.future.append(current) }
        else { designHistory.future.removeLast(); designHistory.past.append(current) }
        stopDecorating()
        designBaseline = DesignSnapshot(location: neighborhood.activeID, plots: game.plots, design: CafeDesign(game))
        save()
    }

    // MARK: Layouts and presets

    /// Applies a layout at the price the player confirmed. Any change in price cancels it.
    func applyLayout(_ design: CafeDesign, approvedCost: Int) {
        perform {
            do { try $0.applyLayout(design, approvedCost: approvedCost); return nil }
            catch { return error.localizedDescription }
        }
        stopDecorating()
    }
    func layoutNamed(_ name: String) -> SavedLayout? {
        let key = name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return creative.layouts.first { $0.name.lowercased() == key }
    }
    /// Saves this café's arrangement. A layout with the same name is replaced only when asked.
    @discardableResult func saveLayout(_ name: String, replacing: Bool = false) -> Bool {
        let title = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        var record = creative
        let layout = SavedLayout(name: title.isEmpty ? "Layout \(record.layouts.count + 1)" : title, design: CafeDesign(game))
        if let index = record.layouts.firstIndex(where: { $0.name.lowercased() == layout.name.lowercased() }) {
            guard replacing else { return false }
            record.layouts[index].design = layout.design
        } else {
            guard record.layouts.count < CreativeRecord.maxLayouts else {
                message = "You have \(CreativeRecord.maxLayouts) layouts. Delete one to make room."
                return false
            }
            record.layouts.append(layout)
        }
        neighborhood.creative = record
        save()
        return true
    }
    func deleteLayout(_ id: String) {
        var record = creative
        record.layouts.removeAll { $0.id == id }
        neighborhood.creative = record
        save()
    }

    // MARK: Favourites

    func isFavourite(_ id: String, look: FurnitureLook) -> Bool {
        creative.favourites.contains(FavouriteLook(furnitureID: id, look: look))
    }
    func toggleFavourite(_ id: String, look: FurnitureLook) {
        var record = creative
        let favourite = FavouriteLook(furnitureID: id, look: Furniture.find(id).validLook(style: look.style, palette: look.palette))
        if let index = record.favourites.firstIndex(of: favourite) { record.favourites.remove(at: index) }
        else {
            guard record.favourites.count < CreativeRecord.maxFavourites else {
                message = "Your favourites are full. Remove one to add another."
                return
            }
            record.favourites.insert(favourite, at: 0)
        }
        neighborhood.creative = record
        save()
    }

    // MARK: Outside

    func finishExterior(_ edit: (inout CafeExterior) -> Void) { perform { $0.finishExterior(edit) } }
    func placeOutside(_ id: String, spot: Int) { perform { $0.placeOutside(id, look: look(for: id), spot: spot) } }
    func storeOutside(spot: Int) { perform { $0.storeOutside(spot: spot); return nil } }

    // MARK: Album

    var photoCount: Int { creative.album.count }

    /// Saves a picture of the café to this slot's album. Photos never change the simulation.
    @discardableResult func takePhoto(outside: Bool, camera: CafeCamera, size: CGSize, caption: Bool) -> Bool {
        let text = "\(game.cafeName) · Day \(game.day) · \(season.rawValue)"
        let view = CafePhoto(store: self, camera: camera, outside: outside, caption: caption ? text : nil)
        return addMemory(view: view, size: size, memory: CafeMemory(kind: .photo, day: game.day, cafeName: game.cafeName, caption: text, taken: Date()))
    }
    /// At closing time the album keeps a picture of the whole café with the day's story.
    func recordDayMemory() {
        guard !creative.album.contains(where: { $0.kind == .day && $0.day == game.day && $0.cafeName == game.cafeName }) else { return }
        let visits = game.report.served
        let mood = switch weather.kind { case .clear: "clear"; case .cloudy: "cloudy"; case .rain: "rainy"; case .snow: "snowy"; case .windy: "breezy" }
        let caption = "Day \(game.day) at \(game.cafeName): \(visits) happy \(visits == 1 ? "visit" : "visits") on a \(mood) \(season.rawValue.lowercased()) day."
        let size = CGSize(width: 800, height: 450)
        let view = CafePhoto(store: self, camera: CafeCamera(zoom: CafePhoto.wholeCafeZoom(game: game, size: size)), outside: false, caption: caption)
        addMemory(view: view, size: size, memory: CafeMemory(kind: .day, day: game.day, cafeName: game.cafeName, caption: caption, taken: Date()))
    }
    @discardableResult private func addMemory(view: CafePhoto, size: CGSize, memory: CafeMemory) -> Bool {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = 2
        guard let data = renderer.uiImage?.pngData() else {
            message = "The photo couldn’t be developed. Please try again."
            return false
        }
        do { try album.write(data, id: memory.id) }
        catch {
            message = "The photo couldn’t be saved. Please check device storage."
            return false
        }
        var record = creative
        record.album.append(memory)
        // Keep the album a sensible size: the oldest picture of the same kind makes way.
        let limit = memory.kind == .day ? CreativeRecord.maxDayMemories : CreativeRecord.maxPhotos
        while record.album.filter({ $0.kind == memory.kind }).count > limit, let oldest = record.album.firstIndex(where: { $0.kind == memory.kind }) {
            album.delete(record.album.remove(at: oldest).id)
        }
        neighborhood.creative = record
        save()
        return true
    }
    func deleteMemory(_ id: String) {
        var record = creative
        record.album.removeAll { $0.id == id }
        neighborhood.creative = record
        album.delete(id)
        save()
    }
}
