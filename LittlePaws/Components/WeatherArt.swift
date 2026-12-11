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

extension PixelPainter {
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
    func lightPool(_ x: Double, _ y: Double, width: Double, height: Double, strength: Double) {
        // Quantised scanlines keep the glow on the artwork's pixel grid.
        for band in stride(from:-height/2,to:height/2,by:2) {
            let halfWidth = sqrt(max(0,1-pow(band/(height/2),2))) * width/2
            context.fill(Path(CGRect(x:floor(x-halfWidth),y:floor(y+band),width:floor(halfWidth*2),height:2)),with:.color(Color(hex:"FFCB78").opacity(strength)))
        }
    }
}
