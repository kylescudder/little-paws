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
    func cat(_ x: Double, _ y: Double, color: String, accessory: String = "Bandana", step: Int = 0, scale: Double = 1) {
        let outline = "624D40"
        func r(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ hex: String) { rect(x+a*scale, y+b*scale, c*scale, d*scale, hex) }
        r(3, 23, 21, 3, "A68C70")
        r(7, 13, 13, 10, outline); r(8, 13, 11, 9, color)
        r(3, 2, 5, 10, outline); r(18, 2, 5, 10, outline)
        r(5, 4, 3, 5, "D9A194"); r(18, 4, 3, 5, "D9A194")
        r(5, 7, 16, 11, outline); r(3, 9, 20, 7, outline)
        r(5, 8, 16, 9, color); r(4, 10, 18, 5, color)
        r(7, 11, 2, 3, outline); r(17, 11, 2, 3, outline)
        r(12, 14, 3, 2, "9F6B60"); r(11, 16, 5, 1, "F0DEC4")
        r(5, 14, 4, 1, "E3C8A8"); r(18, 14, 5, 1, "E3C8A8")
        r(8, 23, 4, 2 + Double(step % 2), outline); r(16, 23, 4, 3 - Double(step % 2), outline)
        r(21, 18, 4, 3, color); r(23, 15, 3, 5, color)
        if accessory == "Bandana" { r(8, 18, 12, 2, "8B9D78"); r(12, 20, 4, 3, "8B9D78") }
        if accessory == "Bow" { r(3, 6, 4, 4, "C98A91"); r(8, 6, 4, 4, "C98A91"); r(7, 7, 2, 2, "A26873") }
        if accessory == "Chef hat" { r(6, 2, 14, 5, "FFF2D9"); r(8, 0, 10, 5, "FFF2D9") }
    }
    func furniture(_ item: Furniture, _ x: Double, _ y: Double, rotated: Bool = false) {
        let c = item.color
        let dark = "735845"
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
                rect(x-16,yy+11,32,3,c)
            }
        case .tables:
            rect(x-18,y+7,38,7,"AE906E")
            rect(x-18,y-10,38,20,dark); rect(x-16,y-12,34,21,c)
            rect(x-14,y-10,30,2,"E4C797"); rect(x-15,y+8,3,10,dark); rect(x+13,y+8,3,10,dark)
            rect(x-24,y-3,6,13,dark); rect(x-25,y-4,6,7,c)
            rect(x+21,y-3,6,13,dark); rect(x+21,y-4,6,7,c)
            rect(x-7,y-4,7,5,"FFF0D3"); rect(x-5,y-3,3,2,"9B7452")
            rect(x+6,y-5,4,6,"F1DDAD"); rect(x+7,y-10,2,5,"6E8C5E"); rect(x+5,y-11,6,3,"89A675")
        case .chairs:
            rect(x-8,y-9,16,16,dark); rect(x-6,y-10,12,11,c); rect(x-8,y+3,16,6,c)
            rect(x-7,y+9,3,8,dark); rect(x+4,y+9,3,8,dark)
        case .lamps:
            rect(x-10,y+12,22,4,"AA8D6F"); rect(x-7,y+9,15,4,dark)
            rect(x-1,y-18,3,28,dark)
            rect(x-13,y-25,26,10,c); rect(x-10,y-30,20,8,c); rect(x-6,y-33,12,5,c)
            rect(x-11,y-17,22,3,"F5D78E"); rect(x-7,y-16,14,2,"E4C183")
            if item.name == "Star" { rect(x-3,y-39,6,10,c); rect(x-17,y-28,34,4,c) }
        case .plants:
            rect(x-8,y+4,16,13,"B57855"); rect(x-10,y+2,20,4,"D59D70")
            rect(x-2,y-21,4,25,"657B51")
            for i in 0..<4 {
                let dy = Double(i*6)
                rect(x-12+Double(i%2)*3,y-23+dy,12,5,c)
                rect(x+1,y-27+dy,11-Double(i%2)*3,6,c)
            }
            if item.name == "Wildflowers" { for i in 0..<3 { rect(x-10+Double(i*8),y-29+Double(i%2*5),6,6,"DFA6B0") } }
        case .art:
            rect(x-15,y-22,30,29,dark); rect(x-12,y-19,24,23,"EEDBB9")
            rect(x-9,y-16,18,17,c)
            if item.name == "Sleepy cat" { cat(x-8,y-17,color:"E1BB80",accessory:"None",scale:0.6) }
            else { rect(x-6,y-10,12,3,"F4DAB3"); rect(x-2,y-15,3,16,"70845E") }
        case .counters:
            rect(x-23,y-15,46,32,dark); rect(x-21,y-10,42,25,c)
            rect(x-25,y-18,50,8,"E4D4AC"); rect(x-19,y-7,17,18,"D6B58B"); rect(x+2,y-7,17,18,"D6B58B")
            rect(x-14,y-1,4,3,dark); rect(x+11,y-1,4,3,dark)
        case .rugs:
            rect(x-23,y-12,46,30,c)
            for i in 0..<7 { rect(x-26,y-10+Double(i*4),3,1,"E2C89E"); rect(x+23,y-10+Double(i*4),3,1,"E2C89E") }
            rect(x-19,y-8,38,22,"D8BA91"); rect(x-15,y-5,30,16,c)
        case .boards:
            rect(x-20,y-27,40,36,dark); rect(x-17,y-24,34,30,c)
            if item.name == "Train board" {
                for row in 0..<4 { for col in 0..<7 { rect(x-14+Double(col*4),y-20+Double(row*6),3,4,"DDD9BC") } }
            } else {
                text("MENU", x,y-17,size:6,color:"F9E9C8")
                for i in 0..<3 { rect(x-11,y-10+Double(i*5),22,1,"F0DABB") }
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
            PixelPainter(context: ctx).cat(3, 2, color: cat.color, accessory: cat.accessory)
        }.accessibilityLabel("\(cat.name), a little cat wearing \(cat.accessory)")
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
