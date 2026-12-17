import SwiftUI

// Every catalogue piece is authored here on the same pixel grid, once per style, and coloured
// from its chosen colourway. Catalogue portraits and the room both draw through this function.
extension PixelPainter {
    func furniture(_ item: Furniture, look: FurnitureLook, _ x: Double, _ y: Double) {
        let style = item.style(look.style).id
        let palette = item.palette(look.palette)
        switch item.id {
        case "bookshelf": bookshelf(style, palette.main, x, y)
        case "cubby": cubby(style, palette.main, x, y)
        case "wood-table": woodTable(style, palette, x, y)
        case "stone-table": stoneTable(style, palette, x, y)
        case "cloth-table": clothTable(style, palette, x, y)
        case "wood-chair": woodChair(style, palette.main, x, y)
        case "stool": stool(style, palette.main, x, y)
        case "armchair": armchair(style, palette.main, x, y)
        case "wicker-chair": wickerChair(style, palette, x, y)
        case "mushroom-chair": mushroomChair(style, palette, x, y)
        case "floor-lamp": floorLamp(style, palette.main, x, y)
        case "table-lamp": tableLamp(style, palette.main, x, y)
        case "plant-small": plant(style, palette, x, y, large: false)
        case "plant-large": plant(style, palette, x, y, large: true)
        case "framed-print": framedPrint(style, palette.main, x, y)
        case "gallery-trio": galleryTrio(style, palette.main, x, y)
        case "bunting": bunting(style, palette, x, y)
        case "wall-clock": wallClock(style, palette.main, x, y)
        case "counter": counter(style, palette, x, y)
        case "pastry-case": pastryCase(style, palette, x, y)
        case "rug": rug(style, palette, x, y)
        case "round-rug": roundRug(style, palette, x, y)
        case "menu-board": menuBoard(style, palette.main, x, y)
        case "noticeboard": noticeboard(style, palette.main, x, y)
        default: activityPiece(item.id, style: style, color: palette.main, x: x, y: y)
        }
    }
    /// Blends two colours; used for woven checks and soft gradients.
    func mix(_ a: String, _ b: String, _ amount: Double) -> String {
        let first = Int(a, radix: 16) ?? 0, second = Int(b, radix: 16) ?? 0
        let channels = [16, 8, 0].map { shift -> Int in
            let from = Double((first >> shift) & 255), to = Double((second >> shift) & 255)
            return Int(from + (to - from) * amount)
        }
        return String(format: "%02X%02X%02X", channels[0], channels[1], channels[2])
    }
    /// A filled ellipse built from one-pixel rows, so curves stay on the pixel grid.
    func ellipse(_ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double, _ color: String) {
        let rows = Int(ry * 2)
        for row in 0..<rows {
            let t = (Double(row) + 0.5 - ry) / ry
            let half = (rx * (1 - t * t).squareRoot()).rounded()
            if half > 0 { rect(cx - half, cy - ry + Double(row), half * 2, 1, color) }
        }
    }
    private func isWood(_ color: String) -> Bool { DecorPalettes.woods.contains { $0.main == color } }

    // MARK: Shelves

    private func shelfFrame(_ wood: String, _ x: Double, _ y: Double) {
        rect(x-18, y-36, 36, 53, tone(wood, -0.35)); rect(x-15, y-33, 30, 46, wood)
        rect(x-15, y-33, 30, 1, tone(wood, 0.24))
    }
    private func shelfLip(_ wood: String, _ x: Double, _ base: Double) {
        rect(x-16, base, 32, 3, wood); rect(x-15, base, 30, 1, tone(wood, 0.24))
        if isWood(wood) { grain(x-14, base+1, width: 27, height: 2, color: wood) } else { rect(x-15, base+2, 30, 1, tone(wood, -0.12)) }
    }
    private func book(_ x: Double, _ base: Double, _ w: Double, _ h: Double, _ c: String, band: String? = nil) {
        rect(x, base-h, w, h, c)
        if w > 2 { rect(x, base-h, 1, h, tone(c, 0.16)) }
        if let band { rect(x, base-h+2, w, 1, band); rect(x, base-3, w, 1, band) }
    }
    /// A book resting at an angle, leaning right against its neighbour.
    private func leaningBook(_ x: Double, _ base: Double, _ h: Int, _ c: String) {
        for i in 0..<h { rect(x + Double(i / 3), base - 1 - Double(i), 3, 1, i % 4 == 0 ? tone(c, 0.15) : c) }
    }
    private func flatBook(_ x: Double, _ base: Double, _ w: Double, _ c: String) {
        rect(x, base-2, w, 2, c); rect(x, base-2, w, 1, tone(c, 0.18)); rect(x+w-1, base-2, 1, 2, "E4CFAC")
    }
    private func bookshelf(_ style: String, _ wood: String, _ x: Double, _ y: Double) {
        shelfFrame(wood, x, y)
        let spines = ["A8B38B", "C58E78", "D9BE82", "8CA8AC", "B19BAE", "E7D2A0"]
        for row in 0..<3 {
            let top = y-29+Double(row*14), base = top+11, left = x-14
            rect(left, top, 28, 11, "5D5043")
            switch style {
            case "very-neat":
                let hues = ["8C4F45", "4F6E68", "6B5A86"]
                for i in 0..<7 { book(left+Double(i*4), base, 3, 10, tone(hues[row], i % 2 == 0 ? 0 : 0.1), band: "D9BE82") }
            case "messy":
                let layouts: [[(Double, Double)]] = [[(3, 9), (2, 7), (4, 10), (3, 8)], [(3, 10), (3, 8), (2, 9)], [(4, 8), (2, 10), (3, 7), (3, 9), (2, 8)]]
                var cursor = left + 1
                for (i, b) in layouts[row].enumerated() { book(cursor, base, b.0, b.1, spines[(i + row * 2) % 6]); cursor += b.0 + (i == 1 ? 2 : 0) }
                if row == 1 { flatBook(cursor+1, base, 9, "B19BAE"); flatBook(cursor+2, base-2, 7, "8CA8AC"); leaningBook(cursor+11, base, 9, "C58E78") }
                else { leaningBook(cursor+1, base, 10, spines[(row+3) % 6]) }
                if row == 2 { rect(left+22, base-2, 4, 2, "E7D2A0"); rect(left+23, base-3, 2, 1, "E7D2A0") }
            case "stacked":
                let flats = row == 1 ? 2 : 4
                for i in 0..<flats { flatBook(left+1+Double(i % 2), base-Double(i*2), Double(11 - i), spines[(i + row) % 6]) }
                for i in 0..<3 { book(left+14+Double(i*3), base, 3, Double(8 + (i + row) % 3), spines[(i + row + 2) % 6]) }
                leaningBook(left+23, base, 9, spines[(row + 4) % 6])
                if row == 1 { flatBook(left+2, base-4, 8, "D9BE82"); rect(left+4, base-8, 4, 4, "8FA382"); rect(left+3, base-9, 6, 2, "A6BC93") }
            case "rainbow":
                let bands = [["C2493F", "D0603F", "D9823F", "E0A13F", "E2B84A", "E7C46A", "D9C76F"],
                             ["A9B85A", "8FAE5F", "6E9F6A", "5E9483", "5A8A9A", "5B7EA9", "6574AE"],
                             ["6C68A9", "7E62A2", "925E9B", "A75C8F", "B95E80", "C96D7A", "C98B78"]]
                for i in 0..<7 { book(left+Double(i*4), base, 3, Double(9 + (i + row) % 2), bands[row][i]) }
            case "trinkets":
                if row == 0 {
                    for i in 0..<3 { book(left+1+Double(i*4), base, 3, Double(9 + i % 2), spines[i]) }
                    rect(left+17, base-4, 6, 4, "BB825B"); rect(left+16, base-5, 8, 1, "D59D70")
                    rect(left+18, base-9, 2, 4, "6E8C5E"); rect(left+20, base-10, 3, 3, "89A675"); rect(left+16, base-8, 3, 2, "89A675")
                } else if row == 1 {
                    rect(left+2, base-9, 8, 9, "C9A04E"); rect(left+3, base-8, 6, 7, "EFE3C8"); rect(left+4, base-5, 4, 3, "8CA8AC"); rect(left+5, base-7, 2, 2, "E7C46A")
                    for i in 0..<2 { book(left+13+Double(i*4), base, 3, 10, spines[i+3]) }
                    rect(left+22, base-6, 5, 6, "CFE0DE"); rect(left+22, base-7, 5, 1, "B08A55"); rect(left+23, base-4, 3, 3, "D98E8E")
                } else {
                    flatBook(left+1, base, 10, "8CA8AC"); flatBook(left+2, base-2, 8, "C58E78")
                    rect(left+4, base-8, 5, 4, "EFE3C8"); rect(left+3, base-9, 2, 2, "EFE3C8"); rect(left+8, base-9, 2, 2, "EFE3C8"); rect(left+5, base-7, 1, 1, "514538"); rect(left+7, base-7, 1, 1, "514538")
                    for i in 0..<3 { book(left+15+Double(i*4), base, 3, Double(8 + i), spines[(i+4) % 6]) }
                }
            case "antique":
                let leather = ["5E2F2A", "3F4F3A", "6B4A2E", "2F3A4F", "7A3B2E", "4D3A2C"]
                var cursor = left
                for i in 0..<6 {
                    let w: Double = (i + row) % 3 == 0 ? 5 : 4
                    book(cursor, base, w, Double(10 + (i + row) % 2), leather[(i + row) % 6], band: "C9A04E")
                    cursor += w + 0
                    if cursor > left + 24 { break }
                }
            default:
                // Neat: the original shelf, tall spines with page edges and worn feet.
                for col in 0..<6 {
                    rect(x-12+Double(col*4), top+Double(col % 2), 3, 10-Double(col % 2), spines[(col+row) % 6])
                }
                for col in 0..<6 {
                    rect(x-11+Double(col*4), top+3, 1, 5, "E4CFAC")
                    rect(x-12+Double(col*4), top+8, 2, 1, "796851")
                }
            }
            shelfLip(wood, x, base)
        }
    }
    private func cubby(_ style: String, _ wood: String, _ x: Double, _ y: Double) {
        shelfFrame(wood, x, y)
        let accents = ["D98E8E", "8CA8AC", "E7C46A", "A8B38B", "B19BAE", "C58E78"]
        for row in 0..<3 {
            let top = y-29+Double(row*14), base = top+11
            for side in 0..<2 {
                let left = side == 0 ? x-14 : x+1
                let n = row * 2 + side
                rect(left, top, 13, 11, "5D5043")
                switch style {
                case "plants":
                    rect(left+3, base-4, 7, 4, "BB825B"); rect(left+2, base-5, 9, 1, "D59D70")
                    if n % 2 == 0 { rect(left+5, base-10, 3, 5, "7E9A63"); rect(left+3, base-8, 3, 2, "93AE76"); rect(left+8, base-9, 3, 2, "93AE76") }
                    else { rect(left+4, base-8, 5, 3, "6F8A55"); rect(left+2, base-6, 2, 4, "6F8A55"); rect(left+10, base-5, 2, 4, "6F8A55"); rect(left+5, base-9, 3, 1, "93AE76") }
                case "records":
                    for i in 0..<5 { rect(left+1+Double(i*2), base-10, 2, 10, i % 2 == 0 ? accents[(n+i) % 6] : "2F2B2A") }
                    rect(left+11, base-9, 1, 9, "E4CFAC")
                case "teacups":
                    for i in 0..<2 {
                        let cx = left+1+Double(i*6), cup = accents[(n+i) % 6]
                        rect(cx-1, base-1, 7, 1, "F3EAD8"); rect(cx, base-4, 5, 3, cup); rect(cx, base-4, 5, 1, tone(cup, 0.25)); rect(cx+5, base-3, 1, 2, cup)
                        if (n + i) % 3 == 0 { rect(cx, base-8, 5, 3, "F3EAD8"); rect(cx-1, base-5, 7, 1, "E0D4BD") }
                    }
                case "yarn":
                    for i in 0..<2 {
                        let bx = left+1+Double(i*6), ball = accents[(n+i*3) % 6], h = Double(5 + (n+i) % 2)
                        rect(bx+1, base-h, 4, h, ball); rect(bx, base-h+1, 6, h-2, ball)
                        rect(bx+1, base-h+1, 3, 1, tone(ball, 0.25)); rect(bx+2, base-h+3, 3, 1, tone(ball, -0.2))
                    }
                default:
                    for i in 0..<2 {
                        let jx = left+1+Double(i*6)
                        if (n + i) % 2 == 0 {
                            rect(jx, base-8, 5, 8, "D9E4DF"); rect(jx+1, base-5, 3, 5, accents[(n+i) % 6]); rect(jx, base-9, 5, 1, "B08A55"); rect(jx, base-8, 1, 7, "F4F8F4")
                        } else {
                            rect(jx, base-6, 5, 6, accents[(n+i+2) % 6]); rect(jx, base-4, 5, 2, "F1E6CC"); rect(jx, base-7, 5, 1, tone(accents[(n+i+2) % 6], -0.25))
                        }
                    }
                }
            }
            rect(x-1, top, 2, 11, tone(wood, -0.2))
            shelfLip(wood, x, base)
        }
    }

    // MARK: Tables

    private func tableSeats(_ seat: String, _ x: Double, _ y: Double) {
        let dark = tone(seat, -0.35)
        rect(x-24, y-3, 6, 13, dark); rect(x-25, y-4, 6, 7, seat)
        rect(x+21, y-3, 6, 13, dark); rect(x+21, y-4, 6, 7, seat)
    }
    private func tableDressing(_ x: Double, _ y: Double) {
        rect(x-7, y-4, 7, 5, "FFF0D3"); rect(x-5, y-3, 3, 2, "9B7452")
        rect(x+6, y-5, 4, 6, "F1DDAD"); rect(x+7, y-10, 2, 5, "6E8C5E"); rect(x+5, y-11, 6, 3, "89A675")
    }
    private func woodTable(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let c = palette.main, dark = tone(c, -0.35), light = tone(c, 0.24), shade = tone(c, -0.17)
        let grained = isWood(c)
        switch style {
        case "farmhouse":
            rect(x-21, y+7, 44, 7, "AE906E")
            rect(x-21, y-10, 44, 20, dark); rect(x-20, y-12, 42, 21, c)
            for i in 0..<4 { rect(x-20, y-8+Double(i*5), 42, 1, shade) }
            if grained { grain(x-18, y-11, width: 38, height: 18, color: c) }
            rect(x-19, y-12, 40, 1, light)
            rect(x-18, y+8, 5, 10, dark); rect(x+15, y+8, 5, 10, dark); rect(x-17, y+9, 1, 8, light); rect(x+16, y+9, 1, 8, light)
            rect(x-27, y-2, 5, 12, dark); rect(x-28, y-3, 5, 6, c); rect(x+24, y-2, 5, 12, dark); rect(x+24, y-3, 5, 6, c)
        case "picnic":
            rect(x-20, y+7, 42, 8, "AE906E")
            rect(x-18, y-10, 38, 18, dark); rect(x-16, y-12, 34, 18, c)
            for i in 1..<4 { rect(x-16+Double(i*9), y-12, 1, 18, shade) }
            if grained { grain(x-14, y-10, width: 27, height: 14, color: c) }
            rect(x-14, y-12, 30, 1, light)
            for i in 0..<5 { rect(x-13+Double(i), y+6+Double(i*2), 2, 2, dark); rect(x+13-Double(i), y+6+Double(i*2), 2, 2, dark) }
            rect(x-21, y+10, 44, 3, c); rect(x-21, y+10, 44, 1, light); rect(x-21, y+13, 44, 1, dark)
        default:
            rect(x-18, y+7, 38, 7, "AE906E")
            rect(x-18, y-10, 38, 20, dark); rect(x-16, y-12, 34, 21, c)
            if grained { grain(x-14, y-8, width: 27, height: 15, color: c) } else { rect(x-13, y-9, 26, 1, light); rect(x-14, y+6, 29, 1, shade) }
            rect(x-14, y-10, 30, 2, light); rect(x-15, y+8, 3, 10, dark); rect(x+13, y+8, 3, 10, dark)
            tableSeats(c, x, y)
        }
        tableDressing(x, y)
    }
    private func stoneTable(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let c = palette.main, chip = palette.color(1), fleck = palette.color(2)
        rect(x-18, y+7, 38, 7, "AE906E")
        rect(x-2, y+8, 4, 9, "5C534D"); rect(x-8, y+16, 16, 2, "4A433E"); rect(x-1, y+9, 1, 7, "8A7F74")
        rect(x-18, y-10, 38, 20, tone(c, -0.3)); rect(x-16, y-12, 34, 21, c)
        switch style {
        case "marble":
            for vein in 0..<3 {
                for k in 0..<7 { rect(x-14+Double(vein*10+k), y-10+Double(k*2+vein % 2), 2, 1, fleck) }
            }
            rect(x-12, y-6, 5, 1, chip); rect(x+4, y+2, 6, 1, chip)
        case "mosaic":
            let tiles = [c, chip, fleck, tone(c, 0.15)]
            for row in 0..<6 { for col in 0..<11 {
                rect(x-16+Double(col*3), y-11+Double(row*3), 2, 2, tiles[(row * 3 + col * 2 + row * col) % 4])
            } }
        default:
            for i in 0..<16 { rect(x-13+Double(i*11 % 27), y-9+Double(i*7 % 15), 2, 1, i % 2 == 0 ? chip : fleck) }
        }
        rect(x-14, y-10, 30, 2, tone(c, 0.2))
        tableSeats("A27D5E", x, y)
        tableDressing(x, y)
    }
    private func clothTable(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let cloth = palette.main, accent = palette.color(1)
        rect(x-20, y+9, 42, 6, "AE906E")
        rect(x-15, y+12, 3, 6, "6E5040"); rect(x+13, y+12, 3, 6, "6E5040")
        tableSeats("B97A42", x, y)
        let left = x-19, top = y-12
        switch style {
        case "gingham":
            let mid = mix(accent, cloth, 0.5)
            rect(left, top, 40, 24, accent)
            for row in 0..<8 { for col in 0..<10 {
                let a = row % 2 == 1, b = col % 2 == 1
                if a || b { rect(left+Double(col*4), top+Double(row*3), 4, 3, a && b ? cloth : mid) }
            } }
        case "floral":
            rect(left, top, 40, 24, cloth)
            for row in 0..<4 { for col in 0..<5 {
                let fx = left+3+Double(col*8+(row % 2)*4), fy = top+3+Double(row*6)
                rect(fx, fy, 3, 1, accent); rect(fx+1, fy-1, 1, 3, accent); rect(fx+1, fy, 1, 1, "E7C46A")
                rect(fx+3, fy+1, 1, 1, "8FA382")
            } }
        case "stripe":
            rect(left, top, 40, 24, accent)
            for col in 0..<10 { rect(left+1+Double(col*4), top, 2, 24, cloth); rect(left+3+Double(col*4), top, 1, 24, tone(cloth, 0.3)) }
        default:
            rect(left, top, 40, 24, cloth)
            for i in 0..<20 { rect(left+2+Double((i*17) % 36), top+2+Double((i*5) % 18), 1, 1, tone(cloth, i % 2 == 0 ? -0.06 : 0.08)) }
        }
        // The cloth drapes over the edge in soft folds.
        rect(left, top, 40, 1, tone(cloth, 0.25)); rect(left, y+3, 40, 1, tone(style == "gingham" || style == "stripe" ? accent : cloth, -0.15))
        for fold in [-12.0, -2, 8, 16] { rect(x+fold, y+4, 1, 8, tone(style == "stripe" ? accent : cloth, -0.18)) }
        if style == "lace" {
            for i in 0..<10 { rect(left+Double(i*4), y+11, 3, 2, "F8F1E4"); rect(left+1+Double(i*4), y+13, 1, 1, "F8F1E4") }
            rect(left, y+10, 40, 1, "F8F1E4")
        }
        tableDressing(x, y)
    }

    // MARK: Chairs

    private func woodChair(_ style: String, _ c: String, _ x: Double, _ y: Double) {
        let dark = tone(c, -0.35), light = tone(c, 0.24), shade = tone(c, -0.17)
        rect(x-8, y-9, 16, 16, dark); rect(x-6, y-10, 12, 11, c)
        switch style {
        case "ladder":
            rect(x-6, y-7, 12, 9, dark)
            for i in 0..<3 { rect(x-6, y-7+Double(i*3), 12, 2, c); rect(x-6, y-7+Double(i*3), 12, 1, light) }
            rect(x-7, y-11, 2, 13, c); rect(x+5, y-11, 2, 13, c)
        case "cushioned":
            for xx in [-4.0, 4] { rect(x+xx, y-7, 1, 9, light) }
            rect(x-5, y-8, 10, 7, "EFE3C8"); rect(x-5, y-8, 10, 1, "FFF4DE")
            for i in 0..<3 { rect(x-4+Double(i*3), y-7, 1, 6, "9CAF88") }
        default:
            for xx in [-4.0, 0, 4] { rect(x+xx, y-7, 1, 9, light) }
            rect(x-5, y-8, 10, 1, shade)
        }
        rect(x-8, y+3, 16, 6, c); rect(x-7, y+3, 14, 1, light); rect(x-7, y+7, 14, 1, shade)
        if style == "cushioned" { rect(x-7, y+1, 14, 3, "EFE3C8"); rect(x-6, y+1, 12, 1, "FFF4DE"); for i in 0..<4 { rect(x-6+Double(i*4), y+2, 1, 2, "9CAF88") } }
        rect(x-7, y+9, 3, 8, dark); rect(x+4, y+9, 3, 8, dark)
        rect(x-7, y+10, 1, 6, light); rect(x+4, y+10, 1, 6, light)
    }
    private func stool(_ style: String, _ c: String, _ x: Double, _ y: Double) {
        let dark = tone(c, -0.35), light = tone(c, 0.24), shade = tone(c, -0.17)
        switch style {
        case "bar":
            rect(x-6, y-4, 2, 20, dark); rect(x+4, y-4, 2, 20, dark); rect(x-1, y-4, 2, 19, shade)
            rect(x-6, y+7, 12, 1, dark); rect(x-6, y+7, 12, 1, light)
            rect(x-8, y-9, 16, 5, dark); rect(x-7, y-10, 14, 4, c); rect(x-6, y-10, 12, 1, light)
        case "saddle":
            rect(x-6, y+3, 2, 13, dark); rect(x+4, y+3, 2, 13, dark); rect(x-1, y+3, 2, 12, shade); rect(x-5, y+10, 10, 1, dark)
            rect(x-9, y-2, 18, 5, dark); rect(x-8, y-3, 16, 5, c); rect(x-4, y-2, 8, 1, shade); rect(x-8, y-3, 3, 1, light); rect(x+5, y-3, 3, 1, light)
        default:
            rect(x-6, y+3, 2, 13, dark); rect(x+4, y+3, 2, 13, dark); rect(x-1, y+3, 2, 12, shade); rect(x-5, y+10, 10, 1, dark)
            rect(x-8, y-2, 16, 5, dark); rect(x-7, y-3, 14, 5, c); rect(x-6, y-3, 12, 1, light); rect(x-7, y+1, 14, 1, shade)
        }
    }
    private func armchair(_ style: String, _ f: String, _ x: Double, _ y: Double) {
        let dark = tone(f, -0.3), light = tone(f, 0.22), shade = tone(f, -0.14)
        if style == "wingback" {
            rect(x-10, y-17, 20, 6, dark); rect(x-8, y-18, 16, 6, f); rect(x-6, y-19, 12, 1, f)
            rect(x-13, y-14, 5, 11, dark); rect(x-12, y-15, 4, 10, f); rect(x+8, y-14, 5, 11, dark); rect(x+8, y-15, 4, 10, f)
        }
        rect(x-10, y-12, 20, 14, dark); rect(x-9, y-13, 18, 14, f); rect(x-8, y-13, 16, 1, light)
        switch style {
        case "velvet":
            for row in 0..<2 { for col in 0..<3 { rect(x-5+Double(col*4), y-10+Double(row*4), 1, 1, dark) } }
            rect(x-7, y-12, 5, 1, tone(f, 0.35))
        case "plaid":
            for i in 0..<5 { rect(x-9+Double(i*4), y-13, 1, 22, shade) }
            for i in 0..<5 { rect(x-9, y-12+Double(i*4), 18, 1, shade) }
            rect(x-9, y-6, 18, 1, "EFE3C8"); rect(x-1, y-13, 1, 22, "EFE3C8")
        case "floral":
            for i in 0..<7 {
                let fx = x-7+Double((i*5) % 14), fy = y-11+Double((i*4) % 18)
                rect(fx, fy, 2, 2, "F3E6CC"); rect(fx+2, fy+1, 1, 1, "8FA382")
            }
        default: break
        }
        rect(x-13, y-4, 5, 13, dark); rect(x-12, y-5, 4, 12, f); rect(x-12, y-5, 4, 1, light)
        rect(x+8, y-4, 5, 13, dark); rect(x+8, y-5, 4, 12, f); rect(x+8, y-5, 4, 1, light)
        rect(x-8, y+1, 16, 7, f); rect(x-8, y+1, 16, 1, light); rect(x-8, y+7, 16, 1, shade)
        if style == "plaid" { rect(x-8, y+4, 16, 1, "EFE3C8"); rect(x-4, y+1, 1, 7, shade); rect(x+3, y+1, 1, 7, shade) }
        if style == "floral" { rect(x-5, y+3, 2, 2, "F3E6CC"); rect(x+3, y+4, 2, 2, "F3E6CC") }
        rect(x-12, y+9, 24, 2, dark)
        rect(x-11, y+11, 3, 5, "5E4535"); rect(x+8, y+11, 3, 5, "5E4535")
    }
    private func weave(_ x: Double, _ y: Double, _ w: Int, _ h: Int, _ cane: String) {
        let light = tone(cane, 0.22), shade = tone(cane, -0.16)
        for row in 0..<h { for col in 0..<w {
            rect(x+Double(col*2), y+Double(row*2), 1, 1, (row+col) % 2 == 0 ? light : shade)
        } }
    }
    private func wickerChair(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let cane = palette.main, cushion = palette.color(1), dark = tone(cane, -0.35)
        switch style {
        case "peacock":
            // A tall fan back with radiating cane spokes around a cushioned seat.
            ellipse(x, y-9, 15, 19, dark); ellipse(x, y-9, 14, 18, cane)
            weave(x-12, y-25, 13, 9, cane)
            for ray in 0..<9 {
                let angle = Double.pi * (1.05 + Double(ray) * 0.1125)
                for step in 5..<17 { rect(x + (cos(angle) * Double(step) * 0.85).rounded(), y - 6 + (sin(angle) * Double(step)).rounded(), 1, 1, tone(cane, -0.28)) }
            }
            ellipse(x, y-7, 8, 9, tone(cane, -0.3)); ellipse(x, y-7, 6, 8, cushion); rect(x-4, y-13, 3, 2, tone(cushion, 0.22))
            rect(x-10, y-1, 20, 5, dark); rect(x-9, y-2, 18, 5, cushion); rect(x-8, y-2, 16, 1, tone(cushion, 0.22))
            rect(x-6, y+3, 12, 3, dark); rect(x-4, y+6, 8, 4, cane); rect(x-7, y+10, 14, 6, cane)
            weave(x-6, y+11, 7, 2, cane); rect(x-7, y+15, 14, 1, dark)
        case "egg":
            rect(x+12, y-30, 2, 46, "4A433E"); rect(x+1, y-31, 13, 2, "4A433E"); rect(x+8, y+15, 10, 2, "4A433E")
            rect(x+2, y-29, 1, 6, "6E6157")
            let widths: [Double] = [8, 14, 18, 20, 22, 22, 22, 22, 20, 18, 14, 8]
            for (i, w) in widths.enumerated() { rect(x+1-w/2-1, y-23+Double(i*3), w+2, 3, dark); rect(x+1-w/2, y-23+Double(i*3), w, 3, cane) }
            weave(x-8, y-18, 9, 12, cane)
            rect(x-6, y-14, 14, 14, tone(cane, -0.28)); rect(x-6, y-4, 14, 5, cushion); rect(x-5, y-4, 12, 1, tone(cushion, 0.2))
            rect(x-3, y-12, 8, 6, cushion)
        default:
            rect(x-10, y-11, 20, 19, dark); rect(x-9, y-12, 18, 18, cane)
            weave(x-8, y-11, 9, 8, cane)
            rect(x-11, y-3, 4, 11, dark); rect(x+7, y-3, 4, 11, dark); rect(x-10, y-4, 3, 10, cane); rect(x+7, y-4, 3, 10, cane)
            rect(x-7, y+1, 14, 5, cushion); rect(x-6, y+1, 12, 1, tone(cushion, 0.22)); rect(x-7, y+5, 14, 1, tone(cushion, -0.18))
            rect(x-8, y+7, 16, 3, cane); rect(x-8, y+9, 16, 1, dark)
            rect(x-7, y+10, 3, 7, dark); rect(x+4, y+10, 3, 7, dark)
        }
    }
    private func mushroomChair(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let cap = palette.main, spot = palette.color(1), dark = tone(cap, -0.3), light = tone(cap, 0.22)
        // A tall cap makes the backrest; the stem is a soft stool beneath.
        rect(x-12, y-14, 24, 9, dark); rect(x-11, y-15, 22, 9, cap); rect(x-9, y-18, 18, 3, cap); rect(x-6, y-20, 12, 2, cap)
        rect(x-6, y-20, 6, 1, light); rect(x-9, y-17, 3, 2, light)
        switch style {
        case "spotted":
            for (dx, dy, w) in [(-8.0, -12.0, 3.0), (-2, -17, 2), (4, -13, 3), (7, -9, 2), (-4, -9, 2)] { rect(x+dx, y+dy, w, w, spot) }
        case "frilled":
            for i in 0..<11 { rect(x-11+Double(i*2), y-6, 1, 3, i % 2 == 0 ? spot : tone(spot, -0.15)) }
        default:
            rect(x-10, y-12, 20, 1, light); rect(x-8, y-14, 4, 1, tone(cap, 0.35))
        }
        rect(x-11, y-6, 22, 2, style == "frilled" ? tone(spot, -0.25) : tone(spot, -0.2))
        rect(x-7, y-4, 14, 20, "D8C7A8"); rect(x-6, y-4, 12, 20, "EFE3C8"); rect(x-6, y-4, 2, 19, "FBF3E3")
        rect(x-8, y+1, 16, 4, "F6EBD6"); rect(x-8, y+4, 16, 1, "D8C7A8")
        rect(x-8, y+15, 16, 2, "C9B796")
    }

    // MARK: Lamps

    private func floorLamp(_ style: String, _ c: String, _ x: Double, _ y: Double) {
        let dark = tone(c, -0.35), shade = tone(c, -0.17), light = tone(c, 0.24)
        rect(x-10, y+12, 22, 4, shade); rect(x-7, y+9, 15, 4, dark)
        rect(x-6, y+9, 13, 1, light); rect(x-1, y-18, 3, 28, dark); rect(x, y-16, 1, 25, "C7AD7E")
        switch style {
        case "lantern":
            rect(x-10, y-29, 21, 17, c); rect(x-7, y-32, 15, 23, c)
            for yy in stride(from: -29, to: -11, by: 3) { rect(x-9, y+Double(yy), 19, 1, shade) }
            rect(x-5, y-30, 3, 18, light); rect(x-5, y-33, 11, 2, dark)
        case "globe":
            rect(x-10, y-29, 21, 14, c); rect(x-6, y-33, 13, 22, c)
            rect(x-7, y-29, 3, 10, light); rect(x-4, y-31, 7, 2, "F5D69A")
            rect(x-8, y-16, 17, 2, shade)
        case "tulip":
            rect(x-11, y-30, 6, 11, c); rect(x-4, y-34, 8, 17, c); rect(x+5, y-30, 6, 11, c)
            rect(x-8, y-23, 16, 8, c); rect(x-3, y-31, 2, 12, light)
            rect(x-6, y-16, 12, 2, "F7DEAB")
        case "library":
            rect(x-12, y-30, 25, 12, c); rect(x-9, y-33, 19, 4, c)
            rect(x-10, y-30, 20, 2, light); rect(x-12, y-20, 25, 2, shade)
            rect(x-10, y-17, 21, 2, "F6D699"); rect(x+7, y-15, 1, 11, "B59964")
        case "star":
            rect(x-4, y-35, 8, 25, c); rect(x-12, y-28, 25, 9, c)
            rect(x-8, y-31, 17, 15, c); rect(x-2, y-32, 3, 18, light)
            rect(x-10, y-24, 21, 2, "F5DEA5")
        default:
            rect(x-13, y-25, 26, 10, c); rect(x-10, y-30, 20, 8, c); rect(x-6, y-33, 12, 5, c)
            rect(x-7, y-30, 7, 2, light); rect(x+4, y-27, 5, 2, shade)
            rect(x-9, y-22, 3, 2, "F2D9BA"); rect(x+3, y-29, 3, 2, "F2D9BA")
            rect(x-11, y-17, 22, 3, "F5D78E"); rect(x-7, y-16, 14, 2, "E4C183")
        }
    }
    private func tableLamp(_ style: String, _ c: String, _ x: Double, _ y: Double) {
        let light = tone(c, 0.24), shade = tone(c, -0.17)
        // A little side table carries the lamp.
        rect(x-10, y+1, 20, 3, "9C7859"); rect(x-10, y+1, 20, 1, "B8946F"); rect(x-9, y+4, 18, 1, "6E5040")
        rect(x-8, y+4, 2, 13, "6E5040"); rect(x+6, y+4, 2, 13, "6E5040"); rect(x-7, y+11, 14, 2, "8A6A50")
        switch style {
        case "candle":
            rect(x-3, y-1, 6, 2, "C9A04E"); rect(x-1, y-9, 2, 8, "C9A04E"); rect(x-2, y-10, 4, 1, "E0BE6A")
            rect(x-6, y-17, 12, 7, c); rect(x-5, y-19, 10, 2, c); rect(x-4, y-18, 2, 7, light); rect(x-6, y-11, 12, 1, "F6D699")
        case "dome":
            rect(x-3, y-7, 6, 6, tone(c, -0.25)); rect(x-2, y-7, 1, 6, tone(c, -0.05)); rect(x-4, y-1, 8, 1, tone(c, -0.35))
            rect(x-8, y-12, 16, 4, c); rect(x-6, y-15, 12, 3, c); rect(x-3, y-16, 6, 1, c)
            rect(x-5, y-14, 3, 1, light); rect(x-7, y-8, 14, 1, "F6D699")
        case "mini-mushroom":
            rect(x-2, y-7, 4, 7, "EFE3C8"); rect(x-1, y-7, 1, 7, "FBF3E3")
            rect(x-7, y-11, 14, 4, c); rect(x-5, y-13, 10, 2, c); rect(x-4, y-12, 3, 1, light)
            rect(x-5, y-10, 2, 1, "F2D9BA"); rect(x+2, y-12, 2, 1, "F2D9BA"); rect(x-6, y-7, 12, 1, "F5D78E")
        default:
            rect(x-4, y-1, 8, 2, "C9A04E"); rect(x, y-9, 1, 8, "C9A04E")
            rect(x-8, y-13, 16, 5, c); rect(x-7, y-13, 14, 1, light); rect(x-8, y-9, 16, 1, shade)
            rect(x-7, y-8, 14, 1, "F6D699"); rect(x+4, y-8, 1, 4, "B59964")
        }
    }

    // MARK: Plants

    private func plant(_ style: String, _ pot: DecorPalette, _ x: Double, _ y: Double, large: Bool) {
        let p = pot.main
        let k = large ? 1.0 : 0.58
        let rim = large ? y+2 : y+7
        let body = large ? 13.0 : 9.0, half = large ? 8.0 : 6.0
        // Pot: body, lip, highlight and shade.
        rect(x-half, rim+2, half*2, body, tone(p, -0.2)); rect(x-half+1, rim+2, half*2-3, body-2, p)
        rect(x-half-2, rim, half*2+4, 4, tone(p, 0.17)); rect(x-half, rim, half*2, 1, tone(p, 0.3))
        rect(x-half+2, rim+5, 2, body-7, tone(p, 0.15)); rect(x+half-3, rim+4, 1, body-4, tone(p, -0.17))
        if pot.id == "basket" {
            for row in 0..<Int(body/2) { for col in 0..<Int(half) {
                if (row + col) % 2 == 0 { rect(x-half+1+Double(col*2), rim+3+Double(row*2), 1, 1, tone(p, -0.2)) }
            } }
        }
        if pot.id == "speckled" {
            for row in 0..<Int((body-3)/3) { for col in 0..<Int((half*2-3)/4) {
                rect(x-half+2+Double(col*4+(row % 2)*2), rim+4+Double(row*3), 1, 1, "7A6A5A")
            } }
        }
        rect(x-half+1, rim+2, half*2-2, 1, "6B5D46")
        // Leaves, drawn from the pot lip upward on the same pixel grid at either size.
        func r(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ c: String) {
            rect(x + (a*k).rounded(), rim + (b*k).rounded(), max(1, (w*k).rounded()), max(1, (h*k).rounded()), c)
        }
        switch style {
        case "monstera":
            let c = "718456", dark = tone(c, -0.35), shade = tone(c, -0.17), light = tone(c, 0.24)
            r(-1, -31, 2, 31, dark)
            for i in 0..<3 {
                let yy = -29+Double(i*10)
                r(-12, yy+1, 9, 6, shade); r(-10, yy-1, 7, 8, c); r(-14, yy+2, 3, 2, c); r(-9, yy, 4, 2, light)
                r(-8, yy+3, 8, 1, dark); r(-5, yy+5, 2, 2, dark)
                r(3, yy-5, 9, 6, c); r(2, yy-3, 12, 3, c); r(4, yy-6, 6, 2, light)
                r(1, yy-1, 8, 1, shade); r(5, yy-4, 1, 5, shade); r(9, yy-1, 2, 2, dark)
            }
        case "cactus":
            let c = "89A279", light = tone(c, 0.24), dark = tone(c, -0.35)
            r(-4, -28, 8, 28, c); r(-2, -31, 4, 3, c)
            r(-10, -20, 4, 12, c); r(-7, -12, 6, 4, c)
            r(6, -24, 4, 14, c); r(2, -14, 7, 4, c)
            for yy in stride(from: -26, to: 0, by: 4) { r(-2, Double(yy), 1, 2, light); r(2, Double(yy), 1, 1, dark) }
            r(-2, -33, 4, 3, "DCA4AD")
        case "snake":
            let c = "5F7E4C"
            for (a, h, w) in [(-8.0, 20.0, 3.0), (-4, 30, 4), (1, 26, 4), (6, 17, 3)] {
                r(a, -h, w, h, c); r(a, -h, 1, h, "D8C36A"); r(a+1, -h-2, max(1, w-2), 2, c)
                for band in stride(from: 4.0, to: h, by: 5) { r(a+1, -band, w-1, 1, tone(c, -0.25)) }
            }
        case "palm":
            let c = "6E9A5E", shade = tone(c, -0.2), stem = "7E8C55"
            r(-1, -26, 2, 26, stem)
            // Arching fronds: a rib with leaflets hanging from it, drooping toward the tips.
            for level in 0..<3 {
                let top = -27+Double(level*8)
                for side in [-1.0, 1.0] {
                    for j in 0..<6 {
                        let dx = side < 0 ? -3-Double(j*2) : 1+Double(j*2)
                        let droop = Double(j*j)/5
                        r(dx, top+droop, 2, 1, tone(c, 0.18))
                        r(dx, top+droop+1, 2, Double(4-j/2), j % 2 == 0 ? c : shade)
                    }
                }
            }
        default:
            let c: String = switch style {
            case "fern": "87A66F"
            case "olive": "7A8B64"
            case "ivy": "728C64"
            default: "8BA06A"
            }
            let dark = tone(c, -0.35), shade = tone(c, -0.17), light = tone(c, 0.24)
            r(-1, -31, 2, 31, style == "olive" ? "8A7259" : dark)
            let fern = style == "fern"
            for i in 0..<5 {
                let yy = -29+Double(i*6)
                let width = fern ? Double(9-i) : style == "olive" ? 7 : 11
                r(-width, yy, width, fern ? 2 : 4, shade)
                r(1, yy-3, width, fern ? 2 : 5, c)
                r(-width+2, yy-1, max(2, width-3), 2, c)
                r(2, yy-3, max(2, width-4), 1, light)
                if style == "wildflowers" {
                    let petals = ["C58D9C", "E7C46A", "F3E6CC", "B9A3C9"]
                    for (n, xx) in [-6.0, 7].enumerated() { r(xx, yy-2, 4, 3, petals[(i+n) % 4]); r(xx+1, yy-1, 1, 1, "EFCE87") }
                }
                if style == "olive" { r(-4, yy+2, 1, 1, "4F5A3A"); r(6, yy-1, 1, 1, "4F5A3A") }
            }
            if style == "ivy" {
                for i in 0..<6 { r(9+Double(i % 2 * 2), -10+Double(i*4), 4, 3, i % 2 == 0 ? c : light) }
                for i in 0..<5 { r(-12-Double(i % 2 * 2), -8+Double(i*4), 4, 3, i % 2 == 0 ? light : c) }
            }
        }
    }

    // MARK: Wall art

    private func frame(_ f: String, _ x: Double, _ y: Double, _ w: Double, _ h: Double, mat: Bool = true) {
        rect(x, y, w, h, tone(f, -0.2)); rect(x, y, w-1, h-1, f)
        rect(x+1, y+1, w-3, 1, tone(f, 0.28)); rect(x+w-2, y+2, 1, h-3, tone(f, -0.25))
        if mat { rect(x+3, y+3, w-6, h-6, "EEDBB9") }
    }
    private func framedPrint(_ style: String, _ f: String, _ x: Double, _ y: Double) {
        frame(f, x-15, y-22, 30, 29)
        switch style {
        case "botanical":
            rect(x-9, y-16, 18, 17, "89976A")
            rect(x-1, y-16, 1, 17, "657A54")
            for i in 0..<3 { rect(x-6, y-15+Double(i*5), 5, 2, "B4C39A"); rect(x, y-13+Double(i*5), 6, 2, "A4B788") }
        case "moonrise":
            let c = "B69BAD"
            rect(x-9, y-16, 18, 17, c)
            rect(x-9, y-7, 18, 8, tone(c, -0.17)); rect(x-4, y-12, 8, 7, "EADBB6"); rect(x-1, y-13, 6, 6, c)
            rect(x+6, y-14, 1, 1, "F3E6C7"); rect(x-7, y-12, 1, 1, "F3E6C7")
        case "seaside":
            rect(x-9, y-16, 18, 17, "8AAFB1")
            rect(x-9, y-5, 18, 6, "759CA1"); rect(x-8, y-2, 7, 1, "E0D8BB")
            rect(x+2, y-12, 1, 10, "6D6555"); rect(x-2, y-10, 4, 5, "EFE4C7"); rect(x-3, y-3, 10, 2, "A97D5C")
        case "croissant":
            rect(x-9, y-16, 18, 17, "CFA06B")
            rect(x-6, y-9, 12, 6, "B77F4A"); rect(x-4, y-11, 8, 8, "DEB16E")
            for i in 0..<3 { rect(x-3+Double(i*3), y-9, 1, 4, "A87146") }
        case "mountains":
            rect(x-9, y-16, 18, 17, "B9CFD6")
            for i in 0..<8 { rect(x-8+Double(i), y-8-Double(min(i, 7-i)), 1, 9+Double(min(i, 7-i)), "7E8F9C") }
            for i in 0..<10 { rect(x-1+Double(i), y-6-Double(min(i, 9-i)), 1, 7+Double(min(i, 9-i)), "6A7C69") }
            rect(x-5, y-12, 2, 1, "F4F1EA"); rect(x+3, y-11, 3, 1, "F4F1EA"); rect(x+5, y-14, 2, 2, "F2D58A")
        case "shapes":
            rect(x-9, y-16, 18, 17, "EFE3C8")
            ellipse(x-3, y-9, 4, 4, "C0704F"); rect(x+1, y-14, 6, 7, "D2A54B"); rect(x-7, y-4, 12, 3, "8FA382"); rect(x+4, y-5, 3, 5, "5D6C82")
        default:
            rect(x-9, y-16, 18, 17, "B98461")
            cat(x-8, y-17, color: "E1BB80", accessory: "None", scale: 0.6)
        }
    }
    private func galleryTrio(_ style: String, _ f: String, _ x: Double, _ y: Double) {
        let frames: [(Double, Double, Double, Double)] = [(-8, -25, 16, 20), (-19, -20, 10, 12), (10, -22, 10, 14)]
        for (i, box) in frames.enumerated() {
            frame(f, x+box.0, y+box.1, box.2, box.3)
            let ix = x+box.0+3, iy = y+box.1+3, iw = box.2-6, ih = box.3-6
            let cx = ix+iw/2
            switch style {
            case "botanical":
                rect(cx, iy+1, 1, ih-2, "6E8C5E")
                rect(cx-2, iy+2, 2, 1, "89A675"); rect(cx+1, iy+3, 2, 1, "89A675")
                rect(cx-1, iy+1, 3, 2, ["C58D9C", "E7C46A", "B9A3C9"][i])
            case "cats":
                let coat = ["2F2B2A", "F2EBDD", "D7A77B"][i]
                rect(cx-3, iy+ih/2-1, 6, 4, coat); rect(cx-3, iy+ih/2-3, 2, 2, coat); rect(cx+1, iy+ih/2-3, 2, 2, coat)
                rect(cx-2, iy+ih/2, 1, 1, "6E8C5E"); rect(cx+1, iy+ih/2, 1, 1, "6E8C5E")
            default:
                let ink = "6E5A4A"
                if i == 0 {
                    rect(cx-4, iy+5, 8, 6, ink); rect(cx-3, iy+6, 6, 5, "EEDBB9"); rect(cx-5, iy+4, 10, 1, ink); rect(cx-3, iy+3, 6, 1, ink); rect(cx-1, iy+2, 2, 1, ink)
                    rect(cx-1, iy+8, 2, 3, ink)
                } else if i == 1 {
                    rect(cx-2, iy+2, 2, 1, "C9606A"); rect(cx+1, iy+2, 2, 1, "C9606A"); rect(cx-2, iy+3, 5, 1, "C9606A"); rect(cx-1, iy+4, 3, 1, "C9606A"); rect(cx, iy+5, 1, 1, "C9606A")
                } else {
                    rect(cx-3, iy+3, 6, 4, ink); rect(cx-2, iy+4, 4, 3, "EEDBB9"); rect(cx-3, iy+2, 1, 1, ink); rect(cx+2, iy+2, 1, 1, ink)
                }
            }
        }
    }
    private func bunting(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        func sag(_ i: Int) -> Double { (3 * sin(Double.pi * Double(i) / 44)).rounded() }
        for i in 0..<46 { rect(x-23+Double(i), y-26+sag(i), 1, 1, "7A6650") }
        rect(x-24, y-27, 2, 2, "8A7259"); rect(x+22, y-27, 2, 2, "8A7259")
        for flag in 0..<6 {
            let i = 3 + flag * 7
            let fx = x-23+Double(i), fy = y-25+sag(i)
            let c = palette.colors[flag % palette.colors.count]
            switch style {
            case "scallops":
                for (row, w) in [6.0, 6, 6, 5, 4, 2].enumerated() { rect(fx+(6-w)/2, fy+Double(row), w, 1, c) }
                rect(fx+1, fy+1, 2, 1, tone(c, 0.25))
            case "hearts":
                rect(fx, fy+1, 2, 2, c); rect(fx+3, fy+1, 2, 2, c); rect(fx, fy+2, 5, 2, c); rect(fx+1, fy+4, 3, 1, c); rect(fx+2, fy+5, 1, 1, c)
                rect(fx+1, fy+3, 4, 1, tone(c, -0.15))
            default:
                for row in 0..<7 { rect(fx+Double(row)/2, fy+Double(row), 6-Double(row), 1, row == 0 ? tone(c, 0.2) : c) }
            }
        }
    }
    private func wallClock(_ style: String, _ f: String, _ x: Double, _ y: Double) {
        let cx = x, cy = y-12
        switch style {
        case "sunburst":
            for (dx, dy) in [(0.0, -13.0), (0, 11), (-13, -1), (11, -1), (-10, -10), (8, -10), (-10, 7), (8, 7)] { rect(cx+dx, cy+dy, 3, 3, f) }
            for (dx, dy) in [(0.0, -10.0), (0, 8), (-10, -1), (8, -1)] { rect(cx+dx, cy+dy, 2, 3, tone(f, 0.2)) }
            ellipse(cx+1, cy+1, 8, 8, tone(f, -0.2)); ellipse(cx+1, cy+1, 7, 7, "F6EEDC")
        case "cuckoo":
            for row in 0..<6 { rect(cx-3-Double(row*2)+1, cy-16+Double(row), Double(row*4)+4, 1, tone(f, -0.25)) }
            rect(cx-10, cy-10, 22, 19, tone(f, -0.25)); rect(cx-9, cy-10, 20, 18, f)
            ellipse(cx+1, cy, 6, 6, "F6EEDC")
            rect(cx-1, cy-15, 4, 3, "3A3533"); rect(cx, cy-14, 2, 1, "E7C46A")
            rect(cx-3, cy+8, 1, 10, "7A6650"); rect(cx+5, cy+8, 1, 7, "7A6650")
            rect(cx-4, cy+17, 3, 4, "8A6A40"); rect(cx+4, cy+14, 3, 4, "8A6A40")
        default:
            ellipse(cx+1, cy+1, 10, 10, tone(f, -0.25)); ellipse(cx+1, cy+1, 9, 9, f); ellipse(cx+1, cy+1, 7, 7, "F6EEDC")
        }
        let r: Double = style == "cuckoo" ? 4 : 6
        for (dx, dy) in [(0.0, -r), (0, r-1), (-r, 0), (r-1, 0)] { rect(cx+dx, cy+dy, 1, 1, "514538") }
        rect(cx, cy-4, 1, 5, "3A3533"); rect(cx, cy, 4, 1, "3A3533")
    }

    // MARK: Counters

    private func counter(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let c = palette.main, dark = tone(c, -0.35), light = tone(c, 0.24), shade = tone(c, -0.17)
        let grained = isWood(c)
        rect(x-23, y-15, 46, 32, dark); rect(x-21, y-10, 42, 25, c)
        rect(x-25, y-18, 50, 8, "E4D4AC")
        switch style {
        case "tiled":
            for yy in stride(from: -8, to: 14, by: 4) { rect(x-21, y+Double(yy), 42, 1, light) }
            for row in 0..<6 { for col in stride(from: -21, to: 21, by: 6) { rect(x+Double(col+(row % 2)*3), y-8+Double(row*4), 1, 4, shade) } }
        case "fluted":
            for xx in stride(from: -20, to: 20, by: 3) { rect(x+Double(xx), y-9, 1, 23, light); rect(x+Double(xx+1), y-9, 1, 23, shade) }
        case "planked":
            for yy in stride(from: -6, to: 15, by: 4) { rect(x-21, y+Double(yy), 42, 1, shade) }
            if grained { grain(x-20, y-9, width: 40, height: 22, color: c) }
        default:
            let panel = tone(c, 0.1)
            rect(x-19, y-7, 17, 18, panel); rect(x+2, y-7, 17, 18, panel)
            rect(x-19, y-7, 17, 1, tone(c, -0.12)); rect(x+2, y-7, 17, 1, tone(c, -0.12)); rect(x-19, y+10, 17, 1, light); rect(x+2, y+10, 17, 1, light)
            if grained { grain(x-17, y-5, width: 13, height: 16, color: c); grain(x+4, y-5, width: 13, height: 16, color: c) }
            rect(x-14, y-1, 4, 2, dark); rect(x+11, y-1, 4, 2, dark)
            rect(x-14, y-1, 3, 1, light); rect(x+11, y-1, 3, 1, light)
        }
        rect(x-23, y-17, 46, 1, "F7E6BF")
    }
    private func pastryCase(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let c = palette.main, dark = tone(c, -0.35), light = tone(c, 0.24)
        rect(x-23, y-2, 46, 19, dark); rect(x-21, y, 42, 15, c); rect(x-21, y, 42, 1, light)
        if isWood(c) { grain(x-19, y+2, width: 38, height: 12, color: c) }
        rect(x-24, y-4, 48, 3, "E4D4AC")
        rect(x-23, y-26, 46, 23, dark); rect(x-22, y-25, 44, 21, "DCE9E4")
        rect(x-22, y-14, 44, 1, "B8C9C4")
        for shelf in 0..<2 {
            let base = y-15+Double(shelf*10)
            for i in 0..<4 {
                let gx = x-19+Double(i*10)
                switch style {
                case "buns":
                    let bun = i % 2 == 0 ? "C98A4E" : "B77A42"
                    rect(gx, base-4, 7, 4, bun); rect(gx+1, base-5, 5, 1, bun); rect(gx+2, base-4, 3, 1, tone(bun, 0.3))
                    if (i + shelf) % 2 == 1 { rect(gx+1, base-3, 1, 2, tone(bun, -0.2)); rect(gx+4, base-3, 1, 2, tone(bun, -0.2)) }
                case "cookies":
                    rect(gx, base-7, 7, 7, "E9F2EF"); rect(gx, base-8, 7, 1, "B08A55")
                    for j in 0..<3 { rect(gx+1+Double(j*2), base-2-Double(j % 2*2), 2, 2, j % 2 == 0 ? "C99A5E" : "7A5238") }
                default:
                    let icing = ["F3D3D0", "FFF3DD", "E9C46A", "D9E6C8"][(i + shelf) % 4]
                    rect(gx, base-5, 7, 5, "D9A46B"); rect(gx, base-6, 7, 2, icing); rect(gx, base-3, 7, 1, icing)
                    rect(gx+3, base-7, 1, 1, "C2493F")
                }
            }
        }
        rect(x-20, y-24, 2, 8, "FFFFFF"); rect(x-17, y-24, 1, 4, "FFFFFF")
    }

    // MARK: Rugs

    private func rug(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let c = palette.main, ground = palette.color(1), accent = palette.color(2)
        let light = tone(c, 0.24), shade = tone(c, -0.17)
        rect(x-23, y-12, 46, 30, c)
        for i in 0..<7 { rect(x-26, y-10+Double(i*4), 3, 1, "E2C89E"); rect(x+23, y-10+Double(i*4), 3, 1, "E2C89E") }
        switch style {
        case "patchwork":
            let patches = [c, ground, accent, tone(c, 0.2), tone(ground, -0.1), tone(accent, 0.2)]
            for row in 0..<5 { for col in 0..<6 {
                let px = x-21+Double(col*7), py = y-10+Double(row*5)
                rect(px, py, 7, 5, patches[(row*2 + col*5 + row*col) % 6])
                rect(px, py, 7, 1, "F2E4C8"); rect(px, py, 1, 5, "F2E4C8")
                if (row + col) % 3 == 0 { rect(px+3, py+2, 1, 1, ground) }
            } }
        case "stripes":
            let bands = [ground, c, accent, c, ground]
            for row in 0..<13 { rect(x-21, y-10+Double(row*2), 42, 2, bands[(row/2) % bands.count]) }
            for row in stride(from: 0, to: 26, by: 6) { rect(x-21, y-10+Double(row), 42, 1, tone(c, -0.15)) }
        case "checks":
            rect(x-21, y-10, 42, 26, accent)
            for row in 0..<4 { for col in 0..<6 {
                rect(x-19+Double(col)*6.5, y-8+Double(row)*5.5, 6, 5, (row+col) % 2 == 0 ? c : ground)
            } }
        case "meadow":
            rect(x-21, y-10, 42, 26, ground); rect(x-19, y-8, 38, 22, c)
            for i in 0..<12 {
                let fx = x-15+Double((i % 4)*9+(i/4 % 2)*4), fy = y-5+Double((i/4)*7)
                rect(fx, fy, 3, 1, accent); rect(fx+1, fy-1, 1, 3, accent); rect(fx+1, fy, 1, 1, ground)
                rect(fx-1, fy+2, 2, 1, tone(c, -0.2))
            }
        case "kilim":
            rect(x-21, y-10, 42, 26, ground)
            for i in 0..<21 { rect(x-21+Double(i*2), y-10+Double(i % 2), 2, 1, c); rect(x-21+Double(i*2), y+15-Double(i % 2), 2, 1, c) }
            for d in 0..<3 {
                let dx = x-13+Double(d*13), dy = y+3
                for row in 0..<9 {
                    let w = Double(9 - abs(4 - row) * 2)
                    rect(dx-w/2, dy-9+Double(row*2), w, 2, d == 1 ? accent : c)
                }
                rect(dx-1, dy-2, 2, 2, ground)
            }
        default:
            rect(x-19, y-8, 38, 22, ground); rect(x-15, y-5, 30, 16, c)
            for row in 0..<9 { for col in 0..<16 {
                if (row+col) % 3 == 0 { rect(x-14+Double(col*2), y-5+Double(row*2), 1, 1, light) }
            } }
            for i in 0..<5 { rect(x-11+Double(i*5), y-1+Double(i % 2*5), 3, 3, i % 2 == 0 ? shade : accent) }
        }
    }
    private func roundRug(_ style: String, _ palette: DecorPalette, _ x: Double, _ y: Double) {
        let c = palette.main, ground = palette.color(1), accent = palette.color(2)
        let cy = y+3
        switch style {
        case "sunburst":
            ellipse(x, cy, 23, 15, tone(c, -0.15)); ellipse(x, cy, 22, 14, c)
            for ray in 0..<12 {
                let angle = Double(ray) * Double.pi / 6
                for step in 4..<12 { rect(x + (cos(angle) * Double(step) * 1.7).rounded(), cy + (sin(angle) * Double(step) * 1.05).rounded(), 2, 1, ray % 2 == 0 ? ground : accent) }
            }
            ellipse(x, cy, 6, 4, accent); ellipse(x, cy, 3, 2, ground)
        case "flower":
            ellipse(x, cy, 23, 15, tone(c, -0.15)); ellipse(x, cy, 22, 14, c)
            for petal in 0..<6 {
                let angle = Double(petal) * Double.pi / 3
                ellipse(x + (cos(angle) * 11).rounded(), cy + (sin(angle) * 7).rounded(), 6, 4, ground)
            }
            ellipse(x, cy, 5, 4, accent)
        default:
            let rings = [tone(c, -0.15), c, ground, accent, c, ground, accent]
            for (i, ring) in rings.enumerated() { ellipse(x, cy, 23-Double(i)*3.2, 15-Double(i)*2.1, ring) }
            for i in 0..<14 { rect(x-20+Double((i*7) % 40), cy-1+Double((i*5) % 3), 1, 1, tone(ground, 0.2)) }
        }
    }

    // MARK: Menu boards

    private func menuBoard(_ style: String, _ f: String, _ x: Double, _ y: Double) {
        rect(x-20, y-27, 40, 36, tone(f, -0.2)); rect(x-20, y-27, 39, 35, f)
        rect(x-19, y-26, 37, 1, tone(f, 0.28))
        let surface: String = switch style {
        case "train": "48574D"
        case "paper": "BD9164"
        case "letter": "3B3836"
        default: "4A5649"
        }
        rect(x-17, y-24, 34, 30, surface)
        switch style {
        case "train":
            for row in 0..<4 { for col in 0..<7 { rect(x-14+Double(col*4), y-20+Double(row*6), 3, 4, "DDD9BC") } }
        case "letter":
            for yy in stride(from: -22, to: 5, by: 2) { rect(x-17, y+Double(yy), 34, 1, "2E2C2B") }
            text("MENU", x, y-17, size: 6, color: "EFE8DA")
            for i in 0..<3 { rect(x-11, y-10+Double(i*5), 14-Double(i % 2*3), 1, "EFE8DA"); rect(x+8, y-10+Double(i*5), 3, 1, "EFE8DA") }
        case "doodle":
            text("TODAY", x, y-18, size: 5, color: "F0DABB")
            rect(x-12, y-11, 8, 6, "F0DABB"); rect(x-11, y-10, 6, 4, "4A5649"); rect(x-4, y-10, 2, 3, "F0DABB"); rect(x-11, y-5, 6, 1, "F0DABB")
            rect(x-10, y-14, 1, 2, "F0DABB"); rect(x-8, y-15, 1, 2, "F0DABB")
            rect(x+3, y-10, 2, 2, "E7A6A6"); rect(x+6, y-10, 2, 2, "E7A6A6"); rect(x+3, y-9, 5, 2, "E7A6A6"); rect(x+4, y-7, 3, 1, "E7A6A6"); rect(x+5, y-6, 1, 1, "E7A6A6")
            for i in 0..<2 { rect(x-11, y-1+Double(i*3), 18, 1, "C9D0B8") }
            rect(x+11, y-20, 1, 3, "F2D58A"); rect(x+10, y-19, 3, 1, "F2D58A")
        default:
            let ink = style == "paper" ? "5A4939" : "F0DABB"
            if style == "paper" { grain(x-15, y-21, width: 29, height: 26, color: surface); rect(x-12, y-24, 5, 3, "DBC393"); rect(x+7, y-24, 5, 3, "DBC393") }
            text("MENU", x, y-17, size: 6, color: ink)
            for i in 0..<3 { rect(x-11, y-10+Double(i*5), 14-Double(i % 2*3), 1, ink); rect(x+8, y-10+Double(i*5), 3, 1, ink) }
        }
    }
    private func noticeboard(_ style: String, _ f: String, _ x: Double, _ y: Double) {
        frame(f, x-20, y-27, 40, 34, mat: false)
        rect(x-17, y-24, 34, 28, "C49A6C")
        for i in 0..<18 { rect(x-16+Double((i*13) % 32), y-23+Double((i*7) % 26), 1, 1, i % 2 == 0 ? "A97F55" : "D5AE80") }
        let pins = ["C2493F", "5D7FA8", "E0B95E"]
        switch style {
        case "postcards":
            for (i, card) in [(-15.0, -22.0), (0, -20), (-10, -9)].enumerated() {
                rect(x+card.0, y+card.1, 13, 9, "F4EEE1")
                rect(x+card.0+1, y+card.1+1, 11, 4, ["8AAFC4", "E7C46A", "A9C4A0"][i]); rect(x+card.0+1, y+card.1+5, 11, 2, ["759CA1", "C0704F", "6F8060"][i])
                rect(x+card.0+6, y+card.1, 1, 1, pins[i])
            }
            rect(x+5, y-8, 9, 10, "FFF4C7"); for l in 0..<3 { rect(x+6, y-6+Double(l*2), 7, 1, "B9A27C") }
        case "photos":
            for (i, photo) in [(-15.0, -22.0), (-2, -23), (8, -15), (-12, -9)].enumerated() {
                rect(x+photo.0, y+photo.1, 9, 11, "FBF8F0"); rect(x+photo.0+1, y+photo.1+1, 7, 7, ["D7A77B", "8E8A99", "A9C4A0", "E0B95E"][i])
                rect(x+photo.0+3, y+photo.1+3, 3, 3, ["F2EBDD", "2F2B2A", "F2EBDD", "C98A4E"][i])
                rect(x+photo.0+4, y+photo.1, 1, 1, pins[i % 3])
            }
        default:
            for (i, note) in [(-15.0, -22.0), (-2, -21), (9, -23), (-12, -10), (2, -9)].enumerated() {
                let colour = ["FFF0A8", "F6C9C9", "CFE6CF", "CFE0F2", "FFF0A8"][i]
                rect(x+note.0, y+note.1, 9, 9, colour); rect(x+note.0, y+note.1+8, 9, 1, tone(colour, -0.12))
                for l in 0..<2 { rect(x+note.0+1, y+note.1+3+Double(l*2), 6-Double(l*2), 1, "8C7A62") }
                rect(x+note.0+4, y+note.1, 1, 1, pins[i % 3])
            }
        }
    }
}
