import Foundation

/// Turns settled service batches into one-shot effects as the service clock passes them,
/// in step with ServiceFrame: the guest comes through the door, the order is made, then served.
/// The clock is the same interpolated service time the scene draws, so pausing stops cues,
/// speed changes compress them, and nothing is heard for sales that were never drawn.
struct SoundCueClock: Sendable {
    private var place: SoundScene.Place?
    private var day: Int?
    private var time: Double?

    /// When each effect falls, relative to its batch tick.
    static func moments(for batch: ServiceBatch) -> [(offset: Double, clip: SoundClip)] {
        guard batch.served > 0 else { return [] }
        if batch.pastry { return [(0.15, .bell), (5.2, .cutlery)] }
        return [(0.15, .bell), (0.9, .steam), (5.1, .cups)]
    }

    /// Cats are heard now and then while they serve: a purr while grooming, a meow less often.
    static func catMoments(from start: Double, to end: Double) -> [SoundClip] {
        var clips: [SoundClip] = []
        if floor(end / 47) > floor(start / 47) { clips.append(.purr) }
        if floor((end + 20) / 89) > floor((start + 20) / 89) { clips.append(.meow) }
        return clips
    }

    mutating func advance(scene: SoundScene, day: Int, batches: [ServiceBatch], time now: Double) -> [SoundClip] {
        defer { place = scene.place; self.day = day; time = now }
        guard let last = time, place == scene.place, self.day == day,
              scene.serving, !scene.paused,
              // A jump (a relaunch or a long stall) replays nothing at once.
              now > last, now - last < 6 else { return [] }
        var clips: [SoundClip] = []
        for batch in batches {
            for moment in Self.moments(for: batch) {
                let at = Double(batch.tick) + moment.offset
                if at > last && at <= now { clips.append(moment.clip) }
            }
        }
        // Activity guests (a pianist, a reader of the noticeboard) ring the bell on the way in.
        if scene.arrivals.contains(where: { $0 > last && $0 <= now }) { clips.append(.bell) }
        return clips + Self.catMoments(from: last, to: now)
    }
}

/// Real-time limits on one-shots: each effect has a minimum gap, and only a few can overlap.
struct SoundCueGate: Sendable {
    private var lastPlayed: [SoundClip: Double] = [:]

    mutating func admit(_ clip: SoundClip, at seconds: Double, voices: Int) -> Bool {
        guard clip.bus == .effects, voices < SoundMix.maximumVoices else { return false }
        if let last = lastPlayed[clip], seconds - last < SoundMix.spacing(clip) { return false }
        lastPlayed[clip] = seconds
        return true
    }
}
