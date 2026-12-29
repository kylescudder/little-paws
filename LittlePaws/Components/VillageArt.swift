import SwiftUI

/// The neighbourhood map on a 320×180 pixel grid. Each project has a tired and a restored
/// drawing, so a completed project changes the map the player keeps coming back to.
enum VillageMapLayout {
    static let size = CGSize(width: 320, height: 180)
    static func frame(_ place: VillagePlace) -> CGRect {
        switch place {
        case .library: CGRect(x: 14, y: 14, width: 64, height: 50)
        case .garden: CGRect(x: 100, y: 12, width: 70, height: 52)
        case .park: CGRect(x: 216, y: 104, width: 92, height: 64)
        case .square: CGRect(x: 196, y: 10, width: 108, height: 56)
        }
    }
    static func cafe(_ id: String) -> CGRect {
        switch id {
        case "bookshop": CGRect(x: 82, y: 108, width: 50, height: 42)
        case "garden": CGRect(x: 148, y: 108, width: 50, height: 42)
        default: CGRect(x: 16, y: 108, width: 50, height: 42)
        }
    }
}

struct VillageMapArt: View {
    let world: Neighborhood
    let season: CafeSeason
    var selected: VillagePlace?

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / VillageMapLayout.size.width, size.height / VillageMapLayout.size.height)
            let dx = (size.width - VillageMapLayout.size.width * scale) / 2
            let dy = (size.height - VillageMapLayout.size.height * scale) / 2
            var map = context
            map.translateBy(x: dx, y: dy)
            map.scaleBy(x: scale, y: scale)
            let p = PixelPainter(context: map)
            p.villageGround(season)
            for id in ["home", "bookshop", "garden"] {
                let cafe = world.locations.first { $0.id == id }
                p.villageCafe(VillageMapLayout.cafe(id), sign: cafe?.state.signColor, open: cafe != nil)
            }
            for place in VillagePlace.allCases {
                let frame = VillageMapLayout.frame(place)
                let restored = world.restoredDay(place) != nil
                switch place {
                case .library: p.villageLibrary(frame, restored: restored)
                case .garden: p.villageGarden(frame, restored: restored, season: season)
                case .park: p.villagePark(frame, restored: restored, season: season)
                case .square: p.villageSquare(frame, restored: restored)
                }
                if world.visitorWaiting(place) {
                    let story = place.story
                    p.cat(frame.maxX - 22, frame.maxY - 22, color: story.colour, scale: 0.7)
                    p.rect(frame.maxX - 10, frame.maxY - 32, 7, 9, "FFF0D2")
                    p.rect(frame.maxX - 7, frame.maxY - 30, 1, 4, "BC7250")
                    p.rect(frame.maxX - 7, frame.maxY - 25, 1, 1, "BC7250")
                }
                if place == selected {
                    let f = frame.insetBy(dx: -3, dy: -3)
                    for (x, y, w, h) in [(f.minX, f.minY, f.width, 2.0), (f.minX, f.maxY - 2, f.width, 2), (f.minX, f.minY, 2, f.height), (f.maxX - 2, f.minY, 2, f.height)] {
                        p.rect(x, y, w, h, "FFF0D2")
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }
}

extension PixelPainter {
    fileprivate func villageGround(_ season: CafeSeason) {
        let (grass, tuft): (String, String) = switch season {
        case .spring: ("A7C17F", "8FAE6A")
        case .summer: ("98B86C", "7FA058")
        case .autumn: ("B7AC70", "A08F55")
        case .winter: ("DDE4E2", "C4CFCF")
        }
        rect(0, 0, 320, 180, grass)
        for i in 0..<60 {
            let x = Double((i * 53) % 316), y = Double((i * 29) % 176)
            rect(x, y, 2, 1, tuft); rect(x + 1, y - 1, 1, 1, tuft)
        }
        // Paw Lane runs between the cafés and the projects; two side streets meet it.
        rect(0, 76, 320, 18, "C9B08A"); rect(0, 76, 320, 2, "AE936E"); rect(0, 92, 320, 2, "AE936E")
        for x in stride(from: 4.0, to: 320, by: 14) { rect(x, 84, 7, 1, "E6D6B4") }
        rect(86, 0, 10, 76, "C9B08A"); rect(184, 0, 10, 76, "C9B08A")
        rect(204, 94, 10, 86, "C9B08A")
        text("PAW LANE", 290, 85, size: 5, color: "7A5E44")
    }

    fileprivate func villageCafe(_ f: CGRect, sign: String?, open: Bool) {
        let x = Double(f.minX), y = Double(f.minY)
        rect(x + 2, y + 40, 48, 3, "8B7660")
        if open {
            rect(x, y + 10, 50, 32, "E9D3B0"); rect(x - 2, y + 4, 54, 8, sign.map { $0 } ?? "7F9275")
            rect(x - 2, y + 12, 54, 2, "6E5643")
            for i in 0..<6 { rect(x + Double(i) * 9, y + 14, 5, 3, i % 2 == 0 ? "F4ECDD" : "BC7250") }
            rect(x + 6, y + 22, 12, 10, "F6D27A"); rect(x + 32, y + 22, 12, 10, "F6D27A")
            rect(x + 21, y + 24, 8, 18, "7A4E36"); rect(x + 27, y + 32, 1, 2, "F6D27A")
        } else {
            rect(x, y + 14, 50, 28, "B9A68C"); rect(x - 2, y + 8, 54, 7, "8C7D6E")
            rect(x + 14, y + 20, 22, 12, "F4ECDD"); text("TO LET", x + 25, y + 26, size: 5, color: "7A5E44")
        }
    }

    fileprivate func villageLibrary(_ f: CGRect, restored: Bool) {
        let x = Double(f.minX), y = Double(f.minY)
        let wall = restored ? "D8C3A0" : "B3A794", roof = restored ? "817690" : "8C8378"
        rect(x + 2, y + 46, 60, 3, "8B7660")
        rect(x + 4, y + 16, 56, 32, wall)
        rect(x, y + 8, 64, 9, roof); rect(x + 8, y + 2, 48, 7, roof)
        if restored {
            for i in 0..<8 { rect(x + 2 + Double(i) * 8, y + 10, 4, 1, "6A5F78") }
            for wx in [10.0, 26, 42] { rect(x + wx, y + 22, 10, 12, "F6D27A"); rect(x + wx + 4, y + 22, 1, 12, "9C7F56") }
            rect(x + 27, y + 36, 10, 12, "6B4A35"); rect(x + 18, y + 4, 28, 4, "FFF0D2")
            text("LIBRARY", x + 32, y + 6, size: 4, color: "4F4460")
            rect(x + 52, y + 36, 2, 12, "5D4C3B"); rect(x + 49, y + 33, 8, 4, "F6D27A")
        } else {
            rect(x + 14, y + 8, 6, 4, "5F584F"); rect(x + 38, y + 3, 7, 5, "5F584F")
            for wx in [10.0, 26, 42] {
                rect(x + wx, y + 22, 10, 12, "5F584F")
                rect(x + wx - 1, y + 25, 12, 2, "9A7653"); rect(x + wx - 1, y + 30, 12, 2, "9A7653")
            }
            rect(x + 27, y + 36, 10, 12, "6E6155")
            rect(x + 46, y + 40, 6, 6, "A7A9A6"); rect(x + 53, y + 42, 5, 4, "C6B08B")
        }
    }

    fileprivate func villageGarden(_ f: CGRect, restored: Bool, season: CafeSeason) {
        let x = Double(f.minX), y = Double(f.minY)
        rect(x, y + 8, 70, 44, restored ? "8A6A4C" : "9A8F64")
        for i in stride(from: 0.0, to: 70, by: 6) {
            let broken = !restored && Int(i) % 18 == 0
            rect(x + i, y + (broken ? 12 : 6), 2, broken ? 4 : 8, "E6D6B4")
        }
        rect(x, y + 8, 70, 1, "E6D6B4")
        if restored {
            let bloom = season == .winter ? "F4ECDD" : "E59AB0"
            for row in 0..<3 {
                let by = y + 14 + Double(row) * 12
                rect(x + 6, by, 40, 8, "6B4F38"); rect(x + 6, by, 40, 1, "A07A55")
                for c in stride(from: 8.0, to: 44, by: 5) {
                    rect(x + c, by + 2, 3, 4, season == .winter ? "C9D2CC" : "6F9A4F")
                    if row == 0 { rect(x + c + 1, by + 1, 1, 1, bloom) }
                }
            }
            for s in [52.0, 58, 64] where season != .winter {
                rect(x + s, y + 18, 1, 22, "5F7F3F"); rect(x + s - 2, y + 14, 5, 5, "F0C34A"); rect(x + s - 1, y + 15, 3, 3, "8A5A2C")
            }
            rect(x + 52, y + 40, 8, 8, "4E7690"); rect(x + 52, y + 40, 8, 1, "7AA0B8")
        } else {
            for i in 0..<22 {
                let wx = x + 4 + Double((i * 17) % 60), wy = y + 14 + Double((i * 11) % 34)
                rect(wx, wy, 3, 4, "7D7646"); rect(wx + 1, wy - 2, 1, 2, "958B57")
            }
            rect(x + 50, y + 38, 10, 4, "A7A9A6")
        }
    }

    fileprivate func villagePark(_ f: CGRect, restored: Bool, season: CafeSeason) {
        let x = Double(f.minX), y = Double(f.minY)
        rect(x + 22, y + 18, 50, 28, "5F8EA6"); rect(x + 18, y + 22, 58, 20, "5F8EA6")
        rect(x + 26, y + 22, 14, 2, "8DB8CC")
        // The path ends at the water until the bridge goes in.
        rect(x, y + 30, 18, 6, "D7C49E")
        let leaves = season == .autumn ? "D49B3E" : season == .winter ? "E6ECEC" : "7FA35A"
        rect(x + 6, y + 6, 3, 20, "6B4F38")
        if restored {
            rect(x + 18, y + 28, 58, 10, "A0754E"); rect(x + 18, y + 27, 58, 2, "7A5636")
            for i in stride(from: 20.0, to: 76, by: 6) { rect(x + i, y + 24, 1, 4, "7A5636") }
            rect(x + 76, y + 30, 16, 6, "D7C49E")
            for i in 0..<5 { rect(x - 2 + Double(i) * 3, y + 4 + Double(i % 2), 4, 16, leaves) }
            rect(x + 80, y + 46, 12, 3, "8A5D3B"); rect(x + 81, y + 49, 1, 3, "5D3E2A"); rect(x + 90, y + 49, 1, 3, "5D3E2A")
            for d in 0..<4 { rect(x + 34 + Double(d) * 6, y + 42, 3, 2, "F0D46A") }
            rect(x + 60, y + 50, 14, 8, "C7584A"); rect(x + 60, y + 50, 14, 1, "F4ECDD")
        } else {
            rect(x + 1, y + 6, 10, 4, "8B7B62")
            rect(x + 76, y + 30, 16, 6, "9C8A6A"); rect(x + 80, y + 34, 8, 4, "6E8FA0")
            rect(x + 82, y + 48, 8, 2, "7A6A5B"); rect(x + 84, y + 50, 2, 1, "7A6A5B")
        }
    }

    fileprivate func villageSquare(_ f: CGRect, restored: Bool) {
        let x = Double(f.minX), y = Double(f.minY)
        rect(x, y + 10, 108, 46, restored ? "D9C9A8" : "B9AE98")
        for i in 0..<18 { rect(x + Double((i * 23) % 104), y + 12 + Double((i * 13) % 42), 4, 2, restored ? "C7B48F" : "A69C88") }
        // Bell tower.
        rect(x + 4, y, 18, 48, restored ? "B98B66" : "988675"); rect(x + 2, y - 2, 22, 4, "6E5643")
        rect(x + 9, y + 6, 8, 10, "3E3028")
        if restored { rect(x + 10, y + 8, 6, 6, "E3B44A"); rect(x + 12, y + 14, 2, 2, "B98A2F") }
        // Fountain.
        rect(x + 44, y + 26, 24, 14, "A7A9A6"); rect(x + 46, y + 28, 20, 10, restored ? "6FA6C2" : "8E8A80")
        rect(x + 54, y + 20, 4, 8, "A7A9A6")
        if restored {
            rect(x + 55, y + 16, 2, 4, "A8D2E6"); rect(x + 52, y + 18, 2, 2, "A8D2E6"); rect(x + 58, y + 18, 2, 2, "A8D2E6")
            // Lantern strings and two market stalls.
            for i in 0..<12 { rect(x + 24 + Double(i) * 7, y + 8 + Double(abs(6 - i)) / 2, 3, 3, i % 3 == 0 ? "F6D27A" : i % 3 == 1 ? "E59AB0" : "8FBF9A") }
            for (sx, c) in [(76.0, "C7584A"), (92, "4E7690")] {
                rect(x + sx, y + 30, 14, 4, c); rect(x + sx, y + 34, 14, 1, "F4ECDD")
                rect(x + sx + 1, y + 35, 1, 10, "6E5643"); rect(x + sx + 12, y + 35, 1, 10, "6E5643"); rect(x + sx + 2, y + 40, 10, 4, "C99A5B")
            }
        } else {
            rect(x + 80, y + 36, 12, 8, "8F7E68"); rect(x + 82, y + 34, 8, 2, "766653")
        }
    }
}

/// A small painted vignette for the visit card: the place as it looks today.
struct VillageVignette: View {
    let world: Neighborhood
    let place: VillagePlace
    let season: CafeSeason
    var body: some View {
        Canvas { context, size in
            let frame = VillageMapLayout.frame(place).insetBy(dx: -6, dy: -6)
            let scale = min(size.width / frame.width, size.height / frame.height)
            var c = context
            c.translateBy(x: (size.width - frame.width * scale) / 2, y: (size.height - frame.height * scale) / 2)
            c.scaleBy(x: scale, y: scale)
            c.translateBy(x: -frame.minX, y: -frame.minY)
            c.clip(to: Path(frame))
            let p = PixelPainter(context: c)
            p.villageGround(season)
            switch place {
            case .library: p.villageLibrary(VillageMapLayout.frame(place), restored: world.restoredDay(place) != nil)
            case .garden: p.villageGarden(VillageMapLayout.frame(place), restored: world.restoredDay(place) != nil, season: season)
            case .park: p.villagePark(VillageMapLayout.frame(place), restored: world.restoredDay(place) != nil, season: season)
            case .square: p.villageSquare(VillageMapLayout.frame(place), restored: world.restoredDay(place) != nil)
            }
            if world.visitorWaiting(place) || world.visitorMet(place) && world.visitedToday(place) {
                let f = VillageMapLayout.frame(place)
                p.cat(f.maxX - 22, f.maxY - 22, color: place.story.colour, scale: 0.7)
            }
        }
        .accessibilityHidden(true)
    }
}
