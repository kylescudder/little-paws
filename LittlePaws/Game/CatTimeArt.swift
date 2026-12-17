import SwiftUI

/// A little illustrated scene in the book, separate from the café's floor plan.
struct CatTimeArt: View {
    let cat: CatStaff
    let guest: CatStaff?
    let activity: CatActivity?
    let still: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.24, paused: still || activity == nil)) { timeline in
            let frame = still ? 2 : Int(timeline.date.timeIntervalSinceReferenceDate / 0.24) % 8
            Canvas { context, size in
                let scale = min(size.width / 114, size.height / 70)
                context.translateBy(x: size.width / 2, y: size.height / 2)
                context.scaleBy(x: scale, y: scale)
                context.translateBy(x: -72, y: -36)
                let painter = PixelPainter(context: context)
                painter.windowCorner()
                painter.visit(cat, guest: guest, activity: activity, frame: frame)
            }
        }
    }
}

private extension PixelPainter {
    func windowCorner() {
        wallSurface(WallStyle.resolve("pinstripe.buttermilk"), in: CGRect(x: -140, y: -60, width: 424, height: 104))
        floorSurface(FloorStyle.resolve("planks.honey"), in: CGRect(x: -140, y: 44, width: 424, height: 100))
        rect(-140, 39, 424, 6, "925532")
        rect(-140, 40, 424, 2, "C88851")
        rect(45, -10, 65, 43, "70412E")
        outdoors(in: CGRect(x: 48, y: -4, width: 59, height: 34), season: .spring,
                 weather: CafeWeather(kind: .clear, daysRemaining: 1), time: 0, evening: 0)
        rect(76, -4, 3, 35, "EBD1A7")
        rect(48, 12, 59, 2, "EBD1A7")
        for x in [46.0, 100] {
            rect(x, -5, 9, 32, "BA684C")
            rect(x + 2, -5, 2, 31, "DE9570")
            rect(x, 19, 9, 2, "F3C579")
        }
        rect(42, 31, 71, 4, "965E36")
        rect(43, 31, 69, 1, "F8C583")
        furniture(.find("bookshelf"), look: .init(style: "stacked", palette: "walnut"), 18, 35)
        furniture(.find("plant-large"), look: .init(style: "fern", palette: "terracotta"), 129, 41)
        rect(27, 51, 91, 16, "8B4838")
        rect(28, 51, 89, 15, "BD684D")
        rect(31, 53, 83, 11, "EABD78")
        rect(32, 54, 81, 9, "D58960")
        for x in stride(from: 33.0, to: 112, by: 5) {
            rect(x, 55, 2, 1, "F6CE8C")
            rect(x, 61, 2, 1, "F6CE8C")
        }
        lightShaft(81, top: 31, bottom: 68, topWidth: 51, bottomWidth: 80, strength: 0.42, color: "FFF1A2")
    }

    func visit(_ friend: CatStaff, guest: CatStaff?, activity: CatActivity?, frame: Int) {
        let beat = Double([0, 1, 2, 2, 1, 0, 0, 0][frame])
        let special = activity == .talent
        let quiet = activity == .quiet || special
        let pet = activity == .pet
        let nap = quiet && friend.appearance == .freddie
        let seat = quiet && friend.appearance == .ollie
        let sniff = pet && friend.appearance == .snips
        let jump = pet && friend.appearance == .eddie
        let x = quiet ? 42.0 : 54.0 + (sniff ? beat * 2 : 0)
        let y = nap ? 32 + beat / 2 : 24 - (jump ? beat * 3 : 0)
        if seat {
            furniture(.find("armchair"), look: .init(style: "wingback", palette: "rose"), 92, 45)
            lightPool(92, 45, width: 29, height: 13, strength: 0.4, color: "FFDF67")
        }
        if special && friend.appearance == .charlie {
            for i in 0..<16 {
                let inset = Double(i * 2)
                rect(36 + inset, 46 - inset, 72 - 2 * inset, 2, i % 3 == 0 ? "F4C088" : "AA6253")
            }
        }
        if let guest {
            cat(79, seat ? 20 : 30 - beat, color: guest.color, accessory: guest.accessory, appearance: guest.appearance)
        }
        cat(x, y, color: friend.color, accessory: friend.accessory, scale: 1.25, appearance: friend.appearance)
        if pet {
            littleHeart(x + 23, y - 4 - beat)
            petResponse(friend, x: x, y: y, beat: beat)
        }
        if special { littleHeart(72, 17 - beat) }
        if quiet {
            signature(friend.appearance, beat: beat, special: special)
        } else if let activity, !pet {
            let declined = activity == friend.profile.pass
            let toyX = declined ? 103 : 90 + beat * 3
            let toyY = declined ? 55 : 55 - beat * 2
            switch activity {
            case .chicken, .salmon:
                rect(toyX - 8, 56, 17, 3, "A97456")
                rect(toyX - 9, 54, 19, 3, "FFF2D6")
                rect(toyX - 5, 51, 10, 4, activity == .salmon ? "E67F57" : "D6A264")
                rect(toyX - 3, 52, 5, 1, "FFE6B3")
            case .ribbon:
                for i in 0..<12 {
                    let h = Double((i + Int(beat)) % 4)
                    rect(toyX - 10 + Double(i * 2), toyY - min(h, 4 - h), 2, 3, "AE4262")
                }
            case .bell, .ball:
                rect(toyX - 4, toyY - 5, 8, 7, "75402E")
                rect(toyX - 3, toyY - 6, 6, 7, activity == .bell ? "FFC450" : "608F87")
                rect(toyX - 1, toyY - 5, 2, 2, "FFF3D5")
                if activity == .bell { rect(toyX - 6, toyY, 12, 2, "ECA336") }
            default: break
            }
            if !declined { littleHeart(82, 29 - beat) }
        }
    }

    func petResponse(_ friend: CatStaff, x: Double, y: Double, beat: Double) {
        switch friend.appearance {
        case .ollie:
            rect(x + 18, y + 28 - beat, 11, 4, friend.color)
            rect(x + 26, y + 27 - beat, 5, 5, "47474D")
        case .freddie:
            rect(x + 15, y + 20, 4, 1 + beat, "925959")
            if beat > 0 { rect(x + 16, y + 21, 2, beat, "EA9B92") }
        case .eddie:
            rect(x + 24, y + 21 - beat, 9, 4, friend.color)
            rect(x + 29, y + 16 - beat, 6, 7, "FFF0CC")
            rect(x + 30, y + 19 - beat, 3, 2, "E49C88")
        case .echo:
            rect(x + 9, y + 27, 5, 4 + beat * 2, "F2EBDD")
        case .charlie:
            rect(x + 9, y + 28, 6, 4 + beat, "F2EBDD")
            rect(x + 20, y + 28, 6, 6 - beat, "F2EBDD")
        case .snips:
            rect(x + 33, y + 15, 4, 1, "965035")
            rect(x + 33, y + 18, 3, 1, "965035")
        case .duffy:
            for side in [5.0, 23.0] {
                rect(x + side, y + 18 - beat, 5, 1, "FFF0CC")
                rect(x + side, y + 19 + beat, 5, 1, "FFF0CC")
            }
        case .sal:
            if beat > 0 {
                for eye in [8.75, 20.0] {
                    rect(x + eye, y + 13.75, 3.75, 2.5, friend.color)
                    rect(x + eye, y + 15, 3.75, 1, "392D26")
                }
            }
        case nil: break
        }
    }

    func littleHeart(_ x: Double, _ y: Double) {
        rect(x, y, 3, 2, "BE4642")
        rect(x + 4, y, 3, 2, "BE4642")
        rect(x, y + 2, 7, 2, "BE4642")
        rect(x + 1, y + 4, 5, 1, "BE4642")
        rect(x + 2, y + 5, 3, 1, "BE4642")
        rect(x + 3, y + 6, 1, 1, "BE4642")
        rect(x + 1, y + 1, 1, 1, "FFBFA5")
    }

    func signature(_ identity: CatAppearance?, beat: Double, special: Bool) {
        let x = special ? 75.0 : 90.0
        switch identity {
        case .ollie:
            rect(65, 47 - beat, 12, 4, "303033")
            rect(74, 46 - beat, 5, 5, "47474D")
            for a in [82.0, 101] {
                rect(a, 18 + beat, 1, 5, "FFF4A3")
                rect(a - 2, 20 + beat, 5, 1, "FFF4A3")
            }
        case .freddie:
            // Quilt covers the paws. A whisk leans against the rim of a blue mixing bowl.
            rect(43, 56, 31, 8, "98AC90")
            rect(42, 55, 32, 3, "FFE8BA")
            for i in 0..<7 { rect(44 + Double(i * 4), 58, 2, 5, "7D967E") }
            let b = special ? 73.0 : 86.0
            for i in 0..<7 { rect(b + Double(i), 53 - Double(i * 2), 2, 3, "875033") }
            rect(b - 11, 51, 22, 4, "674333")
            rect(b - 9, 54, 18, 6, "528182")
            rect(b - 7, 59, 14, 3, "416362")
            rect(b - 11, 51, 22, 2, "FFEFCE")
            rect(b - 8, 55, 16, 2, "95C8B7")
            text("z", 62, 27 - beat, size: 8)
            text("Z", 68, 20 - 2 * beat, size: 10)
        case .eddie:
            rect(65, 37 - beat, 10, 5, "DAA56A")
            rect(71, 33 - beat, 5, 6, "FFF0CC")
            if special { rect(76, 33 + beat, 6, 5, "FFF0CC") }
            else {
                rect(88, 26 - beat, 8, 5, "78503A")
                rect(86, 27 - beat, 3, 2, "DD8A40")
                rect(92, 24, 6, 3, "AF7754")
            }
        case .echo:
            rect(x - 8, 58, 17, 2, "F6D590")
            rect(x + 4, 51, 5, 5, "FCF1D4")
            rect(x - 6, 50, 12, 8, "698E79")
            rect(x - 5, 50, 10, 2, "83503B")
            rect(x - 1, 45 - beat, 2, 3, "FFF4DF")
        case .snips:
            rect(x - 8, 50, 16, 10, "A34644")
            rect(x - 5, 53, 10, 4, "F7C680")
            rect(x - 9, 47 - beat * 2, 18, 3, "713834")
            if special { rect(x - 2, 47, 7, 2, "FFE06A"); rect(x - 3, 46, 3, 4, "FFE06A") }
        case .duffy:
            rect(x - 11, 56, 22, 4, "FFF2D3")
            rect(x - 6 - beat, 53, 5, 4, "B66834")
            rect(x + beat, 52, 7, 5, "B66834")
        case .charlie:
            for row in 0..<3 {
                for i in 0..<11 {
                    rect(42 + Double(i * 6), 52 + Double(row * 4) - beat, 6, 4,
                         ["E0A15E", "FFF0CA", "B86558", "829376"][(row + i) % 4])
                }
            }
        case .sal, nil:
            waitingBook(x, 54)
            rect(x - beat, 54 - beat, 3 + beat, 4, "FFF6DD")
        }
    }
}
