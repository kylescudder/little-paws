import SwiftUI

enum CafeInteraction { case background, menu, team, pantry, neighbour(Neighbour) }

struct CafeCamera: Equatable {
    var offset: CGSize = .zero
    var zoom: CGFloat = 1
}

struct CafeScene: View {
    @Bindable var store: GameStore
    @Binding var camera: CafeCamera
    var onRoomTap: (CafeInteraction) -> Void
    @GestureState private var drag: CGSize = .zero
    @GestureState private var magnification: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var motionIsReduced: Bool {
        #if DEBUG
        if store.reduceMotionForTesting { return true }
        #endif
        return reduceMotion
    }
    var body: some View {
        GeometryReader { geometry in
            let layout = CafeLayout(store.game, placingGarden: store.selectedFurniture == "garden-table")
            let service = ServicePlan(store.game, layout: layout, operating: store.location.operating, weather: store.weather.kind,
                                      neighbours: store.location.neighbourReservations)
            let bounds = layout.bounds
            let sceneWidth = bounds.width, sceneHeight = bounds.height
            let (fill, raise) = Self.framing(layout: layout, service: service, size: geometry.size)
            // A bigger café can be pinched out far enough to see the whole room at once.
            let minZoom = min(0.85, min(geometry.size.width / sceneWidth, geometry.size.height / sceneHeight) / fill)
            let scale = fill * camera.zoom * magnification
            let pan = Self.panLimit(room: CGSize(width: sceneWidth * fill, height: sceneHeight * fill), screen: geometry.size)
            let origin = Self.origin(room: CGSize(width: sceneWidth * scale, height: sceneHeight * scale), screen: geometry.size,
                                     raise: raise, offset: camera.offset, drag: drag)
            TimelineView(.animation(minimumInterval: service.open ? 1.0/12 : 0.25,
                                    paused: motionIsReduced || (store.paused && store.game.phase == .service))) { timeline in
                let time = sceneTime(timeline.date)
                let frame = service.frame(at: time, reduced: motionIsReduced)
                Canvas { context, _ in
                    var ctx = context
                    ctx.translateBy(x: origin.x, y: origin.y)
                    ctx.scaleBy(x: scale, y: scale)
                    ctx.translateBy(x: -bounds.minX, y: -bounds.minY)
                    draw(PixelPainter(context: ctx), layout: layout, time: motionIsReduced ? 0 : time, frame: frame, activities: service.activities)
                }
            }
            .overlay(alignment: .top) {
                ActivityFeedback(store: store).padding(.top, 62)
            }
            .background(Color(hex: "C2CCA5"))
            .clipped()
            .contentShape(Rectangle())
            .onTapGesture { point in
                let scenePoint = CGPoint(x: (point.x-origin.x)/scale + bounds.minX, y: (point.y-origin.y)/scale + bounds.minY)
                if store.isDecorating {
                    if let tile = layout.tile(at: scenePoint) { store.place(column: tile.column, row: tile.row) }
                } else { onRoomTap(interaction(at: scenePoint, layout: layout, service: service)) }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 10)
                    .updating($drag) { value, state, _ in state = value.translation }
                    .onEnded { value in
                        camera.offset.width = min(pan.width, max(-pan.width, camera.offset.width + value.translation.width))
                        camera.offset.height = min(pan.height, max(-pan.height, camera.offset.height + value.translation.height))
                    }
            )
            .simultaneousGesture(
                MagnificationGesture()
                    .updating($magnification) { value, state, _ in state = value }
                    .onEnded { value in camera.zoom = min(1.8, max(minZoom, camera.zoom * value)) }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("cafeFloor")
            .accessibilityActions {
                ForEach(store.location.seatedNeighbours) { guest in
                    Button("Visit \(guest.name)") { onRoomTap(.neighbour(guest)) }
                }
                if let id = store.selectedFurniture {
                    ForEach(layout.suggestedTiles(for: id, game: store.game), id: \.self) { tile in
                        Button("Place at column \(tile.column), row \(tile.row)") { store.place(column: tile.column, row: tile.row) }
                    }
                }
                if store.removing || store.restyling {
                    ForEach(store.game.furniture) { piece in
                        Button("\(store.removing ? "Store" : "Restyle") \(piece.item.name) at column \(piece.column), row \(piece.row)") {
                            store.place(column: piece.column, row: piece.row)
                        }
                    }
                }
                Button("Manage menu") { onRoomTap(.menu) }
                Button("Meet the cats") { onRoomTap(.team) }
                Button("Check pantry") { onRoomTap(.pantry) }
            }
            .accessibilityLabel(floorLabel(service))
            .accessibilityValue(service.open ? service.frame(at: sceneTime(.now), reduced: motionIsReduced).description(menu: store.game.menu) : "")
            .accessibilityHint(floorHint)
        }
    }
    // Kept out of `body`: Xcode 26 can't type-check the view with these expressions inline.
    private func floorLabel(_ service: ServicePlan) -> String {
        let game = store.game
        let nooks = game.readingNooks.count
        let room = "\(game.cafeName) café floor, \(game.seats) seats, \(game.furniture.count) decorations, \(nooks) reading \(nooks == 1 ? "nook" : "nooks")"
        let outside = ", \(store.season.rawValue), \(store.weather.kind.label) outside\(patioLabel)"
        let guests = store.location.seatedNeighbours.map(\.name).joined(separator: ", ")
        let visiting = guests.isEmpty ? "" : ", visiting " + guests
        return room + outside + visiting + service.activityDescription(game, operating: store.location.operating)
    }
    private var floorHint: String {
        if store.restyling { return "Tap a piece in your café to restyle it" }
        if store.removing { return "Tap a piece to store it" }
        guard let selected = store.selectedFurniture else {
            return "Drag to look around, pinch to zoom. Choose Decorate to arrange furniture"
        }
        return Furniture.find(selected).activityHint ?? "Tap an empty floor tile to place your furniture"
    }
    /// The furthest the room can be dragged each way, reaching every corner of one bigger than the screen.
    private static func panLimit(room: CGSize, screen: CGSize) -> CGSize {
        let width = max(screen.width * 0.45, (room.width - screen.width) / 2 + screen.width * 0.25)
        let height = max(screen.height * 0.5, (room.height - screen.height) / 2 + screen.height * 0.25)
        return CGSize(width: width, height: height)
    }
    private static func origin(room: CGSize, screen: CGSize, raise: CGFloat, offset: CGSize, drag: CGSize) -> CGPoint {
        let x: CGFloat = (screen.width - room.width) / 2 + offset.width + drag.width
        let y: CGFloat = (screen.height - room.height) / 2 - raise + offset.height + drag.height
        return CGPoint(x: x, y: y)
    }
    private var patioLabel: String {
        let game = store.game
        guard !game.patioTables.isEmpty else { return "" }
        let seated = store.location.operating || game.phase == .review ? game.seatedPatioTables(weather: store.weather.kind) : 0
        return ", \(seated) of \(game.patioTables.count) patio \(game.patioTables.count == 1 ? "table" : "tables") in use"
    }
    /// How the room fills a view, shared with photo mode so a picture frames exactly what the player sees.
    static func framing(layout: CafeLayout, service: ServicePlan, size: CGSize) -> (fill: CGFloat, raise: CGFloat) {
        let bounds = layout.bounds
        let roomFill = max(size.width / bounds.width, size.height / bounds.height)
        // Keep the door and the front tables above the dock while watching service.
        let overview = layout.showsGarden || (service.open && !service.activities.isEmpty)
        let focusBottom: CGFloat = layout.showsGarden ? 350 : 276
        let preferred = service.open ? min(roomFill, size.height / 310) : roomFill
        let fill = overview ? min(roomFill, max(100, size.height - 144) / (focusBottom - 58)) : preferred
        let doorstep = size.height / 2 + (300 - bounds.midY) * fill
        let raise = overview ? size.height / 2 + (focusBottom - bounds.midY) * fill - size.height + 94
            : service.open ? max(0, doorstep - size.height + 72) : 0
        return (fill, raise)
    }
    /// Develops a photo of this room at the moment on screen, so a picture shows exactly this café.
    func drawPhoto(_ p: PixelPainter, layout: CafeLayout, service: ServicePlan) {
        let time = sceneTime(.now)
        draw(p, layout: layout, time: motionIsReduced ? 0 : time, frame: service.frame(at: time, reduced: motionIsReduced), activities: service.activities)
    }
    private func sceneTime(_ date: Date) -> Double {
        if store.game.phase == .service { return motionIsReduced ? Double(store.game.tick) : store.serviceTime(at: date) }
        return motionIsReduced ? 0 : date.timeIntervalSinceReferenceDate
    }
    private func interaction(at point: CGPoint, layout: CafeLayout, service: ServicePlan) -> CafeInteraction {
        for table in store.location.neighbourTables {
            let at = layout.anchor(column: table.column, row: table.row)
            if CGRect(x: at.x - 21, y: at.y - (table.row == 4 ? 48 : 23), width: 42, height: 37).contains(point) {
                return .neighbour(table.guest)
            }
        }
        for entry in service.frame(at: sceneTime(.now), reduced: motionIsReduced).staff {
            if CGRect(x: entry.point.x-16, y: entry.point.y-29, width: 32, height: 32).contains(point) { return .team }
        }
        for group in service.activities where group.sleeper != nil {
            let at = layout.anchor(column: group.host.column, row: group.host.row)
            if CGRect(x: at.x-20, y: at.y-16, width: 40, height: 32).contains(point) { return .team }
        }
        if CGRect(x: 83, y: 88, width: 30, height: 29).contains(point) { return .pantry }
        if CGRect(x: 31, y: 91, width: 82, height: 54).contains(point) { return .menu }
        for piece in store.game.furniture where piece.item.category == .boards {
            let at = layout.anchor(column: piece.column, row: piece.row)
            if CGRect(x: at.x-23, y: at.y-30, width: 46, height: 42).contains(point) { return .menu }
        }
        return .background
    }
    private func draw(_ p: PixelPainter, layout: CafeLayout, time: TimeInterval, frame: ServiceFrame, activities: [FurnitureActivity]) {
        let game = store.game
        let season = store.season
        let weather = store.weather
        let evening = game.phase == .service || game.phase == .review ? max(0,Double(game.tick)/Double(GameState.dayLength)-0.4) : 0
        let b = layout.bounds
        let cells = layout.tiles.map { (tile: $0, rect: layout.cell($0)) }
        p.outdoors(in:CGRect(x:b.minX-250,y:b.minY-160,width:b.width+500,height:b.height+320),season:season,weather:weather,time:time,evening:evening)
        if let outside = game.exterior { p.sceneExterior(outside,layout:layout,season:season,foreground:false) }
        // The outside walls take the façade paint; cafés that never chose one keep their walnut.
        let facade = (game.exterior?.facade ?? .walnut).tones
        // The building follows the room's outline: a soft shadow, a dark frame, then a warm lining.
        for cell in cells { let r = cell.rect; p.rect(r.minX-6,r.minY+3,r.width+18,r.height+7,"9B9D78") }
        for cell in cells { let r = cell.rect; p.rect(r.minX-10,r.minY-10,r.width+20,r.height+12,"67432E") }
        for cell in cells { let r = cell.rect; p.rect(r.minX-5,r.minY-5,r.width+10,r.height+1,"E8BD7C") }
        let faces = layout.walls.values.map { CGRect(x:CafeLayout.x($0.tile.column),y:$0.top,width:44,height:$0.bottom-$0.top) }
        if let first = faces.first {
            var ctx = p.context
            ctx.clip(to: Path { path in faces.forEach { path.addRect($0) } })
            PixelPainter(context:ctx).wallSurface(game.wall,in:faces.dropFirst().reduce(first) { $0.union($1) })
        }
        for wall in layout.walls.values {
            let x = CafeLayout.x(wall.tile.column)
            p.rect(x,wall.bottom-6,44,6,"A27143"); p.rect(x,wall.bottom-2,44,3,"795234")
        }
        let floors = layout.tiles.map { CGRect(x:CafeLayout.x($0.column),y:CafeLayout.y($0.row),width:44,height:31) }
        if let first = floors.first {
            var ctx = p.context
            ctx.clip(to: Path { path in floors.forEach { path.addRect($0) } })
            PixelPainter(context:ctx).floorSurface(game.floor,in:floors.dropFirst().reduce(first) { $0.union($1) })
        }
        // Deep wooden window frames shelter the café from the changing garden.
        for window in layout.windows {
            let x = window.x
            var ctx = p.context
            ctx.translateBy(x: 0, y: window.dy)
            let p = PixelPainter(context: ctx)
            p.rect(x-3,41,65,53,"624632")
            p.rect(x-1,43,61,49,"B27C48")
            p.outdoors(in:CGRect(x:x+3,y:46,width:53,height:41),season:season,weather:weather,time:time,evening:evening)
            p.rect(x+27,45,3,43,"E8D5AD"); p.rect(x+3,65,53,2,"E8D5AD")
            p.rect(x+30,46,1,40,"88765F"); p.rect(x+3,67,53,1,"88765F")
            p.rect(x-5,40,70,4,"70482F"); p.rect(x-3,40,66,1,"D5A369")
            for side in [x,x+48] {
                p.rect(side,45,10,31,"BE7B56")
                p.rect(side+1,45,2,30,"DAA17A"); p.rect(side+7,45,2,30,"945C43")
                for dy in stride(from:46,to:75,by:5) { p.rect(side,Double(dy),10,1,"E6BCA0") }
                p.rect(side+2,72,6,3,"D7B890")
            }
            p.rect(x-5,89,69,5,"9C7552"); p.rect(x-4,89,67,1,"D7B58A")
            p.rect(x,92,57,2,"785D49")
        }
        // Fixed service kitchen at the left, kept separate from editable cells.
        p.rect(33,111,78,32,"86664B"); p.rect(35,114,74,27,"AABB9A")
        p.rect(32,108,80,8,"EBDBB4"); p.rect(39,120,27,16,"8C9A79"); p.rect(73,120,27,16,"8C9A79")
        p.rect(44,101,22,9,"6C7369"); p.rect(45,92,20,12,"819084"); p.rect(49,94,12,5,"4D5B52")
        p.rect(69,100,14,7,"EEE5C9"); p.rect(72,97,8,4,"C29D6F")
        p.rect(89,99,13,8,"AD845D"); p.rect(91,94,9,6,"D7B277")
        p.rect(33,108,77,1,"FFF0CF"); p.rect(36,114,71,1,"CCD3B0")
        p.rect(40,121,1,13,"B5C19C"); p.rect(74,121,1,13,"B5C19C")
        p.rect(51,122,4,2,"B9A57E"); p.rect(85,122,4,2,"B9A57E")
        p.rect(46,93,2,10,"B6BDB0"); p.rect(63,94,1,8,"58695F")
        p.rect(49,101,13,1,"D3D4BF"); p.rect(53,102,2,4,"4B554D")
        p.rect(46,108,17,1,"A6AA94"); p.rect(48,107,13,1,"545E55")
        p.rect(70,100,1,5,"FFFFFF"); p.rect(78,101,2,3,"BEAC84")
        p.rect(92,95,6,1,"EDD3A0"); p.rect(93,98,2,2,"A7794F")
        // The café sign is part of the building; plants remain player-chosen furniture.
        // It hangs on the back wall nearest the door, or the widest stretch of wall left.
        if let sign = layout.sign {
            let x = sign.x, dy = sign.dy
            p.cafeSign(game.exterior?.sign ?? .board,color:game.signColor,name:game.cafeName,x:x,top:40+dy)
        }

        // Subtle contact shadows anchor only the furniture the player actually placed.
        for placed in game.furniture where placed.item.category != .rugs && !layout.isWall(placed.column, placed.row) {
            let at = layout.anchor(column: placed.column, row: placed.row)
            let xx = at.x, yy = at.y
            p.context.fill(Path(CGRect(x:xx-18,y:yy+10,width:38,height:5)),with:.color(Color(hex:"564D43").opacity(0.16)))
        }
        // Rugs are under everything, then remaining furniture is sorted by depth.
        for placed in game.furniture.filter({ $0.item.category == .rugs }) {
            p.furniture(placed.item,look:placed.look,52+Double(placed.column)*44,115+Double(placed.row)*31)
        }
        for placed in game.furniture.filter({ $0.item.category != .rugs }).sorted(by: { $0.row < $1.row }) {
            let at = layout.anchor(column: placed.column, row: placed.row)
            p.furniture(placed.item,look:placed.look,at.x,at.y)
            if placed.furnitureID == "fireplace" { p.hearth(at.x,at.y,beat:Int(time*3)) }
        }
        if let plan = store.location.decorationsUp { p.celebrationGarland(plan.kind.theme, layout: layout, time: time) }
        // Readers sink into lamplit comfy chairs; in the morning an open book keeps their place.
        for (index, nook) in game.readingNooks.enumerated() {
            let x = 52+Double(nook.column)*44, y = 115+Double(nook.row)*31
            if game.readerIsSeated(index) && (store.location.operating || game.phase == .review) {
                p.reader(x,y,index:index,time:time)
            } else if game.phase == .preparation { p.waitingBook(x,y) }
        }
        // Entrance mat, front wall edges and welcome steps.
        // The door keeps its place in the original front wall.
        p.rect(342,259,76,20,"A58B6A"); p.rect(346,262,68,14,"C4AE84"); p.text("come get cozy",380,270,size:6)
        for cell in cells {
            let c = cell.tile.column, r = cell.tile.row, rect = cell.rect
            let open = (left: !layout.contains(c-1,r), right: !layout.contains(c+1,r), front: !layout.contains(c,r+1))
            if open.front {
                var x0 = rect.minX - (open.left ? 10 : 0), x1 = rect.maxX + (open.right ? 10 : 0)
                if r == CafeLayout.doorRow {
                    // Leave the doorway open.
                    if x0 < CafeLayout.door.lowerBound { p.rect(x0,rect.maxY-4,min(x1,CafeLayout.door.lowerBound)-x0,8,facade.shade) }
                    x0 = max(x0, CafeLayout.door.upperBound)
                }
                if x1 > x0 { p.rect(x0,rect.maxY-4,x1-x0,8,facade.shade) }
            }
            let top = rect.minY - (layout.isWall(c,r) ? 5 : 0), bottom = rect.maxY + (open.front ? 2 : 0)
            if open.left { p.rect(rect.minX-10,top,10,bottom-top,facade.main); p.rect(rect.minX-6,top,3,bottom-top-(open.front ? 9 : 0),facade.light) }
            if open.right { p.rect(rect.maxX,top,10,bottom-top,facade.main); p.rect(rect.maxX+2,top,3,bottom-top-(open.front ? 9 : 0),facade.light) }
        }
        p.rect(342,282,76,6,"D3B68B"); p.rect(348,288,64,5,"BCA77F")
        // Patio guests sit out only on dry days, and only while this café is open or in its review.
        let patioGuests = store.location.operating || game.phase == .review ? game.seatedPatioGuests(weather:weather.kind) : [:]
        if let outside = game.exterior { p.sceneExterior(outside,layout:layout,season:season,foreground:true,guests:patioGuests,time:time) }
        // The room is dim by default so light has somewhere to fall. A darkness layer covers the
        // interior, then windows and placed lamps erase stepped pools from it. The glass is cut out
        // so indoor shade never washes over the cool weather outside.
        var interior = layout.interior
        for window in layout.windows { interior.addRect(CGRect(x:window.x+3,y:46+window.dy,width:53,height:41)) }
        var lightContext = p.context
        lightContext.clip(to:interior,style:FillStyle(eoFill:true))
        let lighting = PixelPainter(context:lightContext)
        // A side-table lamp glows lower than a tall floor lamp.
        let lamps = game.furniture.filter { $0.item.category == .lamps || $0.furnitureID == "fireplace" }.map {
            (x: 52+Double($0.column)*44, y: 115+Double($0.row)*31, glow: $0.furnitureID == "fireplace" ? 1.0 : $0.furnitureID == "table-lamp" ? 11.0 : 22.0)
        }
        let shade = CafeLighting.shade(weather:weather.kind,evening:evening)
        let daylight = CafeLighting.daylight(weather:weather.kind,evening:evening)
        lightContext.drawLayer { layer in
            layer.fill(interior,with:.color(Color(hex:"150E1A").opacity(shade)))
            layer.blendMode = .destinationOut
            let mask = PixelPainter(context:layer)
            for window in layout.windows {
                let x = window.x+29.5, dy = window.dy
                mask.lightPool(x,66+dy,width:96,height:66,strength:daylight*0.4,color:"000000")
                mask.lightShaft(x,top:94+dy,bottom:166+dy,topWidth:58,bottomWidth:96,strength:daylight*0.6,color:"000000")
                mask.lightShaft(x,top:94+dy,bottom:140+dy,topWidth:44,bottomWidth:66,strength:daylight*0.35,color:"000000")
            }
            for lamp in lamps {
                for (w,h,a) in [(176.0,100.0,0.28),(132.0,74.0,0.36),(92.0,52.0,0.44),(54.0,30.0,0.55)] {
                    mask.lightPool(lamp.x,lamp.y+4,width:w,height:h,strength:a,color:"000000")
                }
                mask.lightPool(lamp.x,lamp.y-lamp.glow,width:64,height:48,strength:0.45,color:"000000")
                mask.lightPool(lamp.x,lamp.y-lamp.glow,width:34,height:26,strength:0.7,color:"000000")
            }
        }
        // Warm amber spills only where a lamp actually stands, brightest at the shade.
        for lamp in lamps {
            lighting.lightPool(lamp.x,lamp.y+4,width:120,height:68,strength:0.06)
            lighting.lightPool(lamp.x,lamp.y+4,width:84,height:46,strength:0.08)
            lighting.lightPool(lamp.x,lamp.y+3,width:48,height:26,strength:0.1)
            lighting.lightPool(lamp.x,lamp.y-lamp.glow,width:44,height:32,strength:0.12)
            lighting.lightPool(lamp.x,lamp.y-lamp.glow+1,width:18,height:12,strength:0.32,color:"FFE7B0")
        }
        for group in activities where group.isActive(in: game, operating: store.location.operating) {
            p.activity(group, in: game, layout: layout, time: time, walks: frame.activityWalks)
        }
        p.service(frame)
        for table in store.location.neighbourTables {
            let at = layout.anchor(column: table.column, row: table.row)
            p.visit(table.guest, at: at, page: store.location.page(for: table.guest), day: game.day, front: table.row == 4)
        }
        if store.isDecorating {
            if let id = store.selectedFurniture, id == "garden-table" || id == "window-counter" {
                for tile in layout.suggestedTiles(for: id, game: game) {
                    let at = layout.anchor(column: tile.column, row: tile.row)
                    p.rect(at.x-15,at.y-10,30,20,"536749")
                    p.rect(at.x-14,at.y-9,28,18,"8D9A61")
                    p.rect(at.x-7,at.y-2,14,4,"FFF2CD")
                    p.rect(at.x-2,at.y-7,4,14,"FFF2CD")
                }
            } else {
                for tile in layout.tiles where !game.isWalkway(tile.row) {
                    let y = layout.walls[tile].map { $0.bottom-32 } ?? 102+Double(tile.row)*31
                    p.rect(32+Double(tile.column)*44,y,40,1,"FAEBC6")
                    p.rect(32+Double(tile.column)*44,y,1,27,"FAEBC6")
                }
            }
        }
        // The piece being restyled wears a soft dashed outline so the player can see which one changes.
        if let target = game.furniture.first(where: { $0.id == store.restyleTarget }) {
            let wall = layout.walls[.init(column: target.column, row: target.row)]
            let at = layout.anchor(column: target.column, row: target.row)
            let garden = target.furnitureID == "garden-table"
            let x = at.x-22, y = wall.map { $0.bottom-56 } ?? at.y - (garden ? 33 : 15)
            let h: Double = wall == nil && !garden ? 31 : 50
            for i in stride(from: 0.0, to: 44, by: 4) { p.rect(x+i,y,2,1.5,"FFF4D6"); p.rect(x+i,y+h-1.5,2,1.5,"FFF4D6") }
            for i in stride(from: 0.0, to: h, by: 4) { p.rect(x,y+i,1.5,2,"FFF4D6"); p.rect(x+42.5,y+i,1.5,2,"FFF4D6") }
        }
    }
}
