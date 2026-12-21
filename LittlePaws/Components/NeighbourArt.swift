import SwiftUI

struct NeighbourPortrait: View {
    let guest: Neighbour

    var body: some View {
        Canvas { context, size in
            let width = Double(size.width), height = Double(size.height)
            let unit = min(width, height) / 28
            PixelPainter(context: context).neighbour(guest, width / 2, height / 2, scale: unit)
        }.accessibilityHidden(true)
    }
}

extension PixelPainter {
    /// A 28-pixel portrait shared by the scrapbook and the table in the room.
    func neighbour(_ guest: Neighbour, _ x: Double, _ y: Double, scale: Double = 1) {
        if guest == .otters {
            face(guest, x - 6 * scale, y - 2 * scale, scale * 0.72)
            face(guest, x + 6 * scale, y + 2 * scale, scale * 0.72, fig: true)
        } else {
            face(guest, x, y, scale)
        }
    }

    private func face(_ guest: Neighbour, _ x: Double, _ y: Double, _ scale: Double, fig: Bool = false) {
        func r(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ c: String) {
            rect(x + (a - 14) * scale, y + (b - 14) * scale, w * scale, h * scale, c)
        }
        let ink = "49322D", ivory = "FFF1D2", rose = "EA9C83", eye = "35252B"
        let (fur, scarf): (String, String) = switch guest {
        case .hazel: ("CD733D", "537B69")
        case .pippin: ("EBC490", "567C9A")
        case .tansy: ("AD9A89", "9E5467")
        case .basil: ("E8E1CF", "B05A39")
        case .fern: ("F8E2BE", "8B7AA4")
        case .sable: ("D75D32", "385F71")
        case .otters: fig ? ("A86743", "698955") : ("865849", "E09852")
        case .lark: ("DE9D3F", "AF5153")
        }
        switch guest {
        case .hazel:
            // A cinnamon curl and two ear tufts.
            r(19, 5, 7, 18, ink); r(23, 8, 5, 12, ink); r(20, 6, 5, 15, fur)
            r(23, 9, 4, 10, fur); r(22, 7, 2, 2, "F5AF65"); r(25, 10, 1, 6, "F5AF65")
            for a in [5.0, 18] {
                r(a, 4, 5, 8, ink); r(a + 1, 2, 2, 4, ink); r(a + 1, 5, 3, 6, fur)
            }
        case .basil, .otters, .tansy:
            let w = guest == .tansy ? 9.0 : 6.0
            for a in [8 - w / 2, 20 - w / 2] {
                r(a, 5, w, w, ink); r(a + 1, 4, w - 2, 2, ink)
                r(a + 1, 6, w - 2, w - 2, guest == .tansy ? rose : fur)
            }
        case .sable:
            for a in [4.0, 17] {
                r(a, 3, 7, 10, ink); r(a + 1, 1, 3, 4, ink)
                r(a + 1, 5, 5, 6, fur); r(a + 2, 6, 3, 4, rose)
            }
        case .pippin:
            r(2, 7, 24, 12, ink); r(5, 4, 18, 16, ink)
            for a in stride(from: 3.0, through: 22, by: 4) {
                let b = 2 + abs(13 - a) / 3
                r(a, b.rounded(), 3, 6, ink); r(a + 1, b.rounded() + 1, 1, 3, "AB7457")
            }
        case .fern:
            for a in [7.0, 16] {
                r(a, 2, 5, 11, ink); r(a + 1, 0, 3, 4, ink)
                r(a + 1, 2, 3, 10, fur); r(a + 2, 3, 1, 7, rose)
            }
        case .lark:
            r(10, 4, 6, 6, ink); r(8, 3, 4, 3, ink); r(12, 5, 2, 4, fur)
        }
        r(6, 17, 16, 8, ink); r(8, 24, 12, 3, ink)
        r(7, 20, 14, 4, scarf); r(9, 23, 10, 3, scarf)
        r(9, 22, 10, 1, ivory); r(11, 23, 3, 3, rose)
        r(6, 9, 16, 12, ink); r(4, 12, 20, 7, ink); r(9, 8, 10, 3, ink)
        r(7, 10, 14, 10, fur); r(5, 13, 18, 5, fur); r(10, 9, 8, 2, fur)
        if guest == .basil {
            for a in [7.0, 16] {
                r(a, 11, 5, 7, "49424A"); r(a + (a == 7 ? 2 : 0), 10, 3, 3, "49424A")
                r(a + 1, 13, 3, 3, ivory)
            }
        }
        if guest == .sable || guest == .pippin {
            r(5, 16, 5, 2, ivory); r(18, 16, 5, 2, ivory)
            r(7, 17, 14, 2, ivory)
        }
        for a in [9.0, 17] {
            r(a, 13, 2, 3, eye); r(a, 13, 1, 1, "FFFFFF")
            r(a + (a == 9 ? -2 : 1), 16, 3, 1, rose)
        }
        r(10, 17, 8, 3, ivory); r(12, 16, 4, 2, guest == .fern || guest == .tansy ? rose : ink)
        r(13, 18, 2, 1, ink)
        switch guest {
        case .lark:
            r(11, 16, 6, 2, "B6512C"); r(12, 18, 4, 1, "E88137")
            r(21, 12, 2, 13, ink); r(19, 19, 6, 6, ink); r(20, 20, 4, 4, "AD522B")
            r(22, 13, 1, 10, "EDB361")
        case .tansy:
            r(18, 7, 5, 3, ivory); r(19, 6, 3, 5, ivory); r(20, 8, 2, 2, "EEA642")
        case .basil:
            r(12, 21, 7, 4, ivory); r(18, 22, 3, 2, ivory); r(13, 21, 5, 1, "865837")
        case .sable:
            r(18, 6, 6, 2, ink); r(11, 5, 12, 3, "3B5265"); r(8, 8, 16, 1, "344657")
        case .otters:
            r(8, 18, 3, 1, ink); r(17, 18, 3, 1, ink)
        case .hazel, .pippin, .fern: break
        }
    }
}

extension PixelPainter {
    func visit(_ guest: Neighbour, at point: CGPoint, page: FriendshipPage, day: Int, front: Bool) {
        let x = point.x, y = point.y - (front ? 18 : 0)
        let birthday = guest.birthday(on: day) != nil
        neighbour(guest, x, y - 10, scale: 0.93)
        // Keep signs clear of the walking cats at the back and the dock at the front.
        let label = y + (front ? -30 : 3)
        rect(x - 20, label, 40, 10, "61402D")
        rect(x - 19, label + 1, 38, 8, birthday ? "FBC16E" : "FFF2CC")
        text(guest.name, x, label + 5, size: 6.4)
        if birthday {
            rect(x - 18, y - 1, 8, 2, "FFF1D2")
            rect(x - 15, y - 7, 2, 6, "F79087")
            rect(x - 16, y - 10, 4, 3, "FFAB3D")
            rect(x - 15, y - 11, 2, 3, "FFE189")
        }
        if page.lastRecipe == "cake" {
            rect(x + 7, y - 1, 12, 2, "FFF1D2")
            rect(x + 9, y - 6, 8, 5, "F3B966")
            rect(x + 9, y - 4, 8, 1, "D6654D")
            rect(x + 9, y - 7, 8, 2, "FFF1D2")
            rect(x + 12, y - 9, 3, 3, "CF5140")
        } else if page.inProgress {
            // Friends return with the project you helped them start.
            switch guest {
            case .tansy:
                rect(x + 14, y - 8, 2, 9, "789046")
                rect(x + 12, y - 10, 6, 4, "FFA150")
                rect(x + 14, y - 9, 2, 2, "FFF1D2")
            case .lark, .otters:
                text("♫", x + 14, y - 8, size: 10, color: "FFE2A6")
            default:
                rect(x + 8, y - 5, 11, 7, "FFF1D2")
                rect(x + 9, y - 4, 7, 1, "9C6C53")
                rect(x + 9, y - 2, 4, 1, "9C6C53")
                rect(x + 15, y - 2, 3, 3, "D27651")
            }
        }
    }
}
