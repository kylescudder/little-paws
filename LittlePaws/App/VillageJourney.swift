#if DEBUG
extension GameStore {
    /// Used only with the UI test save. `-village-fixture` gives the purse and goodwill to
    /// restore the library by hand; `-village-visitor` restores and visits it through the
    /// real actions, then plays ordinary days until the rare visitor arrives.
    func prepareVillageJourney(arguments: [String]) {
        let visitor = arguments.contains("-village-visitor")
        guard visitor || arguments.contains("-village-fixture") else { return }
        neighborhood.firstDayGuide = nil
        neighborhood.coins = 3000
        game.reputation = max(game.reputation, 60)
        if visitor {
            manage { $0.restore(.library) }
            manage { $0.visitLandmark(.library) }
            for _ in 0..<VillagePlace.library.story.journey {
                game.stock = GameState().stock.map {
                    var fresh = $0
                    fresh.expires += game.day
                    return fresh
                }
                open()
                neighborhood.advance(GameState.dayLength)
                nextDay()
            }
            paused = false
        }
        save()
    }
}
#endif
