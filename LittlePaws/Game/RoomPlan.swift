import SwiftUI

/// A top-down plan of the whole street lot. The café shows its back wall, kitchen, aisles, door
/// and a dot for every placed piece. Every 2×2 square that touches the café can be bought; tapping
/// one previews it.
struct RoomPlan: View {
    var game: GameState
    var selected: RoomPlot?
    var choose: (RoomPlot) -> Void
    private let minColumn = CafeRoom.lotX.lowerBound * RoomPlot.size
    private let minRow = CafeRoom.lotY.lowerBound * RoomPlot.size
    private let lotColumns = CafeRoom.lotX.count * RoomPlot.size
    private let lotRows = CafeRoom.lotY.count * RoomPlot.size
    private var tile: CGFloat { min(14, floor(260 / CGFloat(lotColumns))) }
    private var size: CGSize { CGSize(width: CGFloat(lotColumns) * tile, height: CGFloat(lotRows) * tile) }

    var body: some View {
        let buyable = game.buyablePlots
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(context, buyable: Set(buyable)) }
                .frame(width: size.width, height: size.height)
                .accessibilityElement()
                .accessibilityLabel("Café plan: \(game.plots.count) squares, \(game.furniture.count) pieces placed, \(buyable.count) squares to buy")
                .accessibilityIdentifier("roomPlan")
            ForEach(buyable, id: \.self) { plot in
                let frame = rect(plot)
                Button { choose(plot) } label: { Color.clear.contentShape(Rectangle()) }
                    .buttonStyle(.plain)
                    .frame(width: frame.width, height: frame.height)
                    .offset(x: frame.minX, y: frame.minY)
                    .accessibilityLabel("New square \(CafeRoom.describe(plot))")
                    .accessibilityValue(selected == plot ? "Selected" : "Not selected")
                    .accessibilityIdentifier("plot\(plot.x)_\(plot.y)")
            }
        }
        .frame(width: size.width, height: size.height)
        .frame(maxWidth: .infinity)
    }

    private func rect(column: Int, row: Int) -> CGRect {
        CGRect(x: CGFloat(column - minColumn) * tile, y: CGFloat(row - minRow) * tile, width: tile, height: tile)
    }
    private func rect(_ plot: RoomPlot) -> CGRect {
        rect(column: plot.columns.lowerBound, row: plot.rows.lowerBound).union(rect(column: plot.columns.upperBound, row: plot.rows.upperBound))
    }

    private func draw(_ context: GraphicsContext, buyable: Set<RoomPlot>) {
        let owned = game.plots
        // The street: faint squares where the café could one day reach.
        for plot in CafeRoom.lot where !owned.contains(plot) && !buyable.contains(plot) {
            let frame = rect(plot).insetBy(dx: 1.5, dy: 1.5)
            context.stroke(Path(roundedRect: frame, cornerRadius: 2), with: .color(Color.ink.opacity(0.08)), lineWidth: 1)
            if CafeRoom.reserved[plot] != nil {
                var hatch = Path()
                for i in stride(from: 0, to: frame.width * 2, by: 5) {
                    hatch.move(to: CGPoint(x: frame.minX + max(0, i - frame.height), y: frame.minY + min(i, frame.height)))
                    hatch.addLine(to: CGPoint(x: frame.minX + min(i, frame.width), y: frame.minY + max(0, i - frame.width)))
                }
                context.stroke(hatch, with: .color(Color.ink.opacity(0.14)), lineWidth: 0.75)
            }
        }
        for plot in owned {
            for column in plot.columns {
                for row in plot.rows {
                    let color: String
                    if CafeRoom.original.contains(plot), column < 2, row < 2, row >= 0 { color = "8C9A79" }
                    else if game.isWallTile(column: column, row: row) { color = "B9895E" }
                    else if game.isWalkway(row) { color = "EFE2C2" }
                    else { color = (row + column) % 2 == 0 ? "D9B887" : "D2AF7D" }
                    context.fill(Path(rect(column: column, row: row)), with: .color(Color(hex: color)))
                    context.stroke(Path(rect(column: column, row: row)), with: .color(Color.ink.opacity(0.1)), lineWidth: 0.5)
                }
            }
        }
        // The outline follows the room, edge by edge.
        var outline = Path()
        for plot in owned {
            let frame = rect(plot)
            if !owned.contains(.init(x: plot.x, y: plot.y - 1)) { outline.move(to: CGPoint(x: frame.minX, y: frame.minY)); outline.addLine(to: CGPoint(x: frame.maxX, y: frame.minY)) }
            if !owned.contains(.init(x: plot.x, y: plot.y + 1)) { outline.move(to: CGPoint(x: frame.minX, y: frame.maxY)); outline.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY)) }
            if !owned.contains(.init(x: plot.x - 1, y: plot.y)) { outline.move(to: CGPoint(x: frame.minX, y: frame.minY)); outline.addLine(to: CGPoint(x: frame.minX, y: frame.maxY)) }
            if !owned.contains(.init(x: plot.x + 1, y: plot.y)) { outline.move(to: CGPoint(x: frame.maxX, y: frame.minY)); outline.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY)) }
        }
        context.stroke(outline, with: .color(Color(hex: "67432E")), style: StrokeStyle(lineWidth: 2, lineCap: .square))
        for piece in game.furniture where piece.furnitureID != "garden-table" {
            let wallPiece = game.isWallTile(column: piece.column, row: piece.row)
            let inset = rect(column: piece.column, row: piece.row).insetBy(dx: tile * 0.22, dy: tile * 0.22)
            context.fill(Path(roundedRect: inset, cornerRadius: wallPiece ? 1 : tile * 0.2), with: .color(Color(hex: wallPiece ? "6B4A35" : "5F7353")))
        }
        // The front door, in the original front wall.
        let door = rect(column: 7, row: CafeLayout.doorRow)
        context.fill(Path(CGRect(x: door.minX + tile * 0.1, y: door.maxY - 2, width: tile * 1.8, height: 4)), with: .color(Color(hex: "C4AE84")))

        for plot in buyable {
            let frame = rect(plot).insetBy(dx: 1, dy: 1)
            let chosen = selected == plot
            context.fill(Path(roundedRect: frame, cornerRadius: 2), with: .color(chosen ? Color.moss.opacity(0.7) : Color(hex: "EEE3C8")))
            context.stroke(Path(roundedRect: frame.insetBy(dx: 0.75, dy: 0.75), cornerRadius: 2), with: .color(chosen ? Color.moss : Color.ink.opacity(0.35)),
                           style: StrokeStyle(lineWidth: 1.5, dash: chosen ? [] : [3, 2]))
            let plus = Text(Image(systemName: chosen ? "checkmark" : "plus")).font(.system(size: max(8, tile * 0.75), weight: .bold))
                .foregroundStyle(chosen ? Color.paper : Color.ink.opacity(0.5))
            context.draw(plus, at: CGPoint(x: frame.midX, y: frame.midY))
        }
    }
}
