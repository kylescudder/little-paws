import SwiftUI

@main struct LittlePawsApp: App {
    @State private var store: GameStore
    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-ui-testing") {
            let url = URL.documentsDirectory.appending(path: "ui-test-cafe.json")
            if ProcessInfo.processInfo.arguments.contains("-reset-ui-test-save") { try? FileManager.default.removeItem(at: url) }
            let store = GameStore(saveURL: url)
            if ProcessInfo.processInfo.arguments.contains("-expansion-fixture") {
                store.neighborhood.coins = 3000
                store.game.reputation = 80
                store.save()
            }
            if ProcessInfo.processInfo.arguments.contains("-staff-unlock-fixture") {
                store.game.reputation = 12
                store.save()
            }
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
