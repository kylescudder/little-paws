import SwiftUI

extension PixelPainter {
    /// Shared by swatches, the placement dock and the room. Local origin is the tile centre.
    func activityPiece(_ id: String, style: String, color: String, x: Double, y: Double) {
        let edge = tone(color,-0.42), shade = tone(color,-0.21), light = tone(color,0.32)
        let ivory = "FFF0CC", ink = "493338", brass = "E5B461"
        func r(_ u: Double, _ v: Double, _ w: Double, _ h: Double, _ c: String) { rect(x+u,y+v,w,h,c) }
        func legs(_ width: Double) {
            for side in [-width, width-4] {
                r(side,0,4,14,edge); r(side+1,0,2,12,color); r(side,11,4,2,brass)
            }
        }
        switch id {
        case "piano":
            legs(17)
            r(-17,-24,34,29,edge); r(-15,-22,30,24,color)
            r(-19,-26,38,4,shade); r(-18,-26,36,1,light)
            for side in [-15.0,5.0] {
                r(side,-20,10,11,shade); r(side+1,-19,8,9,color); r(side+2,-12,6,1,light)
            }
            r(-18,-7,36,9,edge); r(-16,-6,32,5,ivory)
            for i in 1..<16 {
                let u = Double(2*i-16)
                r(u,-6,1,5,"CDAF8A")
                if ![3,6].contains(i%7) { r(u,-6,1,3,ink) }
            }
            r(-4,8,8,3,ink); r(-3,9,2,3,brass); r(1,9,2,3,brass)
            if style == "score" {
                r(-8,-18,16,10,edge); r(-7,-19,7,10,ivory); r(1,-19,6,10,"E9D9B9")
                for i in [-17.0,-15,-13] { r(-6,i,5,1,ink); r(2,i,4,1,shade) }
            } else if style == "candles" {
                for side in [-13.0,11] { r(side,-32,3,6,ivory); r(side+1,-35,1,3,brass) }
            } else {
                r(-4,-31,8,5,"7FA48C")
                for side in [-6.0,-1,3] { r(side,-34,4,4,"B35252"); r(side+1,-35,2,3,"FDB1A1") }
            }
        case "game-table":
            legs(15)
            r(-19,-9,38,15,edge); r(-19,-11,38,14,color); r(-18,-11,36,1,light)
            r(-13,-11,26,14,ink); r(-12,-10,24,12,"E5BC80")
            for i in 0..<6 {
                for j in 0..<6 {
                    let u = Double(i*4-12), v = Double(j*2-10)
                    if style == "go" { r(u,v,4,1,shade); r(u,v,1,2,shade) }
                    else if style == "trail" {
                        if i == 1 || j == 2 || i == 4 { r(u,v,4,2,"77947D") }
                    } else if (i+j)%2 == 0 { r(u,v,4,2,"91624F") }
                }
            }
            for u in [-10.0,-3,6] {
                r(u,-10,3,2,ink); r(u+2,-2,3,2,ivory)
            }
            r(14,-6,4,4,ivory); r(15,-5,1,1,ink); r(16,-4,1,1,ink)
        case "fireplace":
            r(-17,-23,34,35,edge); r(-16,-21,32,32,color)
            for row in 0..<7 {
                let v = Double(row*5-21)
                r(-16,v,32,1,shade)
                for i in 0..<3 { r(Double(i*10-13+(style == "brick" ? row%2*5 : 0)),v,1,5,shade) }
            }
            r(-19,-25,38,4,"795140"); r(-19,-25,38,1,"ECB97F")
            r(-11,-10,22,21,ink)
            if style == "arch" { r(-9,-13,18,5,ink); r(-6,-15,12,5,ink) }
            if style == "tiles" { for u in [-13.0,-3,7] { r(u,-19,5,4,light); r(u+2,-18,1,2,edge) } }
            r(-19,10,38,4,edge); r(-18,10,36,1,light)
            hearth(x,y,beat:0)
        case "record-player":
            legs(15)
            r(-17,-13,34,20,edge); r(-16,-12,32,17,color)
            r(-14,-11,28,9,shade); r(-13,0,19,4,ink)
            for i in 0..<6 { r(Double(-12+3*i),0,1,4,brass) }
            for u in [8.0,12] { r(u,0,3,3,brass) }
            r(-15,-28,16,16,ink); r(-14,-27,14,14,style == "moon" ? "525174" : "D68365")
            ellipse(x-7,y-21,5,4,style == "leaf" ? "628B64" : ivory)
            if style == "moon" { ellipse(x-5,y-22,4,3,"525174") }
            if style == "sun" { r(-14,-20,14,2,"BD5352"); r(-14,-17,14,2,"913F48") }
            if style == "leaf" { r(-8,-24,1,10,ivory); r(-7,-20,3,1,ivory) }
            ellipse(x-3,y-7,10,5,"282736"); ellipse(x-3,y-7,4,2,"D6735F")
            r(-4,-8,2,2,ivory); r(10,-11,2,6,ivory); r(5,-6,7,2,brass)
        case "cat-bed":
            ellipse(x,y+6,19,9,edge); ellipse(x,y+2,19,10,color)
            ellipse(x,y+1,15,7,shade); ellipse(x,y+3,15,6,light)
            for i in -2...2 {
                let u = Double(i*5)
                if style == "stripes" { r(u,-1,2,9,color) }
                if style == "stars" { r(u,1,1,4,ivory); r(u-1,2,3,1,ivory) }
                if style == "patch" { r(u,i%2 == 0 ? -1 : 3,5,4,color) }
                r(u,10,3,1,ivory)
            }
        case "window-counter":
            legs(16)
            r(-19,3,38,9,edge); r(-19,1,38,8,color); r(-19,2,38,1,light)
            grain(x-17,y+3,width:32,height:5,color:color)
            r(6,-1,10,2,ivory); r(8,-6,5,5,"99BBAA"); r(13,-5,2,3,ivory)
            if style == "sprig" {
                r(-16,-3,6,6,"C67756"); r(-13,-10,1,8,"617547")
                r(-17,-9,5,3,"728952"); r(-13,-12,5,4,"9EB96E")
            } else if style == "lamp" { r(-15,-5,4,7,ivory); r(-14,-9,2,4,brass) }
            else { r(-17,-2,11,4,"83554F"); r(-16,-6,10,4,"728770"); r(-15,-5,8,1,ivory) }
        case "garden-table":
            r(-1,-24,3,35,"704333")
            for tier in 0..<5 {
                let half = Double(7+tier*4)
                r(-half,Double(tier*3-31),half*2,3,tier == 4 ? shade : color)
                if style == "stripe" {
                    for sign in [-1.0,1] { r(sign*half*0.55-2,Double(tier*3-31),5,3,ivory) }
                }
            }
            if style != "stripe" {
                for u in [-11.0,0,11] {
                    r(u-1,-24,3,3,ivory)
                    if style == "daisy" { r(u-2,-23,5,1,ivory); r(u,-25,1,5,ivory); r(u,-23,1,1,brass) }
                }
            }
            r(-2,-33,5,2,brass)
            for u in [-20.0,12] { r(u,4,8,8,edge); r(u,3,8,4,color) }
            ellipse(x,y+11,7,3,"73513C"); ellipse(x,y+1,14,6,"85553B"); ellipse(x,y-1,14,6,"E1AF75")
            r(-10,-2,20,1,"F2CF93")
        default: break
        }
    }

    func hearth(_ x: Double, _ y: Double, beat: Int) {
        rect(x-10,y-9,20,18,"42292A")
        for i in 0..<5 {
            let u = x+Double(i*4-10), h = Double(5+(i*3+beat)%7)
            rect(u,y+7-h,4,h,"E75F38"); rect(u+1,y+4-h,2,h+3,"FF9445")
            rect(u,y+3,3,4,"FFD36E")
        }
        rect(x-8,y+7,16,2,"A25431"); rect(x-6,y+7,8,1,"F09B48")
    }
}

extension PixelPainter {
    func activity(_ group: FurnitureActivity, in game: GameState, layout: CafeLayout, time: Double, walks: [String: CGPoint]) {
        let at = layout.anchor(column: group.host.column, row: group.host.row)
        let beat = Int(time * 3), sway = Double(beat % 2)
        let cream = "FFF2CD", ink = "553B30"
        func note(_ x: Double, _ y: Double) {
            let top = y - Double(beat % 5)
            rect(x,top,2,8,ink); rect(x,top,5,2,ink); rect(x-3,top+6,4,3,ink)
            rect(x,top,1,7,cream); rect(x,top,4,1,cream); rect(x-3,top+6,3,2,cream)
        }
        for (i, place) in group.places.enumerated() {
            let point = layout.anchor(column: place.column, row: place.row)
            let x = Double(point.x), y = Double(point.y)
            let fur = i == 0 ? "DCA169" : "AB9BAE"
            if let step = walks[place.id] {
                cat(step.x-10,step.y-21,color:fur,accessory:"None",step:beat,scale:0.8)
                continue
            }
            switch group.kind {
            case .bookClub: reader(x,y,index:i+1,time:time)
            case .fire:
                cat(x-10,y-16,color:fur,accessory:"None",scale:0.8)
                rect(x-4,y,8,6,cream); rect(x-3,y,6,1,"925B3E")
                rect(x+4,y+1,2,3,cream)
                rect(x+Double(i),y-3-sway,1,2,cream)
                if (beat/6)%2 == i {
                    rect(x+6,y-21,12,7,cream); rect(x+7,y-15,3,3,cream)
                    for n in 0...2 { rect(x+8+Double(n*3),y-18,2,1,ink) }
                }
            case .games:
                cat(x-10,y-16,color:fur,accessory:"None",scale:0.8)
                let reach = (beat/4)%2 == i ? 4.0 : 0
                let side = x < at.x ? 1.0 : -1.0
                rect(x+side*(7+reach)-2,y-2,5,3,fur)
                rect(x+side*(7+reach),y-4,3,3,cream)
                if reach > 0 { rect(at.x-8+Double(beat%8)*2,at.y-6,3,3,"CC453A") }
            case .piano:
                cat(x-5,y-13,color:"C5B8AB",accessory:"Bow",scale:0.87)
                for side in [-1.0,1] { rect(x+side*7-2,y-4+side*sway,4,3,cream) }
                note(x-14,y-24); note(x+17,y-29)
            case .records:
                cat(x+2,y-9-sway,color:"E9C591",accessory:"None",scale:0.77)
                rect(x-9+Double(beat%6),y-9,2,2,"FCE5B5")
                note(x+10,y-23)
            case .nap:
                if let cat = group.sleeper {
                    self.cat(x-11,y-13,color:cat.color,accessory:cat.accessory,scale:0.85,appearance:cat.appearance)
                    for eye in [x-6,x+2] {
                        rect(eye,y-4,4,4,cat.color)
                        rect(eye,y-2,4,1,cat.appearance == .ollie ? cream : ink)
                    }
                    ellipse(x,y+7,12,4,place.item.palette(place.look.palette).main)
                    for u in [-8.0,-3,2,7] { rect(x+u,y+6,2,1,cream) }
                    text("z",x+12,y-12-sway,size:9,color:cream)
                    text("Z",x+16,y-19-sway,size:10,color:cream)
                }
            case .rain:
                // Facing the glass, paws on the sill.
                cat(x-11,y-8,color:"B69988",accessory:"None",scale:0.86)
                rect(x-7,y-1,15,7,"B69988")
                for u in [-6.0,-2,2] { rect(x+u,y-2,2,4,"886354") }
                rect(x-6,y+7,12,2,"C7774B")
                rect(x+8+sway,y+9,3,6,"886354")
            case .pastry, .request:
                let board = group.kind == .request
                let bottom = y + (board ? 21 : 14)
                cat(x-17,bottom-20-sway,color:board ? "B8ACB5" : "E5B776",accessory:"None",scale:0.78)
                let sold = board ? game.report.requestServed != nil : game.report.pastrySold != nil
                if sold {
                    rect(x-5,bottom-9,8,8,"E0AC60"); rect(x-6,bottom-10,10,2,cream)
                    rect(x-3,bottom-7,4,3,"C87052")
                    if board { text("♥",x+9,y-6,size:11,color:"C34D51") }
                } else { text("…",x+3,bottom-22,size:10,color:cream) }
            }
        }
    }
}
