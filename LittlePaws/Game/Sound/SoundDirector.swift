import AVFoundation
import OSLog
import SwiftUI
import UIKit

/// Owns every sound the game makes. Looping beds fade between scenes; one-shots pass
/// through a gate so they never pile up. The session is `.ambient`: it follows the
/// silent switch, mixes with other apps and stops when the game leaves the screen.
///
/// Future hooks: read it with `@Environment(SoundDirector.self)` and call `play(_:)`
/// for an animation moment (a cat stretching on a cushion), or list a furniture id in
/// `SoundFurniture` so a placed piece (a fireplace, a record player) is heard in the room.
@MainActor @Observable final class SoundDirector {
    let settings: SoundSettings
    /// The layers currently audible, for "In the room now" and UI journeys.
    private(set) var audible: [SoundClip] = []
    /// One-shots heard since launch. Read by UI journeys and debug builds only.
    private(set) var effectsPlayed = 0

    @ObservationIgnored private var beds: [SoundClip: AVAudioPlayer] = [:]
    @ObservationIgnored private var volumes: [SoundClip: Float] = [:]
    @ObservationIgnored private var voices: [AVAudioPlayer] = []
    @ObservationIgnored private var data: [SoundClip: Data] = [:]
    @ObservationIgnored private var clock = SoundCueClock()
    @ObservationIgnored private var gate = SoundCueGate()
    @ObservationIgnored private var scene: SoundScene?
    @ObservationIgnored private var foreground = true
    @ObservationIgnored private var interrupted = false
    @ObservationIgnored private var sessionActive = false
    @ObservationIgnored private var musicRestUntil = Date.distantPast
    @ObservationIgnored private var nextIdleCat = Date().addingTimeInterval(45)
    @ObservationIgnored private var fadingSince: [SoundClip: Date] = [:]
    @ObservationIgnored private var musicEnd: MusicEnd?
    @ObservationIgnored private var observers: [NSObjectProtocol] = []
    @ObservationIgnored private var random = SystemRandomNumberGenerator()
    @ObservationIgnored private let enabled: Bool
    /// Activation and deactivation wait for the audio server, so they run in order off the main thread.
    private static let session = DispatchQueue(label: "uk.co.kylescudder.littlepaws.audio-session", qos: .userInitiated)
    private let logger = Logger(subsystem: "uk.co.kylescudder.littlepaws", category: "Sound")

    init(settings: SoundSettings = SoundSettings()) {
        self.settings = settings
        // The unit-test host stays silent. UI journeys stay silent too unless they test the
        // sound itself: every effect starts a player on the main thread, and on a simulator
        // without audio hardware those calls can stall the app for minutes.
        var enabled = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-ui-testing") && !arguments.contains("-ui-test-sound") { enabled = false }
        #endif
        self.enabled = enabled
        guard enabled else { return }
        do { try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default) }
        catch { logger.error("Audio session category failed: \(error.localizedDescription)") }
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] note in
            let began = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.began.rawValue
            MainActor.assumeIsolated { self?.interruption(began: began) }
        })
        observers.append(center.addObserver(forName: AVAudioSession.silenceSecondaryAudioHintNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.mix() }
        })
        observers.append(center.addObserver(forName: AVAudioSession.mediaServicesWereResetNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuild() }
        })
        observers.append(center.addObserver(forName: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.mix() }
        })
    }

    /// Called a few times a second with the room being shown, or nil when nothing should sound.
    func update(scene: SoundScene?, day: Int = 0, batches: [ServiceBatch] = [], serviceTime: Double = 0) {
        self.scene = scene
        var cues: [SoundClip] = []
        if let scene {
            cues = clock.advance(scene: scene, day: day, batches: batches, time: serviceTime)
            if case .cafe = scene.place, scene.phase == .preparation, Date() >= nextIdleCat {
                // While the player prepares, a cat is heard once in a while.
                cues.append(Bool.random(using: &random) ? .purr : .meow)
                nextIdleCat = Date().addingTimeInterval(.random(in: 50...110, using: &random))
            }
        }
        mix()
        for clip in cues { play(clip) }
    }

    /// Plays one effect now, at the player's effects level, unless it was heard a moment ago.
    func play(_ clip: SoundClip) {
        voices.removeAll { !$0.isPlaying }
        guard enabled, foreground, !interrupted, scene != nil, clip.bus == .effects,
              settings.levels.effects > 0,
              gate.admit(clip, at: ProcessInfo.processInfo.systemUptime, voices: voices.count),
              activate(), let player = makePlayer(clip) else { return }
        player.volume = SoundMix.effect(clip) * SoundMix.gain(settings.levels.effects) * .random(in: 0.78...1, using: &random)
        player.pan = .random(in: -0.35...0.35, using: &random)
        player.enableRate = true
        player.rate = .random(in: 0.95...1.05, using: &random)
        guard player.play() else { return }
        voices.append(player)
        effectsPlayed += 1
    }

    /// The app left the screen: stop everything at once and let other audio have the device.
    func suspend() {
        foreground = false
        for player in beds.values { player.pause() }
        for player in voices { player.stop() }
        voices.removeAll()
        volumes.removeAll()
        setAudible([])
        deactivate()
    }

    func resume() {
        foreground = true
        mix()
    }

    /// Applies the current targets with gentle fades. Safe to call at any time.
    func mix() {
        guard enabled else { return }
        let otherAudio = AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        let targets = foreground && !interrupted
            ? SoundMix.targets(scene, levels: settings.levels, otherAudio: otherAudio, voiceOver: UIAccessibility.isVoiceOverRunning)
            : [:]
        if !targets.isEmpty && !activate() { return }
        for clip in Set(targets.keys).union(beds.keys) {
            let target = targets[clip] ?? 0
            guard let player = target > 0 ? bed(clip) : beds[clip] else { continue }
            if target > 0 {
                fadingSince[clip] = nil
                if !player.isPlaying {
                    if clip == .score {
                        // The tune rests between plays instead of looping straight back.
                        if player.currentTime == 0 && Date() < musicRestUntil { continue }
                    }
                    player.volume = 0
                    volumes[clip] = 0
                    player.play()
                }
                if volumes[clip] != target {
                    // Quick for slider moves, slow for scene changes.
                    let fade = abs((volumes[clip] ?? 0) - target) < 0.15 ? 0.4 : 2.5
                    player.setVolume(target, fadeDuration: fade)
                    volumes[clip] = target
                }
            } else if player.isPlaying {
                if volumes[clip] != 0 {
                    player.setVolume(0, fadeDuration: 2.5)
                    volumes[clip] = 0
                    fadingSince[clip] = Date()
                } else if let since = fadingSince[clip], Date().timeIntervalSince(since) > 2.6 {
                    player.pause()
                    fadingSince[clip] = nil
                }
            }
        }
        setAudible(targets.keys.sorted { $0.rawValue < $1.rawValue }.filter { beds[$0]?.isPlaying == true })
        if targets.isEmpty && voices.allSatisfy({ !$0.isPlaying }) && beds.values.allSatisfy({ !$0.isPlaying }) { deactivate() }
    }
    private func setAudible(_ clips: [SoundClip]) { if audible != clips { audible = clips } }

    private func bed(_ clip: SoundClip) -> AVAudioPlayer? {
        if let player = beds[clip] { return player }
        guard let player = makePlayer(clip) else { return nil }
        if clip == .score {
            player.numberOfLoops = 0
            if musicEnd == nil {
                musicEnd = MusicEnd { [weak self] in
                    guard let self else { return }
                    self.musicRestUntil = Date().addingTimeInterval(.random(in: 35...90, using: &self.random))
                    self.volumes[.score] = nil
                }
            }
            player.delegate = musicEnd
        } else {
            player.numberOfLoops = -1
            // Start each loop somewhere different so two visits never sound identical.
            player.currentTime = .random(in: 0..<max(1, player.duration - 1), using: &random)
        }
        beds[clip] = player
        return player
    }

    private func makePlayer(_ clip: SoundClip) -> AVAudioPlayer? {
        do {
            if data[clip] == nil, let url = Bundle.main.url(forResource: clip.rawValue, withExtension: "caf") {
                data[clip] = try Data(contentsOf: url, options: .mappedIfSafe)
            }
            guard let bytes = data[clip] else { return nil }
            let player = try AVAudioPlayer(data: bytes)
            player.prepareToPlay()
            return player
        } catch {
            logger.error("Could not load \(clip.rawValue): \(error.localizedDescription)")
            return nil
        }
    }

    private func activate() -> Bool {
        guard !sessionActive else { return true }
        sessionActive = true
        // Off the main thread: activation waits for the audio server. Ambient players
        // that start first are mixed in as soon as it completes.
        let logger = logger
        Self.session.async {
            do { try AVAudioSession.sharedInstance().setActive(true) }
            catch { logger.error("Audio session activation failed: \(error.localizedDescription)") }
        }
        return true
    }

    private func deactivate() {
        guard sessionActive else { return }
        sessionActive = false
        // Off the main thread: deactivation waits for the audio server.
        Self.session.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func interruption(began: Bool) {
        interrupted = began
        if began {
            // The system has already paused our players; forget their volumes so they fade back in.
            volumes.removeAll()
            sessionActive = false
            setAudible([])
        } else {
            mix()
        }
    }

    private func rebuild() {
        beds.removeAll()
        voices.removeAll()
        volumes.removeAll()
        sessionActive = false
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        mix()
    }
}

/// AVAudioPlayer reports the end of the tune through an Objective-C delegate.
private final class MusicEnd: NSObject, AVAudioPlayerDelegate, @unchecked Sendable {
    private let ended: @MainActor () -> Void
    init(_ ended: @escaping @MainActor () -> Void) { self.ended = ended }
    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let ended = ended
        Task { @MainActor in ended() }
    }
}
