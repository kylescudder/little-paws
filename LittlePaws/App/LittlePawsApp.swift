import SwiftUI

@main struct LittlePawsApp: App {
    @State private var store: GameStore
    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") {
            let url = URL.documentsDirectory.appending(path: "ui-test-cafe.json")
            if ProcessInfo.processInfo.arguments.contains("-reset-ui-test-save") { SaveLibrary(original: url).clearFixtures() }
            let store = GameStore(saveURL: url)
            if ProcessInfo.processInfo.arguments.contains("-expansion-fixture") {
                store.neighborhood.coins = 3000
                store.game.reputation = 80
                store.save()
            }
            if ProcessInfo.processInfo.arguments.contains("-recipe-book-fixture") {
                RecipeBookFixture.apply(to: store)
            }
            if ProcessInfo.processInfo.arguments.contains("-staff-unlock-fixture") {
                store.game.reputation = 12
                store.save()
            }
            for (season,month) in [("spring",4),("summer",7),("autumn",10),("winter",1)] {
                if ProcessInfo.processInfo.arguments.contains("-season-\(season)") {
                    store.sceneryDateOverride = Calendar.current.date(from:DateComponents(year:2026,month:month,day:15))
                }
            }
            for kind in WeatherKind.allCases where ProcessInfo.processInfo.arguments.contains("-weather-\(kind.rawValue)") {
                store.neighborhood.weather = CafeWeather(kind:kind,daysRemaining:2,seed:31)
            }
            if ProcessInfo.processInfo.arguments.contains("-weather-evening") {
                store.game.phase = .service
                store.game.tick = 240
                store.neighborhood.locations[0].operating = true
                store.paused = true
            }
            if ProcessInfo.processInfo.arguments.contains("-activity-afternoon") { store.activityAfternoon() }
            store.prepareNeighbourJourney(arguments: ProcessInfo.processInfo.arguments)
            store.prepareVillageJourney(arguments: ProcessInfo.processInfo.arguments)
            if ProcessInfo.processInfo.arguments.contains("-reading-nook-fixture") {
                // Two comfy chairs beside the starting lamp, one far from any light.
                store.game.furniture += [
                    .init(furnitureID: "armchair", column: 7, row: 2, look: .init(style: "velvet", palette: "rose")),
                    .init(furnitureID: "wicker-chair", column: 9, row: 3, look: .init(style: "bucket", palette: "natural")),
                    .init(furnitureID: "mushroom-chair", column: 0, row: 3, look: .init(style: "spotted", palette: "toadstool"))
                ]
                store.save()
            }
            if ProcessInfo.processInfo.arguments.contains("-takeaway-bakery-fixture") {
                // Every seat stored and only buns on the menu, so pastries go out in paper bags.
                for piece in store.game.furniture where [.tables, .chairs].contains(piece.item.category) {
                    store.game.storeFurniture(piece.id)
                }
                for index in store.game.menu.indices { store.game.menu[index].enabled = store.game.menu[index].id == "bun" }
                store.save()
            }
            for name in DecorShowcase.rooms.keys where ProcessInfo.processInfo.arguments.contains("-decor-room-\(name)") {
                DecorShowcase.apply(name, to: store)
            }
            if ProcessInfo.processInfo.arguments.contains("-reading-afternoon") {
                store.game.phase = .service
                store.game.tick = 200
                store.game.report.served = 12
                store.neighborhood.locations[0].operating = true
                store.paused = true
            }
            if ProcessInfo.processInfo.arguments.contains("-closing-time") {
                // A few seconds before close, running, so the day memory is taken on screen.
                store.game.phase = .service
                store.game.tick = GameState.dayLength - 6
                store.neighborhood.locations[0].operating = true
                store.paused = false
            }
            store.reduceMotionForTesting = ProcessInfo.processInfo.arguments.contains("-reduce-motion-fixture")
            if ProcessInfo.processInfo.arguments.contains("-slow-service-clock") { store.secondsPerServiceTick = 4 }
            if ProcessInfo.processInfo.arguments.contains("-weather-review") { store.game.phase = .review }
            _store = State(initialValue: store)
        } else { _store = State(initialValue: GameStore()) }
        #else
        _store = State(initialValue: GameStore())
        #endif
    }
    var body: some Scene {
        WindowGroup {
            RootView(store: store).preferredColorScheme(.light).statusBarHidden()

        }
    }
}
