import SwiftUI

/// The sign and counter stay centred on a 288 × 150 grid. The awning, walls and
/// counter extend past its edges to fill both wide phones and taller iPads.
struct Storefront: View {
    let unit: CGFloat

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2 - 75 * unit)
            context.scaleBy(x: unit, y: unit)
            let painter = PixelPainter(context: context)
            painter.shopWindow()
            painter.awning()
            painter.shopSign()
            painter.countertop()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Little Paws")
        .accessibilityAddTraits(.isHeader)
    }
}

private extension PixelPainter {
    func shopWindow() {
        rect(-240, 0, 480, 112, "526D61")
        for x in stride(from: -231.0, through: 231, by: 14) {
            rect(x, 0, 1, 112, "3E564E")
            rect(x+1, 0, 1, 112, "617C67")
        }
        for side in [-1.0, 1.0] {
            let post = side * 56
            rect(post-5, 0, 10, 112, "553428")
            rect(post-3, 0, 6, 112, "9F5937")
            rect(post-3, 0, 1, 112, "CE8651")
            let x = side < 0 ? -240.0 : 61.0
            rect(x, 0, 179, 112, "8F503A")
            for y in [22.0, 64.0] {
                for i in 0..<8 {
                    rect(x, y+Double(i*5), 179, 5, mix("834332", "ECB163", Double(i)/7))
                }
                rect(x, y+37, 179, 2, "FAC27D")
                rect(x, y+39, 179, 3, "75402C")
            }
            // Tea tins and jars of beans on the high shelf.
            for i in 0..<8 {
                let jar = (121 + Double(i*14)) * side
                let h = [13.0, 16, 12, 14][i%4]
                let c = ["E9B46B", "8EAC89", "D4845E", "F7D995"][i%4]
                rect(jar-5, 59-h, 10, h, "854732")
                rect(jar-4, 59-h, 8, h-1, c)
                rect(jar-5, 58-h, 10, 2, "673A2C")
                rect(jar-3, 60-h, 1, h-5, tone(c, 0.4))
                rect(jar-2, 51, 5, 4, "FFE4A5")
            }
            let lamp = side * 92
            for radius in stride(from: 23.0, through: 8, by: -3) {
                ellipse(lamp, 43, radius, radius-4, mix("FFDD80", "BE733E", (radius-8)/17))
            }
            rect(lamp-1, 0, 2, 32, "4E3127")
            rect(lamp-4, 30, 8, 5, "663928")
            ellipse(lamp, 43, 5, 6, "FFFAC7")
            for i in 0..<5 {
                let width = Double(6+i*2)
                rect(lamp-width, 33+Double(i*2), width*2, 3, "643529")
                rect(lamp-width+2, 34+Double(i*2), width*2-4, 2, "CC5D39")
                rect(lamp-width+3, 34+Double(i*2), 4, 2, "F08D4A")
            }
            rect(lamp-13, 43, 26, 2, "FFBD53")
            rect(lamp-10, 44, 20, 1, "FFEF95")
        }
    }

    func awning() {
        for i in -12...12 {
            let x = Double(i*20-10)
            let stripe = i.isMultiple(of: 2)
            rect(x, -80, 20, 98, "743D2D")
            rect(x+2, 17, 16, 4, "743D2D")
            rect(x+5, 20, 10, 2, "743D2D")
            rect(x, -80, 20, 93, stripe ? "D96A4F" : "FFE5B5")
            rect(x, 8, 20, 2, stripe ? "F28A5B" : "FFF2CB")
            let hem = stripe ? "B84A38" : "EAB781"
            rect(x, 11, 20, 5, hem)
            rect(x+2, 16, 16, 2, hem)
            rect(x+5, 18, 10, 2, hem)
        }
    }

    func shopSign() {
        for x in [-47.0, 47.0] {
            rect(x-2, 10, 4, 22, "583225")
            rect(x-1, 10, 2, 20, "CE9552")
            for y in [12.0, 18, 24] { rect(x-1, y, 2, 2, "FFE09A") }
        }
        // Stepped edges, a dark wood lip and a pale inset face.
        func board(_ half: Double, _ y: Double, _ h: Double, _ color: String) {
            rect(-half, y+4, 2*half, h-8, color)
            rect(2-half, y+2, 2*half-4, h-4, color)
            rect(4-half, y, 2*half-8, h, color)
        }
        board(77, 25, 41, "492A24")
        board(75, 27, 37, "985132")
        board(75, 27, 34, "E8A557")
        board(73, 29, 31, "A76036")
        board(72, 30, 29, "FFE5AC")
        rect(-68, 30, 136, 2, "FFF3CE")
        for x in [-67.0, 67.0] {
            for y in [35.0, 53] {
                rect(x-1, y, 3, 3, "AA673C")
                rect(x-1, y, 2, 1, "E9A957")
            }
        }
        // Hand-lettered "Little Paws". Each # is two pixels wide.
        let lettering = [
            "##.....##...........##..........#####.....................",
            "##.........##...##..##..........##..##....................",
            "##.....##.####.####.##..###.....##..##..###..##...##..####",
            "##.....##..##...##..##.##.##....#####.....##.##...##.##...",
            "##.....##..##...##..##.#####....##......####.##.#.##..###.",
            "##.....##..##...##..##.##.......##.....##.##.#######....##",
            "######.##...##...##.##..####....##......####..##.##..####."
        ]
        for (row, line) in lettering.enumerated() {
            for (col, pixel) in line.enumerated() where pixel == "#" {
                let x = Double(col*2-58), y = Double(row*2+37)
                rect(x, y+2, 2, 2, "EDAF69")
                rect(x, y, 2, 2, "572D25")
            }
        }
    }

    func countertop() {
        let ollie = CatStaff.candidates[0], freddie = CatStaff.candidates[1]
        cat(-121, 68, color: ollie.color, accessory: "Bandana", scale: 2, appearance: ollie.appearance)
        cat(69, 68, color: freddie.color, accessory: "Bow", scale: 2, appearance: freddie.appearance)
        for x in [-69.0, 69.0] {
            rect(x-4, 73, 9, 3, "FF9879")
            rect(x-3, 71, 3, 3, "FF9879")
            rect(x+1, 71, 3, 3, "FF9879")
            rect(x-2, 76, 5, 2, "FF9879")
            rect(x, 78, 1, 1, "FF9879")
            rect(x-2, 72, 1, 1, "FFE5AA")
        }

        rect(-240, 111, 480, 140, "643827")
        for x in stride(from: -240.0, to: 240, by: 24) {
            rect(x, 137, 23, 112, "A55B39")
            rect(x+1, 137, 2, 112, "BC7041")
            rect(x, 138, 23, 4, "82422C")
        }
        rect(-240, 113, 480, 16, "EAA361")
        rect(-240, 113, 480, 2, "FFD38A")
        rect(-240, 121, 480, 1, "CC7B43")
        rect(-240, 129, 480, 2, "FFD486")
        rect(-240, 131, 480, 5, "AC542E")
        for x in stride(from: -240.0, to: 240, by: 32) { grain(x, 114, width: 32, height: 14, color: "EAA361") }

        for x in [-103.0, -87, 87, 103] {
            let coat = x < 0 ? ollie : freddie
            guard let appearance = coat.appearance else { continue }
            ellipse(x, 113, 6, 4, appearance.shadow)
            ellipse(x, 112, 5, 3, coat.color)
            rect(x-3, 110, 5, 1, appearance.highlight)
        }
        let plant = Furniture.find("plant-large")
        furniture(plant, look: .init(style: "monstera", palette: "terracotta"), -134, 105)
        furniture(plant, look: .init(style: "wildflowers", palette: "basket"), 134, 105)

        // A cup of coffee and a slice of strawberry sponge.
        for x in [-61.0, 61.0] {
            ellipse(x, 122, 14, 4, "AF603E")
            ellipse(x, 120, 13, 4, "FFF0CA")
            ellipse(x, 120, 10, 2, "E2B684")
        }
        rect(-74, 108, 8, 9, "FFF1D3")
        rect(-72, 110, 5, 5, "986043")
        rect(-69, 106, 16, 12, "FFE1AA")
        rect(-67, 111, 12, 9, "FFF1D3")
        ellipse(-61, 106, 8, 3, "FFF6D3")
        ellipse(-61, 106, 6, 2, "743C2A")
        for x in [-64.0, -59] {
            rect(x, 97, 1, 4, "FFEAD1")
            rect(x+1, 94, 1, 3, "FFEAD1")
        }
        rect(52, 109, 18, 11, "CC673A")
        rect(53, 110, 16, 9, "F7B957")
        rect(53, 113, 16, 3, "FFF3C9")
        rect(52, 106, 18, 4, "FFF3C9")
        ellipse(61, 104, 4, 4, "D54E39")
        rect(59, 102, 2, 2, "FFB380")
        rect(59, 99, 5, 2, "78944E")
    }
}
