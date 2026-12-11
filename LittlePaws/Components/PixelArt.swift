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
    var look: FurnitureLook? = nil
    var body: some View {
        Canvas { context, size in
            var ctx = context
            let scale = min(size.width/60,size.height/62)
            ctx.translateBy(x:size.width/2,y:size.height*0.6)
            ctx.scaleBy(x:scale,y:scale)
            PixelPainter(context:ctx).furniture(item,look:look ?? item.defaultLook,0,0)
        }.accessibilityHidden(true)
    }
}
