import SwiftUI

enum CafeInteraction { case background, menu, team, pantry }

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
            let scale = max(geometry.size.width / 500, geometry.size.height / 310) * camera.zoom * magnification
            let origin = CGPoint(
                x: (geometry.size.width-500*scale)/2 + camera.offset.width + drag.width,
                y: (geometry.size.height-310*scale)/2 + camera.offset.height + drag.height
            )
            TimelineView(.animation(minimumInterval: 0.25, paused: motionIsReduced || (store.paused && store.game.phase == .service))) { timeline in
                Canvas { context, _ in
                    var ctx = context
                    ctx.translateBy(x: origin.x, y: origin.y)
                    ctx.scaleBy(x: scale, y: scale)
                    draw(PixelPainter(context: ctx), time: motionIsReduced || (store.paused && store.game.phase == .service) ? 0 : timeline.date.timeIntervalSinceReferenceDate)
                }
            }
            .background(Color(hex: "C2CCA5"))
            .clipped()
            .contentShape(Rectangle())
            .onTapGesture { point in
                let x = (point.x-origin.x)/scale
                let y = (point.y-origin.y)/scale
                let col = Int(floor((x-30)/44))
                let row = y < 100 ? 0 : Int(floor((y-100)/31))
                if store.selectedFurniture != nil || store.removing {
                    if x >= 30, x < 470, y >= 45, y < 286 { store.place(column: col, row: row) }
                } else { onRoomTap(interaction(at: CGPoint(x: x, y: y))) }
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 10)
                    .updating($drag) { value, state, _ in state = value.translation }
                    .onEnded { value in
                        camera.offset.width = min(geometry.size.width * 0.45, max(-geometry.size.width * 0.45, camera.offset.width + value.translation.width))
                        camera.offset.height = min(geometry.size.height * 0.5, max(-geometry.size.height * 0.5, camera.offset.height + value.translation.height))
                    }
            )
            .simultaneousGesture(
                MagnificationGesture()
                    .updating($magnification) { value, state, _ in state = value }
                    .onEnded { value in camera.zoom = min(1.8, max(0.85, camera.zoom * value)) }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityIdentifier("cafeFloor")
            .accessibilityActions {
                Button("Manage menu") { onRoomTap(.menu) }
                Button("Meet the cats") { onRoomTap(.team) }
                Button("Check pantry") { onRoomTap(.pantry) }
            }
            .accessibilityLabel("\(store.game.cafeName) café floor, \(store.game.seats) seats, \(store.game.furniture.count) decorations, \(store.game.readingNooks.count) reading \(store.game.readingNooks.count == 1 ? "nook" : "nooks"), \(store.season.rawValue), \(store.weather.kind.label) outside")
            .accessibilityHint(store.selectedFurniture == nil ? "Drag to look around, pinch to zoom. Choose Decorate to arrange furniture" : "Tap an empty floor tile to place your furniture")
        }
    }
    private var staffPositions: [(cat: CatStaff, x: Double, y: Double)] {
        let game = store.game
        let moving = game.phase == .service && !store.paused && store.location.operating
        return game.staff.filter { !$0.resting }.enumerated().map { index, cat in
            let progress = moving ? (Double(game.tick)*0.7+Double(index*62)).truncatingRemainder(dividingBy:280) : Double(index*70)
            return (cat, 116 + (progress < 140 ? progress : 280-progress), index%2 == 0 ? 134 : 254)
        }
    }
    private func interaction(at point: CGPoint) -> CafeInteraction {
        for entry in staffPositions {
            if CGRect(x: entry.x-3, y: entry.y-3, width: 32, height: 32).contains(point) { return .team }
        }
        if CGRect(x: 83, y: 88, width: 30, height: 29).contains(point) { return .pantry }
        if CGRect(x: 31, y: 91, width: 82, height: 54).contains(point) { return .menu }
        for piece in store.game.furniture where Furniture.find(piece.furnitureID).category == .boards {
            let x = 52 + Double(piece.column)*44
            let y = piece.row == 0 ? 83.0 : 115 + Double(piece.row)*31
            if CGRect(x: x-23, y: y-30, width: 46, height: 42).contains(point) { return .menu }
        }
        return .background
    }
    private func draw(_ p: PixelPainter, time: TimeInterval) {
        let game = store.game
        let floor = FloorStyle.all.first { $0.id == game.floorID } ?? FloorStyle.all[0]
        let season = store.season
        let weather = store.weather
        let evening = game.phase == .service || game.phase == .review ? max(0,Double(game.tick)/Double(GameState.dayLength)-0.4) : 0
        p.outdoors(in:CGRect(x:-250,y:-160,width:1000,height:630),season:season,weather:weather,time:time,evening:evening)
        p.rect(24,38,458,258,"9B9D78")
        p.rect(20,25,460,263,"67432E")
        p.rect(25,30,450,252,"E8BD7C")
        let wall = game.wallpaper == "Rose linen" ? "DDAF95" : game.wallpaper == "Sage stripe" ? "C9C8A0" : game.wallpaper == "Blue mist" ? "BDCBCD" : "F1D09A"
        p.rect(30,35,440,65,wall)
        for x in stride(from: 35, to: 470, by: 14) { p.rect(Double(x),35,1,63,game.wallpaper == "Sage stripe" ? "A1B18C" : "E1CEAB") }
        p.rect(30,94,440,6,"A27143"); p.rect(30,98,440,3,"795234")
        for row in 0..<6 {
            for col in 0..<10 {
                let x = 30+Double(col)*44, y = 100+Double(row)*31
                let color = (row+col)%2 == 0 ? floor.light : floor.dark
                p.rect(x,y,44,31,color)
                p.rect(x,y+30,44,1,"B58E68")
                if floor.id == "oak" || floor.id == "walnut" {
                    p.rect(x+Double(row%2*17),y,1,30,p.tone(color,-0.16))
                    p.grain(x+2,y+2,width:39,height:26,color:color)
                    if (row*7+col)%9 == 0 { p.rect(x+22,y+13,4,1,p.tone(color,-0.12)); p.rect(x+20,y+12,8,1,p.tone(color,-0.05)) }
                }
            }
        }
        // Fine seams and fibres keep painted walls and tiled floors from reading as flat blocks.
        for i in 0..<95 {
            let xx=32+Double((i*37)%435), yy=37+Double((i*13)%55)
            p.rect(xx,yy,1,2,p.tone(wall,i%2 == 0 ? -0.04 : 0.06))
        }
        if floor.id != "oak" && floor.id != "walnut" {
            for row in 0..<6 { for col in 0..<10 {
                let xx=30+Double(col*44), yy=100+Double(row*31)
                let tile=(row+col)%2 == 0 ? floor.light : floor.dark
                p.rect(xx+2,yy+1,40,1,p.tone(tile,0.14)); p.rect(xx+42,yy+2,1,27,p.tone(tile,-0.12))
                for speck in 0..<5 { p.rect(xx+5+Double((speck*9+row)%33),yy+4+Double((speck*7+col)%22),1,1,p.tone(tile,speck%2 == 0 ? -0.065 : 0.09)) }
            } }
        }
        // Deep wooden window frames shelter the café from the changing garden.
        for x in [83.0, 214.0] {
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
        p.rect(331,31,2,11,"81664B"); p.rect(417,31,2,11,"81664B")
        p.rect(319,40,113,25,"6B7C5E"); p.rect(322,43,107,19,game.signColor)
        p.text(String(game.cafeName.prefix(20)),375,52,size:10,color:"FFF1D0")

        // Subtle contact shadows anchor only the furniture the player actually placed.
        for placed in game.furniture where Furniture.find(placed.furnitureID).category != .rugs && placed.row != 0 {
            let xx = 52+Double(placed.column)*44, yy = 115+Double(placed.row)*31
            p.context.fill(Path(CGRect(x:xx-18,y:yy+10,width:38,height:5)),with:.color(Color(hex:"564D43").opacity(0.16)))
        }
        // Rugs are under everything, then remaining furniture is sorted by depth.
        for placed in game.furniture.filter({ Furniture.find($0.furnitureID).category == .rugs }) {
            p.furniture(Furniture.find(placed.furnitureID),52+Double(placed.column)*44,115+Double(placed.row)*31)
        }
        for placed in game.furniture.filter({ Furniture.find($0.furnitureID).category != .rugs }).sorted(by: { $0.row < $1.row }) {
            let y = placed.row == 0 ? 83.0 : 115+Double(placed.row)*31
            p.furniture(Furniture.find(placed.furnitureID),52+Double(placed.column)*44,y,rotated:placed.rotated)
        }
        // Autonomous team follows a gentle path along the reserved aisles.
        let moving = game.phase == .service && !store.paused && store.location.operating
        for entry in staffPositions {
            p.cat(entry.x,entry.y,color:entry.cat.color,accessory:entry.cat.accessory,step:moving ? Int(time*3) : 0,appearance:entry.cat.appearance)
        }
        if (game.phase == .service && store.location.operating) || (game.phase == .review && game.report.served > 0) {
            let customerColors = ["A3A0A1","D8B988","9F8773","E0D2B7"]
            for i in 0..<min(4,max(1,game.report.served/3)) {
                let x = i%2 == 0 ? 118.0 : 250.0
                let y = i<2 ? 159.0 : 222.0
                p.cat(x,y,color:customerColors[i],accessory:"None",scale:0.8)
                if i == 0 && game.phase == .service { p.text("♥",x+10,y-5,size:11,color:"B97B78") }
            }
        }
        // Readers sink into lamplit comfy chairs; in the morning an open book keeps their place.
        for (index, nook) in game.readingNooks.enumerated() {
            let x = 52+Double(nook.column)*44, y = 115+Double(nook.row)*31
            if game.readerIsSeated(index) && (store.location.operating || game.phase == .review) {
                p.reader(x,y,index:index,time:time)
            } else if game.phase == .preparation { p.waitingBook(x,y) }
        }
        // Entrance mat, front wall edges and welcome steps.
        p.rect(342,259,76,20,"A58B6A"); p.rect(346,262,68,14,"C4AE84"); p.text("come get cozy",380,270,size:6)
        p.rect(20,282,320,8,"9F7B55"); p.rect(420,282,60,8,"9F7B55")
        p.rect(20,30,10,258,"A7835E"); p.rect(470,30,10,258,"A7835E")
        p.rect(24,30,3,249,"C1A179"); p.rect(472,30,3,249,"C1A179")
        p.rect(342,282,76,6,"D3B68B"); p.rect(348,288,64,5,"BCA77F")
        // The room is dim by default so light has somewhere to fall. A darkness layer covers the
        // interior, then windows and placed lamps erase stepped pools from it. The glass is cut out
        // so indoor shade never washes over the cool weather outside.
        var interior = Path(CGRect(x:30,y:35,width:440,height:247))
        for x in [86.0,217.0] { interior.addRect(CGRect(x:x,y:46,width:53,height:41)) }
        var lightContext = p.context
        lightContext.clip(to:interior,style:FillStyle(eoFill:true))
        let lighting = PixelPainter(context:lightContext)
        let lamps = game.furniture.filter { Furniture.find($0.furnitureID).category == .lamps }.map {
            (x: 52+Double($0.column)*44, y: 115+Double($0.row)*31)
        }
        let shade = CafeLighting.shade(weather:weather.kind,evening:evening)
        let daylight = CafeLighting.daylight(weather:weather.kind,evening:evening)
        lightContext.drawLayer { layer in
            layer.fill(interior,with:.color(Color(hex:"150E1A").opacity(shade)))
            layer.blendMode = .destinationOut
            let mask = PixelPainter(context:layer)
            for x in [112.5,243.5] {
                mask.lightPool(x,66,width:96,height:66,strength:daylight*0.4,color:"000000")
                mask.lightShaft(x,top:94,bottom:166,topWidth:58,bottomWidth:96,strength:daylight*0.6,color:"000000")
                mask.lightShaft(x,top:94,bottom:140,topWidth:44,bottomWidth:66,strength:daylight*0.35,color:"000000")
            }
            for lamp in lamps {
                for (w,h,a) in [(176.0,100.0,0.28),(132.0,74.0,0.36),(92.0,52.0,0.44),(54.0,30.0,0.55)] {
                    mask.lightPool(lamp.x,lamp.y+4,width:w,height:h,strength:a,color:"000000")
                }
                mask.lightPool(lamp.x,lamp.y-22,width:64,height:48,strength:0.45,color:"000000")
                mask.lightPool(lamp.x,lamp.y-22,width:34,height:26,strength:0.7,color:"000000")
            }
        }
        // Warm amber spills only where a lamp actually stands, brightest at the shade.
        for lamp in lamps {
            lighting.lightPool(lamp.x,lamp.y+4,width:120,height:68,strength:0.06)
            lighting.lightPool(lamp.x,lamp.y+4,width:84,height:46,strength:0.08)
            lighting.lightPool(lamp.x,lamp.y+3,width:48,height:26,strength:0.1)
            lighting.lightPool(lamp.x,lamp.y-22,width:44,height:32,strength:0.12)
            lighting.lightPool(lamp.x,lamp.y-21,width:18,height:12,strength:0.32,color:"FFE7B0")
        }
        if store.selectedFurniture != nil || store.removing {
            for row in 0..<6 { for col in 0..<10 {
                if row == 1 || row == 5 { continue }
                let y = row == 0 ? 68.0 : 102+Double(row)*31
                p.rect(32+Double(col)*44,y,40,1,"FAEBC6")
                p.rect(32+Double(col)*44,y,1,27,"FAEBC6")
            } }
        }
    }
}
