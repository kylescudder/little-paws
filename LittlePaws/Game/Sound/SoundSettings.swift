import Foundation
import Observation

struct SoundLevels: Equatable, Sendable {
    var music: Float = 0.65
    var ambience: Float = 0.7
    var effects: Float = 0.7

    subscript(bus: SoundBus) -> Float {
        get {
            switch bus { case .music: music; case .ambience: ambience; case .effects: effects }
        }
        set {
            let value = min(1, max(0, newValue))
            switch bus { case .music: music = value; case .ambience: ambience = value; case .effects: effects = value }
        }
    }
}

/// The player's mix. Kept in UserDefaults, apart from café saves, so progress and
/// customisation files are never touched and older saves need no migration.
@MainActor @Observable final class SoundSettings {
    private let defaults: UserDefaults
    private let key: String
    var levels: SoundLevels {
        didSet {
            defaults.set(Dictionary(uniqueKeysWithValues: SoundBus.allCases.map { ($0.rawValue, levels[$0]) }), forKey: key)
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        var key = "cafeSound"
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-ui-testing") {
            key += ".ui-tests"
            if arguments.contains("-reset-ui-test-save") { defaults.removeObject(forKey: key) }
        }
        #endif
        self.key = key
        var mix = SoundLevels()
        if let saved = defaults.dictionary(forKey: key) {
            for bus in SoundBus.allCases {
                if let value = (saved[bus.rawValue] as? NSNumber)?.floatValue, (0...1).contains(value) { mix[bus] = value }
            }
        }
        levels = mix
    }
}
