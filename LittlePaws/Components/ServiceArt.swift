import SwiftUI

extension PixelPainter {
    func service(_ frame: ServiceFrame) {
        for worker in frame.staff {
            let cat = worker.cat
            let x = Double(worker.point.x.rounded()), y = Double(worker.point.y.rounded())
            let step = frame.beat % 2
            let walking = worker.job == .carrying || worker.job == .returning
            let lift = worker.job == .stretching ? 2.0 : 0
            self.cat(x-13, y-26-lift, color: cat.color, accessory: cat.accessory,
                     step: walking ? step : 0, appearance: cat.appearance)
            let fur = cat.appearance?.highlight ?? cat.color
            let dark = cat.appearance?.shadow ?? "574337"
            let sway = Double(step)
            switch worker.job {
            case .brewing:
                rect(x+6,y-4,13,2,"79513B")
                if let order = worker.order, order.takeaway { toGo(order.batch, x+12, y-5) }
                else { serviceDish(worker.order?.batch.recipeID, x+12, y-5) }
                // Tilted milk pitcher and a tiny stream.
                rect(x+4,y-18+sway,7,6,"627470")
                rect(x+5,y-18+sway,4,5,"C0D4C7")
                rect(x+9,y-17+sway,4,2,"A1BEB9")
                rect(x+12,y-15+sway,1,6,"FFF1CC")
                steam(x+15,y-13,frame.beat)
            case .baking:
                rect(x-12,y-4,25,3,"754529")
                rect(x-11,y-5,23,2,"DFAC70")
                rect(x-7,y-7,15,3,"FFF1C9")
                rect(x-11,y-9-sway,22,2,"764136")
                rect(x-8,y-10-sway,16,4,"D28B50")
                rect(x-8,y-10-sway,16,1,"FFCD89")
                for hand in [-10.0, 8.0] { rect(x+hand,y-10-sway,3,3,fur) }
                rect(x+12,y-8-sway*3,2,2,"FFF5D7")
            case .carrying, .serving:
                let tray = y - (worker.job == .serving ? 4 : 7) - sway
                rect(x-13,tray,27,3,"654133"); rect(x-12,tray,25,1,"E4A566")
                rect(x-10,tray+2,4,3,fur); rect(x+7,tray+2,4,3,fur)
                if let order = worker.order {
                    for offset in order.paired ? [-6.0,6.0] : [0.0] {
                        if order.takeaway { toGo(order.batch, x+offset, tray); continue }
                        serviceDish(order.batch.recipeID, x+offset, tray)
                        if !order.batch.pastry { steam(x+offset, tray-8, frame.beat) }
                    }
                }
            case .stretching:
                for side in [-1.0,1.0] {
                    rect(x+side*8-2,y-10,5,4,dark)
                    rect(x+side*10-2,y-12-sway,5,5,fur)
                    rect(x+side*12-2,y-13-sway,3,3,"E8A48D")
                }
            case .yawning:
                rect(x-2,y-10,5,3+sway,"563437"); rect(x-1,y-8+sway,3,1,"DE8B8D")
                for eye in [-5.0,4.0] {
                    rect(x+eye-1,y-15,4,3,cat.color); rect(x+eye-1,y-14,4,1,dark)
                }
            case .grooming:
                rect(x+2,y-9,4,5,fur); rect(x+3,y-14+sway*3,5,6,fur)
                rect(x+4,y-13+sway*3,2,2,"E9AF9E")
                rect(x+9,y-19-sway,1,5,"FFF6C3"); rect(x+7,y-17-sway,5,1,"FFF6C3")
            case .returning, .idle: break
            }
        }
        for guest in frame.guests { customer(guest, beat: frame.beat) }
    }

    private func customer(_ guest: ServiceFrame.Guest, beat: Int) {
        let visit = guest.visit
        let id = (visit.batch.tick / 8 + visit.index) % 4
        let coat = ["B79277","F4D9AD","AA9DAA","DF9A67"][id]
        let dark = "5B4036", white = "FFF1D8"
        let x = Double(guest.point.x.rounded()), y = Double(guest.point.y.rounded())
        let walking = guest.stage == .entering || guest.stage == .leaving
        let bounce = Double((beat / 2) % 2)
        let lean = visit.paired && !walking ? (visit.companion ? -1.0 : 1.0) : 0
        // Round-eared bears and long-eared rabbits in little scarves.
        rect(x-9,y-2,19,3,"99745A")
        for side in [-1.0,1.0] {
            let rise = walking && side > 0 ? bounce : 0
            rect(x+side*4-2,y-4-rise,4,4,dark)
            let ear = x+side*6-2
            let length = id % 2 == 1 ? 10.0 : 5.0
            rect(ear-1,y-15-length,6,length+2,dark); rect(ear,y-16-length,4,length+2,dark)
            rect(ear,y-15-length,4,length+1,coat); rect(ear+1,y-14-length,2,length-2,"DF9885")
        }
        rect(x-6,y-10,13,8,dark); rect(x-5,y-9,11,6,coat)
        rect(x-5,y-8,11,2,["B85E46","79A59B","C78087","768CB1"][id])
        rect(x-8,y-18,17,10,dark); rect(x-10,y-16,21,6,dark)
        rect(x-7,y-17,15,8,coat); rect(x-9,y-15,19,5,coat)
        rect(x-3+lean,y-13,7,4,white); rect(x-1+lean,y-13,3,2,dark)
        let smiling = guest.stage == .happy || guest.stage == .collecting
        for side in [-1.0,1.0] {
            let eye = x+side*5+lean
            rect(eye,y-14,2,smiling ? 1 : 3,dark)
            if smiling { rect(eye-1,y-13,1,1,dark); rect(eye+2,y-13,1,1,dark) }
            rect(x+side*7-1,y-11,3,1,"E18D7A")
        }
        let top = y-37
        switch guest.stage {
        case .ordering, .unavailable:
            bubble(x, top)
            if let recipe = visit.batch.recipeID { serviceDish(recipe,x,top+4) }
            if guest.stage == .unavailable {
                for n in 0..<6 { rect(x-6+Double(n*2),top+4-Double(n*2),3,2,"C36A52") }
            }
        case .eating, .chatting:
            let sip = guest.stage == .eating && (beat + visit.index*3) % 7 < 3
            let side = visit.table.map { CafeLayout.x($0.column)+22 > x ? 1.0 : -1.0 } ?? 1
            let dishX = x + (sip ? 0 : side*10)
            let dishY = y - (sip ? 7 : 4)
            serviceDish(visit.batch.recipeID, dishX, dishY)
            if !visit.batch.pastry { steam(dishX,dishY-8,beat) }
            rect(dishX-6,dishY-3,3,3,coat); rect(dishX+4,dishY-3,3,3,coat)
            if guest.stage == .chatting && visit.companion == (bounce == 1) {
                bubble(x,top)
                for i in -1...1 { rect(x+Double(i*4)-1,top-1,2,2,"765043") }
            }
        case .happy:
            bubble(x,top)
            for (i,width) in [10,12,12,10,8,6,4,2].enumerated() {
                rect(x-Double(width)/2,top-4+Double(i),Double(width),1,"D75B62")
            }
            rect(x-1,top-4,2,2,white); rect(x-4,top-3,2,1,"FFD4AE")
        case .tipping:
            let coin = x + (visit.companion ? -10 : 10)
            let base = y-3-bounce*2
            rect(coin-4,base-5,9,5,"8A502B"); rect(coin-3,base-6,7,7,"A65D2E")
            rect(coin-3,base-5,7,5,"FFCB50"); rect(coin,base-4,1,3,"B46C2D")
            rect(coin+4,base-10,1,5,"FFF1AF"); rect(coin+2,base-8,5,1,"FFF1AF")
        case .collecting:
            // Order in paw, with a small heart for the barista.
            let side = visit.companion ? -1.0 : 1.0
            toGo(visit.batch, x+side*9, y-2)
            rect(x+side*9-5,y-6,3,3,coat)
            let rise = Double(beat % 4)
            for (i,width) in [3,5,5,3,1].enumerated() {
                rect(x-side*3-Double(width)/2,top+10-rise+Double(i),Double(width),1,"D75B62")
            }
        case .leaving where visit.takeaway:
            let side = visit.companion ? -1.0 : 1.0
            toGo(visit.batch, x+side*9, y-2-bounce)
            rect(x+side*9-5,y-6-bounce,3,3,coat)
        case .entering, .leaving: break
        }
    }

    /// A lidded paper cup with a sleeve, or a folded paper bag for a pastry.
    private func toGo(_ batch: ServiceBatch, _ x: Double, _ y: Double) {
        let dark = "6A4535"
        if batch.pastry {
            rect(x-4,y-9,9,9,dark); rect(x-3,y-8,7,7,"D9B282")
            rect(x-3,y-8,7,2,"B98E5C"); rect(x-1,y-5,3,2,"F4DDB0")
        } else {
            rect(x-4,y-11,9,2,dark); rect(x-3,y-12,7,2,dark)
            rect(x-3,y-11,7,1,"F7EEDC")
            rect(x-3,y-9,7,9,dark); rect(x-2,y-9,5,8,"FFF6E4")
            rect(x-2,y-6,5,3,["tea":"86B9A2","cocoa":"DF8D73"][batch.recipeID ?? ""] ?? Self.newDish(batch.recipeID)?.tint ?? "B9784A")
            rect(x+1,y-9,1,2,"FFFFFF")
        }
    }

    private func bubble(_ x: Double, _ y: Double) {
        for (d,c) in [(1.0,"875841"),(0.0,"FFF1D8")] {
            rect(x-10-d,y-6-d,20+2*d,12+2*d,c); rect(x-8-d,y-8-d,16+2*d,16+2*d,c)
        }
        rect(x-4,y+8,4,3,"FFF1D8"); rect(x-6,y+12,2,2,"FFF1D8")
    }

    private func steam(_ x: Double, _ y: Double, _ beat: Int) {
        for i in [0,3] {
            let rise = (beat+i) % 6
            rect(x-1+Double(rise%3),y-Double(rise),1,2,"FFF5DC")
        }
    }

    private func serviceDish(_ recipe: String?, _ x: Double, _ y: Double) {
        if let added = Self.newDish(recipe) { trayDish(added, x: x, y: y); return }
        let dark = "77422D"
        switch recipe {
        case "bun", "cookie":
            rect(x-5,y-5,10,4,dark); rect(x-3,y-7,6,7,dark)
            rect(x-4,y-5,8,4,"EAA04F"); rect(x-3,y-6,6,4,"F8C575")
            if recipe == "cookie" {
                rect(x-3,y-5,2,2,dark); rect(x+1,y-3,2,2,dark); rect(x+2,y-6,1,1,dark)
            } else {
                rect(x-1,y-4,3,2,"AB572C")
                for dx in [-2.0,0.0,2.0] { rect(x+dx,y-6,1,1,dark) }
            }
        case "cake":
            rect(x-5,y-6,10,6,dark); rect(x-4,y-6,8,5,"FFF6D2")
            rect(x-4,y-4,8,1,"D25258"); rect(x-1,y-9,4,3,"D44349"); rect(x+1,y-10,2,1,"789452")
        default:
            let glaze = recipe == "tea" ? "86B9A2" : recipe == "cocoa" ? "DF8D73" : "FFEDC4"
            rect(x+3,y-6,4,4,dark); rect(x+4,y-5,2,2,glaze)
            rect(x-5,y-7,10,6,dark); rect(x-4,y-1,8,1,dark)
            rect(x-4,y-6,8,5,glaze); rect(x-3,y-6,6,2,recipe == "tea" ? "747D3C" : dark)
            rect(x-3,y-4,1,2,"FFF7CF")
        }
    }
}
