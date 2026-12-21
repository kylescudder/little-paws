import SwiftUI

// Floors and walls. Each pattern draws into any rectangle, so the room and the catalogue swatches
// share exactly the same art. Floor patterns line up with the 44×31 placement grid from the origin.
extension PixelPainter {
    private func scatter(_ a: Int, _ b: Int) -> Int { ((a &* 73_856_093) ^ (b &* 19_349_663)) & 0x7fff_ffff }

    func floorSurface(_ finish: SurfaceFinish, in bounds: CGRect) {
        var ctx = context
        ctx.clip(to: Path(bounds))
        let p = PixelPainter(context: ctx)
        let a = finish.palette.color(0), b = finish.palette.color(1)
        let ox = Double(bounds.minX), oy = Double(bounds.minY)
        let cols = Int((bounds.width / 44).rounded(.up)), rows = Int((bounds.height / 31).rounded(.up))
        switch finish.pattern.id {
        case "planks":
            // Three boards to each grid row, with staggered joints and a little grain.
            for band in 0..<(rows * 3) {
                let y = oy + Double(band / 3) * 31 + [0.0, 10, 20][band % 3], h: Double = band % 3 == 2 ? 11 : 10
                let offset = Double((band * 29) % 66)
                var x = ox - offset, segment = 0
                while x < bounds.maxX {
                    let base = (band + segment) % 3 == 0 ? b : a
                    let board = p.tone(base, Double(scatter(band, segment) % 5 - 2) * 0.015)
                    p.rect(x, y, 66, h, board)
                    p.grain(x + 3, y + 1, width: 60, height: Int(h) - 1, color: board)
                    p.rect(x, y, 1, h, p.tone(a, -0.22))
                    if scatter(segment, band) % 9 == 0 { p.rect(x + 30, y + 4, 4, 1, p.tone(board, -0.14)); p.rect(x + 28, y + 3, 8, 1, p.tone(board, -0.05)) }
                    p.rect(x, y + h - 1, 66, 1, p.tone(a, -0.2))
                    x += 66; segment += 1
                }
            }
        case "parquet":
            // Basketweave blocks: three slats lying one way, then the other.
            for row in 0..<(rows * 2) { for col in 0..<(cols * 2) {
                let x = ox + Double(col) * 22, y = oy + Double(row / 2) * 31 + (row % 2 == 0 ? 0 : 15), h: Double = row % 2 == 0 ? 15 : 16
                let across = (row + col) % 2 == 0
                p.rect(x, y, 22, h, across ? a : b)
                if across { for line in 1..<3 { p.rect(x, y + Double(line) * 5, 22, 1, p.tone(a, -0.16)) } }
                else { for line in 1..<4 { p.rect(x + Double(line) * 5.5, y, 1, h, p.tone(b, -0.16)) } }
                p.rect(x, y, 22, 1, p.tone(a, 0.1)); p.rect(x + 21, y, 1, h, p.tone(a, -0.24))
            } }
        case "concrete":
            p.rect(ox, oy, bounds.width, bounds.height, a)
            let specks = Int(bounds.width * bounds.height / 120)
            for i in 0..<specks {
                let n = scatter(i, 7)
                p.rect(ox + Double(n % Int(bounds.width)), oy + Double((n / 977) % Int(bounds.height)), i % 3 == 0 ? 2 : 1, 1, p.tone(i % 2 == 0 ? a : b, i % 2 == 0 ? -0.05 : 0.06))
            }
            for col in stride(from: 0, through: cols, by: 2) { p.rect(ox + Double(col) * 44, oy, 1, bounds.height, p.tone(a, -0.1)) }
            for row in stride(from: 0, through: rows, by: 2) { p.rect(ox, oy + Double(row) * 31, bounds.width, 1, p.tone(a, -0.1)) }
            for i in 0..<max(1, cols / 2) { p.rect(ox + 12 + Double(i) * 88, oy + 20 + Double(i % 3) * 40, 26, 1, p.tone(a, 0.1)) }
        case "terrazzo":
            p.rect(ox, oy, bounds.width, bounds.height, a)
            let chips = [finish.palette.color(1), finish.palette.color(2), p.tone(a, -0.15)]
            for row in 0..<rows { for col in 0..<cols {
                for i in 0..<14 {
                    let n = scatter(row * 31 + col, i)
                    let size: Double = n % 5 == 0 ? 2 : 1
                    p.rect(ox + Double(col) * 44 + Double(n % 42), oy + Double(row) * 31 + Double((n / 43) % 29), size + Double(n % 2), size, chips[i % 3])
                }
            } }
        case "quarry":
            let grout = p.mix(a, "D9CBB6", 0.55)
            p.rect(ox, oy, bounds.width, bounds.height, grout)
            for row in 0..<(rows * 2) { for col in 0..<(cols * 2) {
                let x = ox + Double(col) * 22, y = oy + Double(row / 2) * 31 + (row % 2 == 0 ? 0 : 15), h: Double = row % 2 == 0 ? 15 : 16
                let tile = scatter(row, col) % 3 == 0 ? b : a
                p.rect(x, y, 21, h - 1, tile); p.rect(x + 1, y, 19, 1, p.tone(tile, 0.12)); p.rect(x + 20, y + 1, 1, h - 2, p.tone(tile, -0.1))
            } }
        case "carpet":
            p.rect(ox, oy, bounds.width, bounds.height, a)
            let fibres = Int(bounds.width * bounds.height / 60)
            for i in 0..<fibres {
                let n = scatter(i, 3)
                p.rect(ox + Double(n % Int(bounds.width)), oy + Double((n / 911) % Int(bounds.height)), 1, 1, i % 3 == 0 ? b : p.tone(a, i % 2 == 0 ? 0.07 : -0.06))
            }
        default:
            // Checkerboard: the original big tiles, one to each placement square.
            for row in 0..<rows { for col in 0..<cols {
                let x = ox + Double(col) * 44, y = oy + Double(row) * 31
                let tile = (row + col) % 2 == 0 ? a : b
                p.rect(x, y, 44, 31, tile)
                p.rect(x, y + 30, 44, 1, "B58E68")
                p.rect(x + 2, y + 1, 40, 1, p.tone(tile, 0.14)); p.rect(x + 42, y + 2, 1, 27, p.tone(tile, -0.12))
                for speck in 0..<5 { p.rect(x + 5 + Double((speck * 9 + row) % 33), y + 4 + Double((speck * 7 + col) % 22), 1, 1, p.tone(tile, speck % 2 == 0 ? -0.065 : 0.09)) }
            } }
        }
    }

    func wallSurface(_ finish: SurfaceFinish, in bounds: CGRect) {
        var ctx = context
        ctx.clip(to: Path(bounds))
        let p = PixelPainter(context: ctx)
        let a = finish.palette.color(0), b = finish.palette.color(1), c = finish.palette.color(2)
        let ox = bounds.minX, oy = bounds.minY, w = bounds.width, h = bounds.height
        p.rect(ox, oy, w, h, a)
        switch finish.pattern.id {
        case "pinstripe":
            for x in stride(from: ox + 5, to: bounds.maxX, by: 14) { p.rect(x, oy, 1, h - 2, b) }
        case "stripes":
            for x in stride(from: ox + 2, to: bounds.maxX, by: 14) { p.rect(x, oy, 7, h, b); p.rect(x, oy, 1, h, p.tone(b, 0.12)) }
        case "dots":
            for (row, y) in stride(from: oy + 3, to: bounds.maxY, by: 8).enumerated() {
                for x in stride(from: ox + 2 + Double(row % 2) * 6, to: bounds.maxX, by: 12) { p.rect(x, y, 2, 2, b) }
            }
        case "floral":
            for (row, y) in stride(from: oy + 5, to: bounds.maxY, by: 13).enumerated() {
                for x in stride(from: ox + 4 + Double(row % 2) * 9, to: bounds.maxX, by: 18) {
                    p.rect(x, y + 1, 3, 1, b); p.rect(x + 1, y, 1, 3, b); p.rect(x + 1, y + 1, 1, 1, "E7C46A")
                    p.rect(x + 3, y + 3, 2, 1, c); p.rect(x - 1, y + 4, 2, 1, c); p.rect(x + 1, y + 3, 1, 3, c)
                }
            }
        case "gingham":
            let mid = p.mix(a, b, 0.5)
            for (row, y) in stride(from: oy, to: bounds.maxY, by: 5).enumerated() {
                for (col, x) in stride(from: ox, to: bounds.maxX, by: 5).enumerated() where row % 2 == 1 || col % 2 == 1 {
                    p.rect(x, y, 5, 5, row % 2 == 1 && col % 2 == 1 ? b : mid)
                }
            }
        case "harlequin":
            for (row, cy) in stride(from: oy, to: bounds.maxY + 12, by: 24).enumerated() {
                for cx in stride(from: ox + Double(row % 2) * 10, to: bounds.maxX + 10, by: 20) {
                    for k in 0..<12 {
                        let half = (10 * (1 - abs(Double(k) - 5.5) / 6)).rounded()
                        // Rows overlap slightly so no hairline seams show at fractional zoom.
                        p.rect(cx - half, cy - 12 + Double(k * 2), half * 2, k == 11 ? 2 : 2.6, b)
                    }
                }
            }
        case "panelling":
            for (i, x) in stride(from: ox, to: bounds.maxX, by: 9).enumerated() {
                p.rect(x, oy, 9, h, p.tone(a, Double(scatter(i, 1) % 5 - 2) * 0.02))
                p.rect(x, oy, 1, h, p.tone(a, -0.26)); p.rect(x + 1, oy, 1, h, p.tone(a, 0.14))
                if i % 3 == 0 { p.rect(x + 4, oy + 8 + Double(i % 4) * 9, 1, 6, p.tone(a, -0.1)) }
            }
            p.rect(ox, oy, w, 3, p.tone(a, -0.12)); p.rect(ox, oy + 3, w, 1, p.tone(a, 0.2))
        case "wainscot":
            let rail = oy + (h * 0.52).rounded()
            p.rect(ox, rail, w, bounds.maxY - rail, b)
            for x in stride(from: ox + 4, to: bounds.maxX, by: 36) {
                p.rect(x, rail + 6, 30, bounds.maxY - rail - 10, p.tone(b, -0.06))
                p.rect(x, rail + 6, 30, 1, p.tone(b, -0.22)); p.rect(x, rail + 6, 1, bounds.maxY - rail - 10, p.tone(b, -0.22))
                p.rect(x, bounds.maxY - 5, 30, 1, p.tone(b, 0.18)); p.rect(x + 29, rail + 7, 1, bounds.maxY - rail - 11, p.tone(b, 0.18))
            }
            p.rect(ox, rail - 1, w, 3, p.tone(b, 0.12)); p.rect(ox, rail + 2, w, 1, p.tone(b, -0.25))
        case "brick":
            p.rect(ox, oy, w, h, b)
            for (row, y) in stride(from: oy, to: bounds.maxY, by: 6).enumerated() {
                for (col, x) in stride(from: ox - Double(row % 2) * 6, to: bounds.maxX, by: 12).enumerated() {
                    let brick = p.tone(a, Double(scatter(row, col) % 7 - 3) * 0.025)
                    p.rect(x, y, 11, 5, brick); p.rect(x, y, 11, 1, p.tone(brick, 0.1))
                }
            }
        case "subway":
            let grout = p.mix(a, "8F8A82", 0.28)
            p.rect(ox, oy, w, h, grout)
            for (row, y) in stride(from: oy, to: bounds.maxY, by: 6).enumerated() {
                for x in stride(from: ox - Double(row % 2) * 6, to: bounds.maxX, by: 12) {
                    p.rect(x, y, 11, 5, a); p.rect(x + 1, y, 9, 1, p.tone(a, 0.2)); p.rect(x, y + 4, 11, 1, p.tone(a, -0.06))
                }
            }
        default:
            // Paint: fine roller marks keep a flat colour from reading as a block.
            let marks = Int(w * h / 300)
            for i in 0..<marks {
                p.rect(ox + 2 + Double((i * 37) % max(1, Int(w) - 4)), oy + 2 + Double((i * 13) % max(1, Int(h) - 10)), 1, 2, p.tone(a, i % 2 == 0 ? -0.04 : 0.06))
            }
        }
    }
}

/// A small live sample of a floor or wall finish, painted with the same code as the room.
struct SurfaceSwatch: View {
    enum Kind { case floor, wall }
    var kind: Kind
    var finish: SurfaceFinish
    var body: some View {
        Canvas { context, size in
            var ctx = context
            let w: CGFloat = kind == .floor ? 88 : 66, h: CGFloat = kind == .floor ? 62 : 54
            let scale = max(size.width / w, size.height / h)
            ctx.scaleBy(x: scale, y: scale)
            let painter = PixelPainter(context: ctx)
            let bounds = CGRect(x: 0, y: 0, width: w, height: h)
            if kind == .floor { painter.floorSurface(finish, in: bounds) } else { painter.wallSurface(finish, in: bounds) }
        }
        .clipped()
        .accessibilityHidden(true)
    }
}
