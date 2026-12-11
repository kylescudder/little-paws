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
    var body: some View {
        GeometryReader { geometry in
            let scale = max(geometry.size.width / 500, geometry.size.height / 310) * camera.zoom * magnification
            let origin = CGPoint(
                x: (geometry.size.width-500*scale)/2 + camera.offset.width + drag.width,
                y: (geometry.size.height-310*scale)/2 + camera.offset.height + drag.height
            )
            TimelineView(.animation(minimumInterval: 0.25, paused: reduceMotion || store.paused || store.game.phase != .service || !store.location.operating)) { timeline in
                Canvas { context, _ in
                    var ctx = context
                    ctx.translateBy(x: origin.x, y: origin.y)
                    ctx.scaleBy(x: scale, y: scale)
                    draw(PixelPainter(context: ctx), time: reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate)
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
            .accessibilityLabel("\(store.game.cafeName) café floor, \(store.game.seats) seats, \(store.game.furniture.count) decorations")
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
        // Garden beyond the dollhouse, including cobbles and tiny flowers.
        p.rect(0,0,500,310,"C2CCA5")
        for i in 0..<42 {
            let x = Double((i*71+13)%496), y = Double((i*47+8)%307)
            p.rect(x,y,3,2,i%3 == 0 ? "A5B78C" : "B2C196")
            if i%5 == 0 { p.rect(x,y-2,2,3,"E3C3A0"); p.rect(x-1,y-1,4,1,"ECD6AF") }
        }
        p.rect(24,38,458,258,"9B9D78")
        p.rect(20,25,460,263,"7B624A")
        p.rect(25,30,450,252,"ECD8AE")
        let wall = game.wallpaper == "Rose linen" ? "DBB7A9" : game.wallpaper == "Sage stripe" ? "BDCAA5" : game.wallpaper == "Blue mist" ? "BDCBCD" : "EFDFBA"
        p.rect(30,35,440,65,wall)
        for x in stride(from: 35, to: 470, by: 14) { p.rect(Double(x),35,1,63,game.wallpaper == "Sage stripe" ? "A1B18C" : "E1CEAB") }
        p.rect(30,94,440,6,"AA845D"); p.rect(30,98,440,3,"8F7153")
        for row in 0..<6 {
            for col in 0..<10 {
                let x = 30+Double(col)*44, y = 100+Double(row)*31
                let color = (row+col)%2 == 0 ? floor.light : floor.dark
                p.rect(x,y,44,31,color)
                p.rect(x,y+30,44,1,"B58E68")
                if floor.id == "oak" || floor.id == "walnut" {
                    p.rect(x+Double(row%2*17),y,1,30,"BA9167")
                    p.rect(x+7,y+9,12,1,"C39B70"); p.rect(x+25,y+22,9,1,"C39B70")
                }
            }
        }
        // Windows with gingham curtains and garden view.
        for x in [83.0, 214.0] {
            p.rect(x-2,42,63,42,"9A795A"); p.rect(x+1,45,57,35,"ACC6BD")
            p.rect(x+4,47,50,21,"C6D9CF"); p.rect(x+4,67,50,12,"95AB87")
            p.rect(x+12,61,14,18,"8DA078"); p.rect(x+38,57,10,22,"94A881")
            p.rect(x+27,45,3,35,"EEE0BA"); p.rect(x+2,61,54,3,"EEE0BA")
            p.rect(x-5,41,70,4,"775C46")
            p.rect(x,45,9,30,"C8957B"); p.rect(x+48,45,10,30,"C8957B")
            for dy in stride(from: 45, to: 73, by: 6) { p.rect(x,Double(dy),9,2,"E2B499"); p.rect(x+48,Double(dy),10,2,"E2B499") }
            p.rect(x-4,81,67,4,"A67E56")
        }
        // Fixed service kitchen at the left, kept separate from editable cells.
        p.rect(33,111,78,32,"86664B"); p.rect(35,114,74,27,"AABB9A")
        p.rect(32,108,80,8,"EBDBB4"); p.rect(39,120,27,16,"8C9A79"); p.rect(73,120,27,16,"8C9A79")
        p.rect(44,101,22,9,"6C7369"); p.rect(45,92,20,12,"819084"); p.rect(49,94,12,5,"4D5B52")
        p.rect(69,100,14,7,"EEE5C9"); p.rect(72,97,8,4,"C29D6F")
        p.rect(89,99,13,8,"AD845D"); p.rect(91,94,9,6,"D7B277")
        // Hanging sign and trailing leaves.
        p.rect(331,31,2,11,"81664B"); p.rect(417,31,2,11,"81664B")
        p.rect(319,40,113,25,"6B7C5E"); p.rect(322,43,107,19,game.signColor)
        p.text(String(game.cafeName.prefix(20)),375,52,size:10,color:"FFF1D0")
        for i in 0..<9 { p.rect(451-Double(i%3*4),36+Double(i*4),6,6,i%2 == 0 ? "819466" : "97A576") }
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
        // Entrance mat, front wall edges and welcome steps.
        p.rect(342,259,76,20,"A58B6A"); p.rect(346,262,68,14,"C4AE84"); p.text("come get cozy",380,270,size:6)
        p.rect(20,282,320,8,"9F7B55"); p.rect(420,282,60,8,"9F7B55")
        p.rect(20,30,10,258,"A7835E"); p.rect(470,30,10,258,"A7835E")
        p.rect(24,30,3,249,"C1A179"); p.rect(472,30,3,249,"C1A179")
        p.rect(342,282,76,6,"D3B68B"); p.rect(348,288,64,5,"BCA77F")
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
