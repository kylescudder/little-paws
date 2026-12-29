import SwiftUI

/// Recipe illustrations on a 20 × 18 pixel grid, painted in code like the rest of the café.
/// The same painter draws the recipe book plates and new dishes on service trays.
extension PixelPainter {
    func dish(_ recipe: Recipe, x: Double, y: Double, unit: Double = 1, locked: Bool = false) {
        let outline = "6A4535", plate = "F6E9CF", rim = "D8C29B", cream = "FFF6E4"
        let tint = recipe.tint, light = Self.mix(tint, "FFFFFF", 0.4), dark = Self.mix(tint, "3B2418", 0.45)
        func r(_ a: Double, _ b: Double, _ w: Double, _ h: Double, _ color: String) {
            rect(x + a * unit, y + b * unit, w * unit, h * unit, locked ? Self.silhouette(color) : color)
        }
        func saucer() { r(1, 15, 18, 2, outline); r(2, 15, 16, 1, plate); r(3, 17, 14, 1, rim) }
        switch recipe.shape {
        case .mug:
            saucer()
            r(4, 6, 11, 10, outline); r(5, 7, 9, 8, cream); r(5, 10, 9, 2, tint)
            r(5, 7, 9, 2, dark); r(6, 7, 4, 1, light)
            r(15, 8, 3, 1, outline); r(17, 8, 1, 5, outline); r(15, 12, 3, 1, outline)
            r(6, 12, 1, 2, "FFFFFF")
            if !locked { r(7, 2, 1, 2, "C9B59A"); r(8, 0, 1, 2, "C9B59A"); r(11, 1, 1, 3, "C9B59A") }
        case .glass:
            r(5, 17, 10, 1, outline)
            r(5, 3, 10, 14, outline); r(6, 4, 8, 12, "EAF4F2"); r(6, 7, 8, 9, tint)
            r(6, 7, 8, 1, light); r(7, 9, 2, 2, "FFFFFF"); r(10, 11, 2, 2, "F2FBFA")
            r(6, 4, 1, 12, "FFFFFF")
            r(11, 0, 1, 7, "D25258"); r(11, 0, 3, 1, "D25258")
            if recipe.chapter == .tea || recipe.chapter == .seasonal { r(12, 4, 3, 2, "6E9A4B") }
        case .roll:
            saucer()
            r(4, 7, 12, 8, outline); r(3, 9, 14, 6, outline)
            r(5, 8, 10, 7, tint); r(4, 10, 12, 4, tint); r(6, 8, 4, 1, light); r(5, 9, 2, 1, light)
            r(7, 11, 5, 1, dark); r(11, 10, 1, 2, dark); r(7, 10, 1, 1, dark)
        case .slice:
            saucer()
            r(3, 6, 14, 9, outline); r(4, 7, 12, 8, "FFF0CC")
            r(4, 7, 12, 2, tint); r(4, 11, 12, 1, tint); r(5, 7, 3, 1, light)
            r(8, 3, 4, 4, outline); r(9, 4, 2, 2, dark); r(10, 2, 2, 1, "789452")
        case .cookie:
            saucer()
            r(4, 9, 12, 6, outline); r(3, 10, 14, 4, outline)
            r(5, 10, 10, 4, tint); r(4, 11, 12, 2, tint); r(6, 10, 3, 1, light)
            r(6, 12, 2, 1, dark); r(10, 11, 2, 1, dark); r(13, 12, 1, 1, dark); r(9, 13, 1, 1, dark)
        case .tart:
            saucer()
            r(2, 9, 16, 6, outline); r(3, 10, 14, 4, "D9A15B")
            r(4, 10, 12, 2, tint); r(4, 10, 3, 1, light)
            for dx in stride(from: 3.0, through: 15.0, by: 3.0) { r(dx, 9, 1, 1, "F3C77F") }
            r(6, 11, 2, 1, dark); r(10, 10, 2, 1, light); r(13, 11, 1, 1, dark)
        case .toast:
            saucer()
            r(4, 4, 12, 11, outline); r(3, 6, 14, 9, outline)
            r(4, 7, 12, 8, "E9B26A"); r(5, 5, 10, 10, "E9B26A"); r(6, 7, 8, 7, "FFE6AE")
            r(6, 8, 8, 4, tint); r(7, 8, 3, 1, light); r(11, 10, 2, 1, dark)
        case .gingerbread:
            saucer()
            r(6, 1, 2, 3, outline); r(12, 1, 2, 3, outline)
            r(5, 3, 10, 7, outline); r(4, 9, 12, 6, outline)
            r(6, 4, 8, 5, tint); r(5, 10, 10, 4, tint); r(7, 2, 1, 2, tint); r(12, 2, 1, 2, tint)
            r(7, 5, 1, 1, "FFFFFF"); r(12, 5, 1, 1, "FFFFFF"); r(9, 7, 2, 1, "FFFFFF")
            r(3, 6, 3, 1, "FFFFFF"); r(14, 6, 3, 1, "FFFFFF"); r(9, 11, 2, 1, "FFFFFF")
        }
    }

    /// A small new dish for a service tray, about the size of the original six.
    func trayDish(_ recipe: Recipe, x: Double, y: Double) {
        dish(recipe, x: x - 5, y: y - 9, unit: 0.5)
    }

    /// Recipes added after the original six, which have their own hand-drawn tray art.
    static func newDish(_ id: String?) -> Recipe? {
        id.flatMap(Recipe.find).flatMap { $0.firstDay > 1 ? $0 : nil }
    }
    static func silhouette(_ color: String) -> String {
        color == "6A4535" ? "B9A27E" : "DCCBA8"
    }
    static func mix(_ a: String, _ b: String, _ amount: Double) -> String {
        let x = UInt64(a, radix: 16) ?? 0, y = UInt64(b, radix: 16) ?? 0
        let channels = [16, 8, 0].map { shift -> Int in
            let first = Double((x >> UInt64(shift)) & 255), second = Double((y >> UInt64(shift)) & 255)
            return Int((first + (second - first) * amount).rounded())
        }
        return String(format: "%02X%02X%02X", channels[0], channels[1], channels[2])
    }
}

/// A recipe book plate. Undiscovered recipes show as a soft pencil silhouette.
struct DishPortrait: View {
    let recipe: Recipe
    var locked = false
    var body: some View {
        Canvas { context, size in
            let width = Double(size.width), height = Double(size.height)
            let unit = floor(min(width / 20, height / 18) * 2) / 2
            let painter = PixelPainter(context: context)
            painter.dish(recipe, x: (width - 20 * unit) / 2, y: (height - 18 * unit) / 2, unit: unit, locked: locked)
        }
        .accessibilityHidden(true)
    }
}
