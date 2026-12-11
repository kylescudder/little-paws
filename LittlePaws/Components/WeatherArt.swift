import SwiftUI

struct OutdoorPalette {
    let sky: String
    let horizon: String
    let ground: String
    let leaf: String
    let lightLeaf: String
    init(season: CafeSeason) {
        switch season {
        case .spring: (sky,horizon,ground,leaf,lightLeaf) = ("BCD7DB","DFE5CE","A8BA8A","71976F","A3BE89")
        case .summer: (sky,horizon,ground,leaf,lightLeaf) = ("A8D3DF","E8E6BC","A8B977","557E65","82A573")
        case .autumn: (sky,horizon,ground,leaf,lightLeaf) = ("B3C3CD","DDD2B8","B8A07C","A0664B","D1A065")
        case .winter: (sky,horizon,ground,leaf,lightLeaf) = ("A9BFCD","D8E2E1","DCE5DF","718D8A","B7CCC6")
        }
    }
}

enum CafeLighting {
    /// How deep the unlit corners of the room are. Rain and evening deepen it; lamps and windows cut through.
    static func shade(weather: WeatherKind, evening: Double) -> Double {
        let sky = weather == .rain || weather == .cloudy ? 0.1 : weather == .snow ? 0.05 : 0
        return min(0.76, 0.5 + sky + evening * 0.4)
    }
    /// Daylight through the glass fades with clouds and the evening.
    static func daylight(weather: WeatherKind, evening: Double) -> Double {
        let sky = weather == .clear ? 1.0 : weather == .windy ? 0.8 : weather == .snow ? 0.65 : 0.45
        return sky * max(0.15, 1 - evening * 1.4)
    }
}

extension PixelPainter {
    func reader(_ x: Double, _ y: Double, index: Int, time: TimeInterval) {
        let coats = ["B9A48A","8E8A99","D7A77B"], covers = ["8C4F45","4F6E68","6B5A86"]
        let coat = coats[index % coats.count], cover = covers[index % covers.count]
        // A little side table carries the reader's warm drink.
        rect(x+10,y+4,8,2,"7A5A44"); rect(x+11,y+4,6,1,"9C7859"); rect(x+12,y+6,3,9,"5E4535")
        rect(x+11,y,5,4,"EFE3CA"); rect(x+16,y+1,1,2,"EFE3CA"); rect(x+11,y,5,1,"6E4A35")
        for i in 0..<3 {
            let rise = (time*1.3 + Double(i)/3 + Double(index)*0.4).truncatingRemainder(dividingBy:1)
            rect(floor(x+12+Double((i+Int(time*2))%2)),floor(y-2-rise*8),1,2,"F6EEDF")
        }
        cat(x-10,y-17,color:coat,accessory:"None",scale:0.8)
        // Lowered eyes: absorbed in the story, not watching the room. An occasional slow blink.
        let blink = Int(time*0.9 + Double(index)*2.3) % 6 == 0
        for eye in [x-4.4, x+3.6] {
            rect(eye,y-8.2,1.6,2.4,coat)
            rect(eye,y-(blink ? 7.4 : 6.8),1.6,blink ? 0.8 : 1.2,"3E3029")
        }
        // The open book rests in the lap, held in both paws.
        rect(x-7,y,15,6,cover); rect(x-6,y-1,6,5,"F4E8CE"); rect(x+1,y-1,6,5,"EADBBB")
        rect(x,y-1,1,6,tone(cover,-0.3))
        for line in 0..<2 { rect(x-5,y+Double(line*2),4,1,"CDBB9D"); rect(x+2,y+Double(line*2),4-Double(line),1,"C5B293") }
        rect(x-8,y+1,2,2,coat); rect(x+7,y+1,2,2,coat)
        // Every few seconds a page lifts and turns from right to left.
        let turn = (time*0.28 + Double(index)*0.37).truncatingRemainder(dividingBy:1)
        if turn < 0.12 {
            switch Int(turn/0.04) {
            case 0: rect(x+1,y-3,6,2,"FBF3DF")
            case 1: rect(x-1,y-6,3,6,"FBF3DF")
            default: rect(x-7,y-3,6,2,"FBF3DF")
            }
        }
    }
    func waitingBook(_ x: Double, _ y: Double) {
        rect(x-6,y+3,13,4,"7C5442"); rect(x-5,y+2,5,3,"F2E6CA"); rect(x+1,y+2,5,3,"E6D6B5")
        rect(x,y+2,1,4,"5E3E31"); rect(x+3,y+5,1,3,"B65F5A")
    }
    func outdoors(in bounds: CGRect, season: CafeSeason, weather: CafeWeather, time: TimeInterval, evening: Double) {
        var ctx = context
        ctx.clip(to: Path(bounds))
        let p = PixelPainter(context:ctx)
        let palette = OutdoorPalette(season:season)
        let x=bounds.minX, y=bounds.minY, w=bounds.width, h=bounds.height
        let wet = weather.kind == .rain || weather.kind == .cloudy
        p.rect(x,y,w,h,wet ? "8096A4" : palette.sky)
        p.rect(x,y+h*0.45,w,h*0.55,wet ? "ACB9B9" : palette.horizon)
        p.rect(x,y+h*0.67,w,h*0.33,palette.ground)
        if weather.kind == .clear {
            p.rect(x+w*0.72,y+h*0.15,8,6,"F5E3A4")
            p.rect(x+w*0.72+2,y+h*0.15-2,4,10,"F5E3A4")
        }
        for i in 0..<5 {
            let xx=x+Double(i)*w/4-8
            let yy=y+h*0.15+Double(i%2)*h*0.12
            p.rect(xx,yy,14,3,wet ? "8FA8B6" : "E1E7DF")
            p.rect(xx+3,yy-2,8,2,wet ? "9DB2BC" : "EDF0DF")
        }
        let gust=weather.gust(at:time)
        for i in 0..<6 {
            let xx=x+Double(i)*w/5-5
            let yy=y+h*0.43+Double(i%2)*h*0.13
            p.rect(xx+5,yy+4,2,h*0.4,"786E5C")
            for tier in 0..<3 {
                let sway = floor(gust*Double(tier+1))
                let ty=yy+Double(tier)*4
                p.rect(xx-1+sway,ty,14,6,palette.leaf)
                p.rect(xx+2+sway,ty-2,8,4,palette.lightLeaf)
                p.rect(xx+1+sway,ty+3,3,2,palette.lightLeaf)
                if season == .winter { p.rect(xx+1+sway,ty-2,10,2,"EDF0E6") }
                if season == .spring && i%2 == 0 { p.rect(xx+4+sway,ty,2,2,"E9C2BE") }
            }
        }
        // A little fence and seasonal ground cover belong to the world beyond the glass.
        p.rect(x,y+h*0.8,w,2,season == .winter ? "B4C3C2" : "9A8B72")
        for i in 0..<18 {
            let xx=x+Double((i*17)%97)/97*w
            let yy=y+h*0.83+Double((i*7)%13)/80*h
            if season == .winter { p.rect(xx,yy,7,2,"EFF1E8"); p.rect(xx+1,yy+2,8,1,"BACED0") }
            else if season == .autumn {
                p.rect(xx,yy,3,2,i%2 == 0 ? "9E6046" : "D0A05C"); p.rect(xx+1,yy-1,1,1,"E1BA7B")
            } else {
                p.rect(xx,yy,1,2,palette.leaf)
                if season == .spring { p.rect(xx,yy-1,2,1,i%2 == 0 ? "F1D5CA" : "F1DE9B") }
            }
        }
        if wet || evening > 0 {
            p.context.fill(Path(bounds),with:.color(Color(hex:"344E6E").opacity(wet ? 0.24 + evening*0.20 : evening*0.25)))
        }
        // Precipitation is clipped to outdoors, never painted over the café or its controls.
        if weather.kind == .rain || weather.kind == .snow {
            for i in 0..<42 {
                let speed = weather.kind == .rain ? 36.0 : 7.0
                let drift = weather.kind == .rain ? 3.0 : 2.0
                let xx=x+(Double(i*19)+time*drift+gust*5).truncatingRemainder(dividingBy:w)
                let yy=y+(Double(i*13)+time*speed).truncatingRemainder(dividingBy:h)
                if weather.kind == .rain {
                    p.rect(floor(xx),floor(yy),1,3,"D3E1DE")
                    if i%6 == 0 { p.rect(floor(xx)-1,y+h-2,3,1,"BDCFD0") }
                } else {
                    p.rect(floor(xx),floor(yy),2,1,"F7F3E8")
                    if i%3 == 0 { p.rect(floor(xx)+1,floor(yy)-1,1,3,"F7F3E8") }
                }
            }
        }
        if gust > 0.05 {
            for i in 0..<8 {
                let xx=x+(Double(i*29)+time*16).truncatingRemainder(dividingBy:w)
                let yy=y+h*0.4+Double(i%4)*h*0.12
                if season == .autumn {
                    p.rect(floor(xx),floor(yy),3,2,i%2 == 0 ? "C28A50" : "A76B4E")
                } else { p.rect(floor(xx),floor(yy),5,1,"DDE5DA") }
            }
        }
    }
    /// A stepped trapezoid of daylight falling from a window onto the floor.
    func lightShaft(_ x: Double, top: Double, bottom: Double, topWidth: Double, bottomWidth: Double, strength: Double, color: String) {
        for y in stride(from:top,to:bottom,by:2) {
            let t = (y-top)/(bottom-top)
            let width = floor((topWidth + (bottomWidth-topWidth)*t)/2)*2
            context.fill(Path(CGRect(x:floor(x-width/2),y:y,width:width,height:2)),with:.color(Color(hex:color).opacity(strength*(1-t*0.55))))
        }
    }
    func lightPool(_ x: Double, _ y: Double, width: Double, height: Double, strength: Double, color: String = "FFCB78") {
        // Quantised scanlines keep the glow on the artwork's pixel grid.
        for band in stride(from:-height/2,to:height/2,by:2) {
            let halfWidth = sqrt(max(0,1-pow(band/(height/2),2))) * width/2
            context.fill(Path(CGRect(x:floor(x-halfWidth),y:floor(y+band),width:floor(halfWidth*2),height:2)),with:.color(Color(hex:color).opacity(strength)))
        }
    }
}
