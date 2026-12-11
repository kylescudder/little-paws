import SwiftUI

// Each rectangle is placed on an authored pixel grid. No external art or runtime assets.
struct PixelPainter {
    var context: GraphicsContext
    func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ color: String) {
        context.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(Color(hex: color)))
    }
    func text(_ text: String, _ x: Double, _ y: Double, size: Double = 7, color: String = "514538") {
        context.draw(Text(text).font(.system(size: size, weight: .bold, design: .monospaced)).foregroundColor(Color(hex: color)), at: CGPoint(x: x, y: y))
    }
    func cat(_ x: Double, _ y: Double, color: String, accessory: String = "Bandana", step: Int = 0, scale: Double = 1, appearance: CatAppearance? = nil) {
        let outline = appearance?.shadow ?? "624D40"
        let light = appearance?.highlight ?? color
        let cream = "F2EBDD"
        func r(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ hex: String) { rect(x+a*scale, y+b*scale, c*scale, d*scale, hex) }
        r(3, 23, 21, 3, "A68C70")
        // Tail, rounded body, then the face: all details stay on the same pixel grid.
        r(20, 18, 5, 3, outline); r(23, 14, 3, 6, outline)
        r(21, 18, 3, 2, color); r(24, 14, 1, 5, light)
        r(7, 13, 13, 10, outline); r(8, 13, 11, 9, color)
        if appearance?.fluffy == true {
            r(6, 16, 2, 5, color); r(19, 16, 2, 5, color)
            r(5, 11, 17, 7, light); r(2, 11, 3, 4, color); r(22, 11, 2, 4, color)
        }
        let whitePaws = [.eddie, .echo, .charlie, .sal].contains(appearance)
        r(8, 22, 4, 3 + Double(step % 2), whitePaws ? cream : outline)
        r(16, 22, 4, 4 - Double(step % 2), whitePaws ? cream : outline)
        if [.eddie, .echo, .sal].contains(appearance) { r(10, 17, 8, 5, cream) }
        if appearance == .snips { r(8, 19, 3, 3, light); r(18, 21, 2, 3, light); r(23, 16, 2, 2, light) }
        if [.eddie, .duffy, .sal].contains(appearance) {
            r(8, 20, 3, 1, outline); r(17, 20, 2, 1, outline); r(23, 16, 3, 1, outline)
        }
        r(3, 2, 5, 10, outline); r(18, 2, 5, 10, outline)
        r(4, 3, 3, 7, appearance == .charlie ? "2D3033" : color)
        r(19, 3, 3, 7, appearance == .charlie ? "2D3033" : color)
        r(5, 4, 3, 5, "D9A194"); r(18, 4, 3, 5, "D9A194")
        r(5, 7, 16, 11, outline); r(3, 9, 20, 7, outline)
        r(5, 8, 16, 9, color); r(4, 10, 18, 5, color)
        switch appearance {
        case .ollie:
            r(6, 8, 6, 1, light); r(4, 10, 1, 4, light); r(18, 15, 3, 1, light)
        case .freddie:
            r(5, 9, 16, 2, light); r(2, 13, 3, 2, color); r(21, 13, 3, 2, color)
            r(7, 16, 4, 2, light); r(16, 16, 4, 2, light)
        case .eddie, .duffy, .sal:
            r(11, 8, 4, 1, light)
            r(7, 8, 2, 2, outline); r(11, 8, 1, 3, outline); r(14, 8, 1, 3, outline); r(18, 8, 2, 2, outline)
            r(4, 11, 2, 1, outline); r(4, 14, 3, 1, outline)
            r(20, 11, 2, 1, outline); r(19, 14, 3, 1, outline)
            r(9, 14, 9, 3, appearance == .duffy ? "DED0AE" : cream)
            if appearance == .sal { r(12, 11, 2, 4, cream) }
        case .echo:
            r(12, 9, 2, 3, cream); r(11, 12, 4, 2, cream); r(8, 14, 11, 3, cream)
        case .snips:
            r(18, 8, 3, 2, light); r(14, 10, 2, 5, light); r(15, 13, 3, 3, light)
            r(5, 15, 3, 2, "614A3B"); r(11, 16, 4, 1, light)
        case .charlie:
            r(5, 8, 6, 5, "2D3033"); r(4, 10, 5, 4, "2D3033")
            r(15, 8, 6, 5, "2D3033"); r(18, 10, 4, 4, "2D3033")
            r(12, 8, 2, 6, light); r(8, 14, 11, 3, light)
            r(21, 18, 4, 3, "2D3033"); r(23, 14, 3, 5, "2D3033")
        case nil: break
        }
        if appearance == .freddie {
            r(7, 12, 3, 1, outline); r(16, 12, 3, 1, outline)
            r(6, 11, 1, 1, outline); r(19, 11, 1, 1, outline)
        } else if let appearance {
            r(7, 11, 3, 2, appearance.eyes); r(16, 11, 3, 2, appearance.eyes)
            r(8, 11, 1, 2, "272A29"); r(17, 11, 1, 2, "272A29")
        } else { r(7, 11, 2, 3, outline); r(17, 11, 2, 3, outline) }
        r(12, 14, 3, 2, appearance?.nose ?? "9F6B60")
        r(13, 16, 1, 1, outline)
        r(3, 14, 4, 1, "CFC2AD"); r(20, 14, 4, 1, "CFC2AD")
        if accessory == "Bandana" { r(8, 18, 12, 2, "8B9D78"); r(12, 20, 4, 3, "8B9D78") }
        if accessory == "Bow" { r(3, 6, 4, 4, "C98A91"); r(8, 6, 4, 4, "C98A91"); r(7, 7, 2, 2, "A26873") }
        if accessory == "Chef hat" { r(6, 2, 14, 5, "FFF2D9"); r(8, 0, 10, 5, "FFF2D9") }
    }
    func tone(_ hex: String, _ amount: Double) -> String {
        let value = Int(hex, radix:16) ?? 0
        let channels = [16,8,0].map { shift in
            let base = Double((value >> shift) & 255)
            return Int(max(0,min(255,base + (amount >= 0 ? 255-base : base)*amount)))
        }
        return String(format:"%02X%02X%02X",channels[0],channels[1],channels[2])
    }
    func grain(_ x: Double, _ y: Double, width: Int, height: Int, color: String) {
        let seed = abs(Int(x*7+y*13))
        for i in 0..<max(1,height/4) {
            let length = min(3+(seed+i*7)%9,width)
            let xx = x+Double((seed+i*i*11+i*17)%max(1,width-length))
            rect(xx,y+Double(i*4+1),Double(length),1,tone(color,i%2 == 0 ? -0.075 : 0.10))
        }
    }
    func furniture(_ item: Furniture, _ x: Double, _ y: Double, rotated: Bool = false) {
        let c = item.color
        let dark = tone(c,-0.35)
        let shade = tone(c,-0.17)
        let light = tone(c,0.24)
        switch item.category {
        case .shelves:
            rect(x-18,y-36,36,53,dark); rect(x-15,y-33,30,46,c)
            for row in 0..<3 {
                let yy = y-29+Double(row*14)
                rect(x-14,yy,28,11,"5D5043")
                for col in 0..<6 {
                    let colors = ["A8B38B","C58E78","D9BE82","8CA8AC","B19BAE","E7D2A0"]
                    rect(x-12+Double(col*4),yy+Double(col%2),3,10-Double(col%2),colors[(col+row)%6])
                }
                // Book spines, page edges and the shelf's worn front lip.
                for col in 0..<6 {
                    rect(x-11+Double(col*4),yy+3,1,5,"E4CFAC")
                    rect(x-12+Double(col*4),yy+8,2,1,"796851")
                }
                rect(x-16,yy+11,32,3,c); rect(x-15,yy+11,30,1,light)
                grain(x-14,yy+12,width:27,height:2,color:c)
            }
        case .tables:
            rect(x-18,y+7,38,7,"AE906E")
            rect(x-18,y-10,38,20,dark); rect(x-16,y-12,34,21,c)
            if item.name == "Pink terrazzo" {
                for i in 0..<16 { rect(x-13+Double(i*11%27),y-9+Double(i*7%15),2,1,i%2 == 0 ? "F0D2BE" : "B47878") }
            } else if item.name == "Cloud white" { rect(x-13,y-9,26,1,"FFF0D5"); rect(x-14,y+6,29,1,shade) }
            else { grain(x-14,y-8,width:27,height:15,color:c) }
            rect(x-14,y-10,30,2,light); rect(x-15,y+8,3,10,dark); rect(x+13,y+8,3,10,dark)
            rect(x-24,y-3,6,13,dark); rect(x-25,y-4,6,7,c)
            rect(x+21,y-3,6,13,dark); rect(x+21,y-4,6,7,c)
            rect(x-7,y-4,7,5,"FFF0D3"); rect(x-5,y-3,3,2,"9B7452")
            rect(x+6,y-5,4,6,"F1DDAD"); rect(x+7,y-10,2,5,"6E8C5E"); rect(x+5,y-11,6,3,"89A675")
        case .chairs:
            rect(x-8,y-9,16,16,dark); rect(x-6,y-10,12,11,c)
            if item.name == "Velvet" {
                rect(x-5,y-9,10,2,light); rect(x-4,y-5,8,5,shade)
                rect(x-1,y-4,2,2,dark); rect(x-6,y+3,12,2,light)
            } else if item.name == "Wicker" {
                for row in 0..<5 { for col in 0..<5 {
                    rect(x-5+Double(col*2),y-8+Double(row*2),1,1,(row+col)%2 == 0 ? light : shade)
                } }
            } else {
                for xx in [-4.0,0,4] { rect(x+xx,y-7,1,9,light) }
                rect(x-5,y-8,10,1,shade)
            }
            rect(x-8,y+3,16,6,c); rect(x-7,y+3,14,1,light); rect(x-7,y+7,14,1,shade)
            rect(x-7,y+9,3,8,dark); rect(x+4,y+9,3,8,dark)
            rect(x-7,y+10,1,6,light); rect(x+4,y+10,1,6,light)
        case .lamps:
            rect(x-10,y+12,22,4,shade); rect(x-7,y+9,15,4,dark)
            rect(x-6,y+9,13,1,light); rect(x-1,y-18,3,28,dark); rect(x,y-16,1,25,"C7AD7E")
            switch item.name {
            case "Paper lantern":
                rect(x-10,y-29,21,17,c); rect(x-7,y-32,15,23,c)
                for yy in stride(from:-29,to:-11,by:3) { rect(x-9,y+Double(yy),19,1,shade) }
                rect(x-5,y-30,3,18,light); rect(x-5,y-33,11,2,dark)
            case "Amber globe":
                rect(x-10,y-29,21,14,c); rect(x-6,y-33,13,22,c)
                rect(x-7,y-29,3,10,light); rect(x-4,y-31,7,2,"F5D69A")
                rect(x-8,y-16,17,2,shade)
            case "Tulip":
                rect(x-11,y-30,6,11,c); rect(x-4,y-34,8,17,c); rect(x+5,y-30,6,11,c)
                rect(x-8,y-23,16,8,c); rect(x-3,y-31,2,12,light)
                rect(x-6,y-16,12,2,"F7DEAB")
            case "Library":
                rect(x-12,y-30,25,12,c); rect(x-9,y-33,19,4,c)
                rect(x-10,y-30,20,2,light); rect(x-12,y-20,25,2,shade)
                rect(x-10,y-17,21,2,"F6D699"); rect(x+7,y-15,1,11,"B59964")
            case "Star":
                rect(x-4,y-35,8,25,c); rect(x-12,y-28,25,9,c)
                rect(x-8,y-31,17,15,c); rect(x-2,y-32,3,18,light)
                rect(x-10,y-24,21,2,"F5DEA5")
            default:
                rect(x-13,y-25,26,10,c); rect(x-10,y-30,20,8,c); rect(x-6,y-33,12,5,c)
                rect(x-7,y-30,7,2,light); rect(x+4,y-27,5,2,shade)
                rect(x-9,y-22,3,2,"F2D9BA"); rect(x+3,y-29,3,2,"F2D9BA")
                rect(x-11,y-17,22,3,"F5D78E"); rect(x-7,y-16,14,2,"E4C183")
            }
        case .plants:
            rect(x-8,y+4,16,13,"98654B"); rect(x-7,y+4,13,11,"BB825B")
            rect(x-10,y+2,20,4,"D59D70"); rect(x-8,y+2,16,1,"E5B485")
            rect(x-6,y+7,2,6,"D49B71"); rect(x+5,y+6,1,9,"9C694F")
            rect(x-7,y+4,14,1,"6B5D46")
            if item.name == "Monstera" {
                rect(x-1,y-29,2,31,dark)
                for i in 0..<3 {
                    let yy=y-27+Double(i*10)
                    rect(x-12,yy+1,9,6,shade); rect(x-10,yy-1,7,8,c)
                    rect(x-14,yy+2,3,2,c); rect(x-9,yy,4,2,light)
                    rect(x-8,yy+3,8,1,dark); rect(x-5,yy+5,2,2,dark)
                    rect(x+3,yy-5,9,6,c); rect(x+2,yy-3,12,3,c)
                    rect(x+4,yy-6,6,2,light); rect(x+1,yy-1,8,1,shade)
                    rect(x+5,yy-4,1,5,shade); rect(x+9,yy-1,2,2,dark)
                }
            } else if item.name == "Cactus" {
                rect(x-4,y-26,8,28,c); rect(x-2,y-29,4,3,c)
                rect(x-10,y-18,4,12,c); rect(x-7,y-10,6,4,c)
                rect(x+6,y-22,4,14,c); rect(x+2,y-12,7,4,c)
                for yy in stride(from:-24,to:0,by:4) { rect(x-2,y+Double(yy),1,2,light); rect(x+2,y+Double(yy),1,1,dark) }
                rect(x-2,y-31,4,3,"DCA4AD")
            } else {
                rect(x-1,y-29,2,31,dark)
                let fern = item.name == "Little fern"
                for i in 0..<5 {
                    let yy=y-27+Double(i*6)
                    let width = fern ? 9-i : item.name == "Olive tree" ? 7 : 11
                    rect(x-Double(width),yy,Double(width),fern ? 2 : 4,shade)
                    rect(x+1,yy-3,Double(width),fern ? 2 : 5,c)
                    rect(x-Double(width)+2,yy-1,Double(max(2,width-3)),2,c)
                    rect(x+2,yy-3,Double(max(2,width-4)),1,light)
                    if item.name == "Monstera" { rect(x-4,yy+1,2,2,dark); rect(x+7,yy,1,2,dark) }
                    if item.name == "Wildflowers" {
                        for xx in [-6.0,7] { rect(x+xx,yy-2,4,3,c); rect(x+xx+1,yy-1,1,1,"EFCE87") }
                    }
                }
                if item.name == "Trailing ivy" {
                    for i in 0..<6 { rect(x+9+Double(i%2*2),y-8+Double(i*4),4,3,i%2 == 0 ? c : light) }
                }
            }
        case .art:
            rect(x-15,y-22,30,29,dark); rect(x-12,y-19,24,23,"EEDBB9")
            rect(x-9,y-16,18,17,c)
            if item.name == "Sleepy cat" { cat(x-8,y-17,color:"E1BB80",accessory:"None",scale:0.6) }
            else if item.name == "Moonrise" {
                rect(x-9,y-7,18,8,shade); rect(x-4,y-12,8,7,"EADBB6"); rect(x-1,y-13,6,6,c)
                rect(x+6,y-14,1,1,"F3E6C7"); rect(x-7,y-12,1,1,"F3E6C7")
            } else if item.name == "Tiny seaside" {
                rect(x-9,y-5,18,6,"759CA1"); rect(x-8,y-2,7,1,"E0D8BB")
                rect(x+2,y-12,1,10,"6D6555"); rect(x-2,y-10,4,5,"EFE4C7"); rect(x-3,y-3,10,2,"A97D5C")
            } else if item.name == "Croissant club" {
                rect(x-6,y-9,12,6,"B77F4A"); rect(x-4,y-11,8,8,"DEB16E")
                for i in 0..<3 { rect(x-3+Double(i*3),y-9,1,4,"A87146") }
            } else {
                rect(x-1,y-16,1,17,"657A54")
                for i in 0..<3 { rect(x-6,y-15+Double(i*5),5,2,"8CA075"); rect(x,y-13+Double(i*5),6,2,"6F8759") }
            }
            rect(x-14,y-21,28,1,light); rect(x+12,y-19,1,24,shade)
        case .counters:
            rect(x-23,y-15,46,32,dark); rect(x-21,y-10,42,25,c)
            rect(x-25,y-18,50,8,"E4D4AC"); rect(x-19,y-7,17,18,"D6B58B"); rect(x+2,y-7,17,18,"D6B58B")
            if item.name == "Rose tile" {
                for yy in stride(from:-8,to:12,by:5) { rect(x-19,y+Double(yy),36,1,light) }
                for xx in stride(from:-18,to:18,by:6) { rect(x+Double(xx),y-7,1,19,shade) }
            } else { grain(x-17,y-5,width:13,height:16,color:c); grain(x+4,y-5,width:13,height:16,color:c) }
            rect(x-23,y-17,46,1,"F7E6BF"); rect(x-14,y-1,4,2,dark); rect(x+11,y-1,4,2,dark)
            rect(x-14,y-1,3,1,light); rect(x+11,y-1,3,1,light)
        case .rugs:
            rect(x-23,y-12,46,30,c)
            for i in 0..<7 { rect(x-26,y-10+Double(i*4),3,1,"E2C89E"); rect(x+23,y-10+Double(i*4),3,1,"E2C89E") }
            rect(x-19,y-8,38,22,"D8BA91"); rect(x-15,y-5,30,16,c)
            for row in 0..<9 { for col in 0..<16 {
                if (row+col)%3 == 0 { rect(x-14+Double(col*2),y-5+Double(row*2),1,1,light) }
            } }
            for i in 0..<5 { rect(x-11+Double(i*5),y-1+Double(i%2*5),3,3,shade) }
        case .boards:
            rect(x-20,y-27,40,36,dark); rect(x-17,y-24,34,30,c)
            if item.name == "Train board" {
                for row in 0..<4 { for col in 0..<7 { rect(x-14+Double(col*4),y-20+Double(row*6),3,4,"DDD9BC") } }
            } else {
                let ink = item.name == "Brown paper" || item.name == "Letter board" ? "5A4939" : "F0DABB"
                if item.name == "Letter board" { for yy in stride(from:-22,to:5,by:3) { rect(x-15,y+Double(yy),30,1,shade) } }
                if item.name == "Brown paper" { grain(x-15,y-21,width:29,height:26,color:c); rect(x-12,y-24,5,3,"DBC393") }
                text("MENU", x,y-17,size:6,color:ink)
                for i in 0..<3 { rect(x-11,y-10+Double(i*5),14-Double(i%2*3),1,ink); rect(x+8,y-10+Double(i*5),3,1,ink) }
            }
        }
    }
}
struct CatPortrait: View {
    var cat: CatStaff
    var body: some View {
        Canvas { context, size in
            var ctx = context
            let scale = min(size.width/32,size.height/32)
            ctx.scaleBy(x: scale,y: scale)
            PixelPainter(context: ctx).cat(3, 2, color: cat.color, accessory: cat.accessory, appearance: cat.appearance)
        }.accessibilityLabel("\(cat.name), \(cat.appearance?.description ?? "a little cat") wearing \(cat.accessory)")
    }
}
struct FurniturePortrait: View {
    var item: Furniture
    var body: some View {
        Canvas { context, size in
            var ctx = context
            let scale = min(size.width/60,size.height/62)
            ctx.translateBy(x:size.width/2,y:size.height*0.6)
            ctx.scaleBy(x:scale,y:scale)
            PixelPainter(context:ctx).furniture(item,0,0)
        }.accessibilityHidden(true)
    }
}
