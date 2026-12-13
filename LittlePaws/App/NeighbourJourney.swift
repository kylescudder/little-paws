#if DEBUG
extension GameStore {
    /// Used only with the UI test save. Both scenes run ordinary service days
    /// so portraits, orders, keepsakes and history come from the simulation.
    func prepareNeighbourJourney(arguments: [String]) {
        let keepsake = arguments.contains("-neighbour-keepsake")
        guard keepsake || arguments.contains("-neighbour-visit") else { return }
        for day in 1...(keepsake ? 5 : 3) {
            if day == 4 { manage { $0.answer(.hazel, with: .second) } }
            open()
            neighborhood.advance(GameState.dayLength)
            nextDay()
            game.stock = GameState().stock.map {
                var fresh = $0
                fresh.expires += game.day
                return fresh
            }
        }
        open()
        neighborhood.advance(keepsake ? 80 : 100)
        paused = true
        save()
    }
}
#endif
