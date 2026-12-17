import SwiftUI

/// The front of the player's café as seen from the street: their façade, awning, sign, cats in the
/// window, garden beds and the pieces they put on the patio. Drawn on a 480 × 250 grid.
struct StreetView: View {
    let game: GameState
    let season: CafeSeason
    let weather: CafeWeather
    var time: TimeInterval = 0
    /// False for a café that is resting today: nobody sits on its patio.
    var guestsWelcome = true
    static let size = CGSize(width: 480, height: 250)

    var body: some View {
        Canvas { context, size in
            let scale = max(size.width / Self.size.width, size.height / Self.size.height)
            context.translateBy(x: (size.width - Self.size.width * scale) / 2, y: (size.height - Self.size.height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            PixelPainter(context: context).streetFront(game: game, season: season, weather: weather, time: time, guestsWelcome: guestsWelcome)
        }
        .background(Color(hex: "C2CCA5"))
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("The front of \(game.cafeName)")
        .accessibilityValue(StreetView.describe(game.exteriorOrDefault) + (guestsWelcome ? StreetView.describeGuests(game, weather: weather.kind) : ""))
        .accessibilityIdentifier("streetView")
    }

    static func describeGuests(_ game: GameState, weather: WeatherKind) -> String {
        let tables = game.seatedPatioTables(weather: weather)
        return tables == 0 ? "" : ", guests at \(tables) patio \(tables == 1 ? "table" : "tables")"
    }

    static func describe(_ outside: CafeExterior) -> String {
        let awning = outside.awning == .none ? "no awning" : "\(outside.awningColor.name.lowercased()) \(outside.awning.name.lowercased()) awning"
        return "\(outside.facade.name) façade, \(awning), \(outside.sign.name.lowercased()), \(outside.leftBed.name.lowercased()) and \(outside.rightBed.name.lowercased()) beds, \(outside.paving.name.lowercased()) patio with \(outside.patio.count) \(outside.patio.count == 1 ? "piece" : "pieces")"
    }
}

extension PixelPainter {
    /// The café sign, 113 × 25 from `top`, with its fixings above. The painted board is the
    /// original sign, pixel for pixel.
    func cafeSign(_ style: CafeExterior.SignStyle, color: String, name: String, x: Double, top: Double) {
        let label = String(name.prefix(20))
        switch style {
        case .board:
            rect(x+12,top-9,2,11,"81664B"); rect(x+98,top-9,2,11,"81664B")
            rect(x,top,113,25,"6B7C5E"); rect(x+3,top+3,107,19,color)
            text(label,x+56,top+12,size:10,color:"FFF1D0")
        case .hanging:
            rect(x+4,top-9,105,3,"5A3D2B"); rect(x+4,top-9,105,1,"8C6446")
            for chain in [x+22, x+90] { for i in 0..<4 { rect(chain,top-6+Double(i)*2,2,1,"C9A45C") } }
            rect(x+12,top,89,25,"5A3D2B"); rect(x+10,top+3,93,19,"5A3D2B")
            rect(x+14,top+2,85,21,color); rect(x+12,top+5,89,15,color)
            rect(x+14,top+2,85,1,tone(color, 0.35)); rect(x+14,top+22,85,1,tone(color, -0.25))
            text(label,x+56,top+12,size:9,color:"FFF1D0")
        case .brass:
            rect(x+2,top+22,109,2,tone(color, -0.2))
            for bolt in [x+6, x+56, x+106] { rect(bolt,top+21,2,2,"C9A45C") }
            text(label,x+57,top+13,size:11,color:"4A3426")
            text(label,x+56,top+12,size:11,color:"D9B467")
        case .chalk:
            rect(x+12,top-9,2,11,"81664B"); rect(x+98,top-9,2,11,"81664B")
            rect(x,top,113,25,"8A5D3B"); rect(x+1,top+1,111,1,"B98458")
            rect(x+3,top+3,107,19,"38433F"); rect(x+5,top+5,103,1,"4A5652")
            text(label,x+56,top+11,size:9,color:"F3EEDF")
            rect(x+30,top+18,53,1,color); rect(x+8,top+6,3,3,color); rect(x+102,top+6,3,3,color)
        }
    }

    /// A striped, scalloped or plain awning across `width` at `y`.
    func awning(_ style: CafeExterior.Awning, color: CafeExterior.Paint, x: Double, y: Double, width: Double, depth: Double, season: CafeSeason) {
        guard style != .none else {
            rect(x, y+depth-4, width, 4, "6B4A35"); rect(x, y+depth-4, width, 1, "A27A52")
            return
        }
        let main = color.tones.main, pale = color == .cream ? "F7EBD0" : "FFF1D6"
        rect(x-2, y-2, width+4, 3, "5A3D2B")
        let band = 12.0
        var i = 0
        for sx in stride(from: x, to: x+width, by: band) {
            let w = min(band, x+width-sx)
            let fill = style == .plain ? main : (i % 2 == 0 ? main : pale)
            rect(sx, y, w, depth, fill)
            rect(sx, y+depth-3, w, 1, tone(fill, -0.18))
            if style == .scalloped {
                rect(sx+1, y+depth, w-2, 2, fill); rect(sx+3, y+depth+2, max(1,w-6), 2, fill)
            }
            i += 1
        }
        rect(x, y, width, 2, tone(main, 0.3))
        if season == .winter { rect(x, y-3, width, 2, "F1F3EC") }
    }

    /// A raised planting bed, with its season showing in the leaves and blossom.
    func gardenBed(_ bed: CafeExterior.Bed, x: Double, y: Double, width: Double, season: CafeSeason) {
        rect(x, y+6, width, 10, "7A5236"); rect(x, y+6, width, 2, "A0744A"); rect(x+1, y+14, width-2, 2, "5E3E2A")
        rect(x+2, y+4, width-4, 3, "5B4033")
        let green = season == .autumn ? "8D8A4E" : season == .winter ? "6E806C" : "6F9A5C"
        let light = season == .autumn ? "B99C56" : season == .winter ? "93A391" : "8DB474"
        let count = Int(width / 7)
        for i in 0..<count {
            let px = x + 3 + Double(i) * 7
            switch bed {
            case .empty:
                rect(px+1, y+4, 2, 1, "7A5A44")
            case .meadow:
                rect(px+2, y-4, 1, 8, green); rect(px+4, y-1, 1, 5, light)
                if season != .winter { rect(px+1, y-6, 3, 2, ["F1DE9B","F4F1E6","E9B7B4"][i % 3]) }
            case .roses:
                rect(px, y-3, 7, 7, green); rect(px+1, y-5, 5, 3, light)
                if season == .spring || season == .summer { rect(px+2, y-4, 3, 3, i % 2 == 0 ? "C95B5B" : "E59A9A"); rect(px+3, y-4, 1, 1, "F3C3C0") }
                else if season == .autumn { rect(px+3, y-3, 2, 2, "B5643C") }
            case .lavender:
                rect(px+1, y-2, 5, 6, "8C9B86")
                for s in [px+1, px+3, px+5] { rect(s, y-7, 1, 6, "7E8F79"); if season != .winter { rect(s, y-8, 1, 4, "8E7BB5") } }
            case .ferns:
                rect(px, y-1, 7, 5, green); rect(px+1, y-4, 2, 4, light); rect(px+4, y-5, 2, 5, green); rect(px+5, y-6, 1, 2, light)
            case .herbs:
                rect(px+1, y-2, 5, 6, green); rect(px+2, y-4, 3, 3, light)
                if season == .summer { rect(px+3, y-5, 1, 1, "F4F1E6") }
            }
            if season == .winter && bed != .empty { rect(px, y-5, 6, 1, "F1F3EC") }
        }
    }

    func paving(_ kind: CafeExterior.Paving, x: Double, y: Double, width: Double, height: Double) {
        switch kind {
        case .brick:
            rect(x, y, width, height, "B5755A")
            for (row, yy) in stride(from: y, to: y+height, by: 6).enumerated() {
                rect(x, yy, width, 1, "93583F")
                for bx in stride(from: x + (row % 2 == 0 ? 0 : 7), to: x+width, by: 14) { rect(bx, yy, 1, 6, "93583F") }
            }
        case .slate:
            rect(x, y, width, height, "7F8A8D")
            for (row, yy) in stride(from: y, to: y+height, by: 12).enumerated() {
                rect(x, yy, width, 1, "5F6A6E")
                for bx in stride(from: x + Double(row % 3) * 6, to: x+width, by: 18) { rect(bx, yy, 1, 12, "5F6A6E"); rect(bx+2, yy+2, 6, 1, "99A3A5") }
            }
        case .decking:
            rect(x, y, width, height, "B8875A")
            for yy in stride(from: y, to: y+height, by: 5) { rect(x, yy, width, 1, "8E6240"); rect(x, yy+1, width, 1, "CB9C6D") }
        case .gravel:
            rect(x, y, width, height, "CBBB9A")
            for i in 0..<Int(width * height / 40) {
                let gx = x + Double((i * 37) % Int(max(1, width))), gy = y + Double((i * 17) % Int(max(1, height)))
                rect(gx, gy, 2, 1, i % 3 == 0 ? "A8977A" : "E0D3B6")
            }
        }
    }

    /// The street elevation. Windows show the café's own cats and the warm light of its lamps.
    func streetFront(game: GameState, season: CafeSeason, weather: CafeWeather, time: TimeInterval, guestsWelcome: Bool = true) {
        let outside = game.exteriorOrDefault
        let paint = outside.facade.tones
        outdoors(in: CGRect(x: 0, y: 0, width: 480, height: 250), season: season, weather: weather, time: time, evening: 0)
        // The building: cornice, painted boards, then the shopfront.
        rect(34, 22, 412, 10, "5E3B2A"); rect(36, 30, 408, 3, "C49A6A")
        rect(40, 33, 400, 167, paint.main)
        for yy in stride(from: 40.0, to: 200, by: 8) { rect(40, yy, 400, 1, paint.shade) }
        rect(40, 33, 3, 167, paint.light); rect(437, 33, 3, 167, paint.shade)
        cafeSign(outside.sign, color: game.signColor, name: game.cafeName, x: 183, top: 47)
        let lamps = game.furniture.contains { $0.item.category == .lamps }
        for (index, wx) in [70.0, 290].enumerated() {
            rect(wx-4, 100, 128, 72, "624632"); rect(wx-2, 102, 124, 68, "B27C48")
            rect(wx+2, 106, 116, 60, lamps ? "F2CF94" : "D9C39A")
            rect(wx+2, 140, 116, 26, lamps ? "E7B97A" : "C8AF86")
            if lamps { ellipse(wx+60, 118, 16, 8, "FFE7B0") }
            if game.staff.indices.contains(index) {
                let cat = game.staff[index]
                self.cat(wx + (index == 0 ? 20 : 70), 138, color: cat.color, accessory: cat.accessory, appearance: cat.appearance)
            }
            if let plant = game.furniture.first(where: { $0.item.category == .plants }), index == 1 {
                furniture(plant.item, look: plant.look, wx+24, 158)
            }
            rect(wx+59, 106, 2, 60, "E8D5AD"); rect(wx+2, 135, 116, 2, "E8D5AD")
            rect(wx-6, 170, 132, 4, "70482F"); rect(wx-4, 170, 128, 1, "D5A369")
        }
        // The door, with its own little sign.
        rect(206, 100, 68, 100, "624632"); rect(210, 104, 60, 96, outside.facade == .walnut ? "4E6E68" : paint.shade)
        rect(216, 110, 48, 36, "F2CF94"); rect(239, 110, 2, 36, "E8D5AD")
        rect(214, 152, 52, 42, tone(outside.facade == .walnut ? "4E6E68" : paint.shade, -0.15))
        rect(258, 158, 3, 8, "D9B467")
        let open = game.phase == .service
        rect(222, 124, 36, 11, open ? "6B7C5E" : "8A5D3B"); text(open ? "OPEN" : "SOON", 240, 129.5, size: 6, color: "FFF1D0")
        awning(outside.awning, color: outside.awningColor, x: 52, y: 80, width: 376, depth: 18, season: season)
        gardenBed(outside.leftBed, x: 64, y: 176, width: 136, season: season)
        gardenBed(outside.rightBed, x: 280, y: 176, width: 136, season: season)
        // Steps, the pavement, then whatever the player set out on the patio.
        rect(200, 196, 80, 6, "C4AE84"); rect(200, 196, 80, 1, "E0CBA0")
        paving(outside.paving, x: 0, y: 202, width: 480, height: 48)
        rect(0, 202, 480, 2, "6F5A45")
        let seated = guestsWelcome ? game.seatedPatioGuests(weather: weather.kind) : [:]
        for piece in outside.patio.sorted(by: { $0.column < $1.column }) {
            let spot = Double(piece.column)
            let px = piece.column < 3 ? 70 + spot * 52 : 306 + (spot - 3) * 52
            ellipse(px+1, 238, 18, 3, "564D43")
            let guests = seated[piece.id]
            if let guests { patioGuests(px, 228, index: guests, time: time) }
            furniture(piece.item, look: piece.look, px, 228)
            if let guests { patioCups(px, 228, index: guests, time: time) }
        }
    }

    /// A pair of guests sharing a patio table, one on each of its seats. Drawn before the table so
    /// it tucks in their laps. Each blinks slowly on their own rhythm; at time zero (paused service
    /// or Reduce Motion) they sit perfectly still.
    func patioGuests(_ x: Double, _ y: Double, index: Int, time: TimeInterval) {
        let pairs = [("C9B28F", "8F8579"), ("A3A0A1", "D9A877"), ("E0D2B7", "7E7068")]
        let pair = pairs[index % pairs.count]
        for (guest, (gx, coat)) in [(x - 35, pair.0), (x + 16, pair.1)].enumerated() {
            let scale = 0.75, gy = y - 21
            cat(gx, gy, color: coat, accessory: guest == 0 && index == 1 ? "Bow" : "None", scale: scale)
            let blink = time > 0 && Int(time * 0.8 + Double(index * 2 + guest) * 1.7) % 7 == 0
            if blink {
                for eye in [7.0, 17.0] {
                    rect(gx + eye * scale, gy + 11 * scale, 2 * scale, 3 * scale, coat)
                    rect(gx + eye * scale, gy + 12.5 * scale, 2 * scale, 0.75, "3E3029")
                }
            }
        }
    }
    /// Two cups on the table top, with steam that rises only while time moves.
    func patioCups(_ x: Double, _ y: Double, index: Int, time: TimeInterval) {
        for (i, cx) in [x - 10, x + 6].enumerated() {
            rect(cx - 1, y - 7, 7, 1, "F3EAD8")
            rect(cx, y - 11, 5, 4, i == 0 ? "EFE3CA" : "D9B9A0"); rect(cx, y - 11, 5, 1, "6E4A35"); rect(cx + 5, y - 10, 1, 2, i == 0 ? "EFE3CA" : "D9B9A0")
            guard time > 0 else { rect(cx + 2, y - 14, 1, 2, "F6EEDF"); continue }
            for puff in 0..<2 {
                let rise = (time * 1.1 + Double(puff) / 2 + Double(index + i) * 0.35).truncatingRemainder(dividingBy: 1)
                rect(floor(cx + 1 + Double((puff + Int(time * 2)) % 2) * 2), floor(y - 13 - rise * 7), 1, 2, "F6EEDF")
            }
        }
    }

    /// The outside in the room scene: paving in front of the café, beds beside the door, an awning
    /// over the step and patio pieces in a row. Drawn only once the player has chosen an outside.
    func sceneExterior(_ outside: CafeExterior, layout: CafeLayout, season: CafeSeason, foreground: Bool,
                       guests: [String: Int] = [:], time: TimeInterval = 0) {
        let front = CafeLayout.y(CafeLayout.doorRow) + 31
        if !foreground {
            let columns = layout.tiles.map(\.column)
            for column in (columns.min() ?? 0)...(columns.max() ?? 9) where !layout.contains(column, CafeLayout.doorRow + 1) {
                paving(outside.paving, x: CafeLayout.x(column) - (column == columns.min() ? 10 : 0), y: front + 6,
                       width: 44 + (column == columns.min() || column == columns.max() ? 10 : 0), height: 46)
            }
            return
        }
        gardenBed(outside.leftBed, x: 296, y: front + 4, width: 42, season: season)
        gardenBed(outside.rightBed, x: 424, y: front + 4, width: 42, season: season)
        awning(outside.awning, color: outside.awningColor, x: 338, y: front - 2, width: 84, depth: 9, season: season)
        let columns = [0, 1, 2, 3, 4, 10]
        for piece in outside.patio.sorted(by: { $0.column < $1.column }) {
            let column = columns[min(max(0, piece.column), columns.count - 1)]
            guard !layout.contains(column, CafeLayout.doorRow + 1) else { continue }
            let x = CafeLayout.x(column) + 22, guest = guests[piece.id]
            if let guest { patioGuests(x, front + 26, index: guest, time: time) }
            furniture(piece.item, look: piece.look, x, front + 26)
            if let guest { patioCups(x, front + 26, index: guest, time: time) }
        }
    }
}
