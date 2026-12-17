import AVFoundation
import XCTest
@testable import AppUnderTest

final class SoundTests: XCTestCase {
    @MainActor func testMixPersistsIndependentlyOfCafeProgress() throws {
        let domain = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        let settings = SoundSettings(defaults: defaults)
        let initialEffects = settings.levels.effects
        settings.levels.music = 0
        settings.levels.ambience = 0.25
        let restored = SoundSettings(defaults: defaults)
        XCTAssertEqual(restored.levels.music, 0)
        XCTAssertEqual(restored.levels.ambience, 0.25)
        XCTAssertEqual(restored.levels.effects, initialEffects)
        XCTAssertGreaterThan(initialEffects, 0)
    }

    @MainActor func testDamagedSoundPreferencesFallBackToDefaults() throws {
        let domain = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: domain))
        defer { defaults.removePersistentDomain(forName: domain) }
        defaults.set(["music": 7, "ambience": "loud", "effects": 0.3], forKey: "cafeSound")
        let settings = SoundSettings(defaults: defaults)
        XCTAssertEqual(settings.levels.music, SoundLevels().music)
        XCTAssertEqual(settings.levels.ambience, SoundLevels().ambience)
        XCTAssertEqual(settings.levels.effects, 0.3, accuracy: 0.0001)
    }

    func testSoundSettingsNeverTouchTheCafeSave() throws {
        // Sound preferences are not part of Neighborhood, so existing saves decode unchanged.
        let world = Neighborhood()
        let json = String(decoding: try JSONEncoder().encode(world), as: UTF8.self)
        XCTAssertFalse(json.contains("music"))
        XCTAssertFalse(json.contains("cafeSound"))
    }

    func testRoomTracksWeatherGuestsClosingAndPause() {
        var world = Neighborhood()
        func beds(_ weather: WeatherKind, paused: Bool = false) -> [SoundClip: Float] {
            SoundScene(location: world.locations[0], weather: weather, paused: paused).beds
        }
        XCTAssertNotNil(beds(.clear)[.morning])
        XCTAssertNotNil(beds(.clear)[.score])
        XCTAssertNil(beds(.clear)[.rain])
        XCTAssertNotNil(beds(.rain)[.rain])
        XCTAssertNil(beds(.rain)[.morning])
        XCTAssertNotNil(beds(.snow)[.fire])
        XCTAssertNil(beds(.clear)[.fire])
        XCTAssertNil(world.openDay())
        XCTAssertNil(beds(.clear)[.chatter])
        world.advance(8)
        XCTAssertGreaterThan(world.locations[0].state.report.served, 0)
        XCTAssertNotNil(beds(.clear)[.chatter])
        // Paused service keeps the tune and the weather, quietly, and drops the voices.
        let paused = beds(.rain, paused: true)
        XCTAssertNil(paused[.chatter])
        XCTAssertLessThan(paused[.rain]!, beds(.rain)[.rain]!)
        XCTAssertLessThan(paused[.score]!, beds(.rain)[.score]!)
        world.advance(GameState.dayLength)
        XCTAssertEqual(world.phase, .review)
        XCTAssertNil(beds(.clear)[.chatter])
        XCTAssertNil(beds(.clear)[.morning])
        XCTAssertNotNil(beds(.clear)[.evening])
        XCTAssertNotNil(beds(.rain)[.fire], "Rainy evenings light the stove")
    }

    func testClosedCafeIsQuietWhileTheNeighbourhoodServes() throws {
        var world = Neighborhood()
        world.coins = 4000
        world.locations[0].state.reputation = 80
        XCTAssertNil(world.expand("bookshop"))
        XCTAssertNil(world.openDay())
        world.locations[1].operating = false
        world.advance(20)
        let bookshop = SoundScene(location: world.locations[1], weather: .clear, paused: false)
        XCTAssertFalse(bookshop.serving)
        XCTAssertNil(bookshop.beds[.chatter])
        let home = SoundScene(location: world.locations[0], weather: .clear, paused: false)
        XCTAssertNotNil(home.beds[.chatter])
        XCTAssertNotEqual(home.place, bookshop.place)
    }

    func testFireplaceCracklesAndThePianistBringsTheTuneForward() {
        var world = Neighborhood()
        let plain = SoundScene(location: world.locations[0], weather: .clear, paused: false).beds
        // The same arrangement FurnitureActivityTests uses for a lone piano, plus a hearth.
        world.locations[0].state.furniture = [.init(furnitureID: "piano", column: 1, row: 3), .init(furnitureID: "fireplace", column: 3, row: 2)]
        let furnished = SoundScene(location: world.locations[0], weather: .clear, paused: false)
        XCTAssertNil(plain[.fire])
        XCTAssertNotNil(furnished.beds[.fire], "a placed fireplace crackles")
        XCTAssertFalse(furnished.liveMusic, "no pianist before opening")
        XCTAssertNil(world.openDay())
        let opening = SoundScene(location: world.locations[0], weather: .clear, paused: false)
        let pianist = try? XCTUnwrap(opening.arrivals.first)
        XCTAssertEqual(pianist ?? 0, Double(FurnitureActivity.Kind.piano.arrival) + 0.15, accuracy: 0.01)
        world.advance(FurnitureActivity.Kind.piano.arrival + 1)
        let recital = SoundScene(location: world.locations[0], weather: .clear, paused: false)
        XCTAssertTrue(recital.liveMusic)
        XCTAssertGreaterThan(recital.beds[.score]!, plain[.score]!)
        XCTAssertTrue(recital.arrivals.isEmpty == false)
        // The pianist's arrival rings the bell as the service clock passes it.
        var clock = SoundCueClock()
        let arrival = Double(FurnitureActivity.Kind.piano.arrival)
        _ = clock.advance(scene: opening, day: 1, batches: [], time: arrival - 0.5)
        XCTAssertTrue(clock.advance(scene: opening, day: 1, batches: [], time: arrival + 0.5).contains(.bell))
    }

    func testPlayerLevelsOtherAudioAndVoiceOverShapeTheMix() {
        let scene = SoundScene(location: Neighborhood().locations[0], weather: .rain, paused: false)
        var levels = SoundLevels()
        let normal = SoundMix.targets(scene, levels: levels, otherAudio: false, voiceOver: false)
        XCTAssertNotNil(normal[.score])
        XCTAssertNotNil(normal[.rain])
        XCTAssertNil(SoundMix.targets(scene, levels: levels, otherAudio: true, voiceOver: false)[.score])
        XCTAssertNotNil(SoundMix.targets(scene, levels: levels, otherAudio: true, voiceOver: false)[.rain])
        XCTAssertLessThan(SoundMix.targets(scene, levels: levels, otherAudio: false, voiceOver: true)[.score]!, normal[.score]!)
        levels.music = 0
        levels.ambience = 0
        XCTAssertTrue(SoundMix.targets(scene, levels: levels, otherAudio: false, voiceOver: false).isEmpty)
        XCTAssertTrue(SoundMix.targets(nil, levels: SoundLevels(), otherAudio: false, voiceOver: false).isEmpty)
        // Effects never appear as beds; only the gate plays them.
        XCTAssertTrue(normal.keys.allSatisfy { $0.bus != .effects })
    }

    func testCuesFollowServiceClockAndNeverBurstAfterAJump() {
        var world = Neighborhood()
        XCTAssertNil(world.openDay())
        var clock = SoundCueClock()
        func scene(paused: Bool = false) -> SoundScene {
            SoundScene(location: world.locations[0], weather: .clear, paused: paused)
        }
        var heard: [SoundClip] = []
        var time = 0.0
        // The first look at a room seeds the clock and plays nothing.
        XCTAssertTrue(clock.advance(scene: scene(), day: 1, batches: [], time: time).isEmpty)
        for _ in 0..<40 {
            world.advance(1)
            for _ in 0..<4 {
                time += 0.25
                heard += clock.advance(scene: scene(), day: 1, batches: world.locations[0].state.serviceBatches ?? [], time: time)
            }
        }
        XCTAssertTrue(heard.contains(.bell), "\(heard)")
        XCTAssertTrue(heard.contains(.steam) || heard.contains(.cutlery), "\(heard)")
        XCTAssertTrue(heard.contains(.cups) || heard.contains(.cutlery), "\(heard)")
        XCTAssertTrue(heard.allSatisfy { $0.bus == .effects })

        // Paused: nothing, however long the player waits.
        world.advance(8)
        XCTAssertTrue(clock.advance(scene: scene(paused: true), day: 1, batches: world.locations[0].state.serviceBatches ?? [], time: time + 8).isEmpty)
        // A relaunch jumps the clock; batches already settled are not replayed at once.
        time += 40
        XCTAssertTrue(clock.advance(scene: scene(), day: 1, batches: world.locations[0].state.serviceBatches ?? [], time: time).isEmpty)
        // Visiting another café reseeds rather than replaying its orders.
        var other = world.locations[0]
        other.id = "garden"
        let elsewhere = SoundScene(location: other, weather: .clear, paused: false)
        XCTAssertTrue(clock.advance(scene: elsewhere, day: 1, batches: other.state.serviceBatches ?? [], time: time + 0.25).isEmpty)
    }

    func testGateSpacesRepeatsAndCapsOverlap() {
        var gate = SoundCueGate()
        XCTAssertTrue(gate.admit(.bell, at: 10, voices: 0))
        XCTAssertFalse(gate.admit(.bell, at: 11, voices: 0), "a second bell a moment later")
        XCTAssertTrue(gate.admit(.bell, at: 10 + SoundMix.spacing(.bell), voices: 0))
        XCTAssertFalse(gate.admit(.cups, at: 20, voices: SoundMix.maximumVoices))
        XCTAssertTrue(gate.admit(.cups, at: 20, voices: SoundMix.maximumVoices - 1))
        XCTAssertFalse(gate.admit(.score, at: 30, voices: 0), "beds are not one-shots")
        // At 4× service a guest arrives every few real seconds; the purr still waits its turn.
        XCTAssertTrue(gate.admit(.purr, at: 0, voices: 0))
        XCTAssertFalse(gate.admit(.purr, at: 10, voices: 0))
    }

    func testEveryClipDecodesWithHeadroomAndAudibleSignal() throws {
        for clip in SoundClip.allCases {
            let samples = try decode(clip)
            let peak = samples.map(abs).max() ?? 0
            let rms = sqrt(samples.reduce(0) { $0 + Double($1 * $1) } / Double(samples.count))
            print("Decoded \(clip.rawValue) \(String(format: "%.1f", Double(samples.count) / 24_000))s peak \(peak) RMS \(rms)")
            XCTAssertGreaterThan(rms, 0.004, clip.rawValue)
            XCTAssertLessThan(peak, 0.8, clip.rawValue)
            XCTAssertGreaterThan(peak, 0.2, "\(clip.rawValue) is loud enough for a phone speaker")
            let url = try XCTUnwrap(Bundle.main.url(forResource: clip.rawValue, withExtension: "caf"))
            XCTAssertTrue(try AVAudioPlayer(contentsOf: url).prepareToPlay(), clip.rawValue)
        }
    }

    func testLoopingBedsHaveNoClickAtTheSeam() throws {
        for clip in SoundClip.allCases where clip.bus == .ambience {
            let samples = try decode(clip)
            // The tail is crossfaded into the head: the jump at the seam is no bigger
            // than steps that already happen inside the clip, so looping never pops.
            let steps = zip(samples, samples.dropFirst()).map { abs($1 - $0) }.sorted()
            let ordinary = steps[Int(Double(steps.count) * 0.999)]
            XCTAssertLessThanOrEqual(abs(samples.first! - samples.last!), ordinary, clip.rawValue)
            XCTAssertGreaterThan(Double(samples.count) / 24_000, 20, "\(clip.rawValue) is long enough not to sound repetitive")
        }
    }

    /// Renders the busiest scene (rainy evening service, record player, fire, every effect at once)
    /// at the default and loudest settings, and checks nothing clips and the music sits above the room.
    func testBusiestMixStaysClearOfClipping() throws {
        var location = Neighborhood().locations[0]
        location.operating = true
        location.state.phase = .service
        location.state.tick = 250
        location.state.serviceBatches = [.init(tick: 248, recipeID: "latte", served: 6, missed: 0)]
        location.state.furniture.append(.init(furnitureID: "fireplace", column: 0, row: 2))
        let scene = SoundScene(location: location, weather: .rain, paused: false)
        for levels in [SoundLevels(), SoundLevels(music: 1, ambience: 1, effects: 1)] {
            let targets = SoundMix.targets(scene, levels: levels, otherAudio: false, voiceOver: false)
            let length = 24_000 * 3
            var bus = [Float](repeating: 0, count: length)
            var music = 0.0, room = 0.0
            for (clip, gain) in targets {
                let samples = try decode(clip)
                for i in 0..<length { bus[i] += samples[(i + 24_000 * 9) % samples.count] * gain }
                let rms = sqrt(samples.reduce(0) { $0 + Double($1 * $1) } / Double(samples.count)) * Double(gain)
                if clip == .score { music = rms } else { room += rms * rms }
            }
            let effects = SoundClip.allCases.filter { $0.bus == .effects }
                .sorted { SoundMix.effect($0) > SoundMix.effect($1) }.prefix(SoundMix.maximumVoices)
            for clip in effects {
                let samples = try decode(clip)
                let gain = SoundMix.effect(clip) * SoundMix.gain(levels.effects)
                for i in 0..<min(length, samples.count) { bus[i] += samples[i] * gain }
            }
            let peak = bus.map(abs).max() ?? 0
            room = room.squareRoot()
            print("Mix \(levels): peak \(peak), music RMS \(music), room RMS \(room)")
            XCTAssertLessThan(peak, 0.9, "the busiest moment still has headroom")
            XCTAssertGreaterThan(peak, 0.2, "the default mix is audible on a phone speaker")
            XCTAssertGreaterThan(music, room * 0.6, "the tune is not buried under the rain and chatter")
            XCTAssertLessThan(music, room * 4, "the room is not drowned by the tune")
        }
    }

    private func decode(_ clip: SoundClip) throws -> [Float] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: clip.rawValue, withExtension: "caf"), clip.rawValue)
        let file = try AVAudioFile(forReading: url)
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
        try file.read(into: buffer)
        let channel = try XCTUnwrap(buffer.floatChannelData?[0])
        return Array(UnsafeBufferPointer(start: channel, count: Int(buffer.frameLength)))
    }
}
