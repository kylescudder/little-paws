// Offline instrument and foley workshop. Run from the repository root on macOS:
// swiftc -O Scripts/RenderSound.swift -o .artifacts/render-sound && .artifacts/render-sound
// Deterministic: a fixed seed renders the same clips every time. No recordings or samples are used.
import AVFoundation

let rate = 24_000.0
let tau = 2 * Double.pi
var seed: UInt64 = 197
func random(_ a: Double = -1, _ b: Double = 1) -> Double {
    seed = seed &* 6364136223846793005 &+ 1
    return a + (b - a) * Double(seed >> 32) / 4294967296
}

var samples = [Double]()
func start(_ seconds: Double) {
    samples = .init(repeating: 0, count: Int(seconds * rate / 64) * 64)
}

func add(_ at: Double, _ duration: Double, _ wave: (Double) -> Double) {
    let offset = Int(at * rate)
    for i in 0..<Int(duration * rate) where samples.indices.contains(offset + i) {
        samples[offset + i] += wave(Double(i) / rate)
    }
}

func room() {
    for (delay, amount) in [(701, 0.22), (1097, 0.18), (1637, -0.16), (2063, 0.13), (3989, 0.11)] {
        for i in delay..<samples.count { samples[i] += samples[i - delay] * amount }
    }
}

// Peaks below are relative; everything is lifted together so the busiest
// moment at full volume still peaks around -4 dBFS (SoundTests checks the mix).
let loudness = 2.5

/// Looping beds crossfade their last half second into their start, so the seam is inaudible.
func save(_ name: String, _ peak: Double = 0.21, loop: Bool = false) throws {
    if loop {
        let overlap = Int(rate / 2) / 64 * 64 // whole IMA4 packets, so nothing is padded
        let tail = Array(samples.suffix(overlap))
        samples.removeLast(overlap)
        for i in 0..<overlap {
            let x = Double(i) / Double(overlap)
            samples[i] = samples[i] * sin(x * .pi / 2) + tail[i] * cos(x * .pi / 2)
        }
    }
    let url = URL(fileURLWithPath: "LittlePaws/Resources/Sound/\(name).caf")
    let file = try AVAudioFile(forWriting: url, settings: [
        AVFormatIDKey: kAudioFormatAppleIMA4, AVSampleRateKey: rate, AVNumberOfChannelsKey: 1
    ])
    let size = AVAudioFrameCount(samples.count)
    let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: size)!
    buffer.frameLength = size
    let scale = peak * loudness / samples.map(abs).max()!
    for i in samples.indices {
        let edge = loop ? 240 : Double(min(i, samples.count - i - 1))
        buffer.floatChannelData![0][i] = Float(samples[i] * scale * min(1, edge / 240))
    }
    try file.write(from: buffer)
}

// "Window Seat" in D major. Felt hammers and fingerpicked nylon strings
// trade the tune, with a second, slower pass in G and a quiet coda.
func note(_ midi: Int, at: Double, nylon: Bool, gain: Double) {
    let f = 440 * pow(2, Double(midi - 69) / 12)
    let length = nylon ? 2.5 : 4.2
    let weights = nylon ? [1, 0.52, 0.14, 0.22, 0.10, 0.04] : [1, 0.3, 0.16, 0.06, 0.07, 0.025]
    let strike = at + random(-0.018, 0.018)
    for (h, weight) in weights.enumerated() {
        let n = Double(h + 1)
        let omega = tau * f * n * (1 + (nylon ? 0.00002 : 0.00013) * n * n)
        let decay = (nylon ? 2.6 : 1.35) * (1 + Double(h) * 0.46)
        let amplitude = gain * weight * random(0.89, 1.06)
        add(strike, length / sqrt(n)) { t in
            let envelope = min(1, t * (nylon ? 250 : 85)) * exp(-decay * t)
            let string = sin(omega * t) + (nylon ? 0 : 0.38 * sin(omega * 1.0018 * t))
            return amplitude * envelope * string
        }
    }
}

let voicings = [
    [38, 57, 61, 66], [37, 52, 57, 64], [35, 54, 57, 62], [33, 52, 57, 61],
    [43, 54, 59, 62], [42, 50, 57, 62], [40, 55, 59, 64], [33, 52, 59, 62]
]
let changes = [0,1,2,3,4,5,6,7, 0,1,2,3,4,6,7,0, 4,5,6,2,4,5,6,7, 2,3,4,5,6,7,0,0]
// Eighth-note positions. Zero leaves space for the answering instrument.
let tune = [
    [66,0,69,0,73,0,71,69], [64,0,0,0,0,0,61,0], [62,0,66,69,0,0,0,0], [0,0,64,0,61,0,0,0],
    [59,0,62,0,66,0,69,0], [66,0,0,0,62,0,0,0], [64,0,67,0,71,69,67,0], [64,0,0,0,0,0,0,0],
    [71,0,0,69,0,66,0,0], [69,0,0,0,0,0,62,0], [67,0,0,66,64,0,59,0], [62,0,0,0,0,0,0,0],
    [59,0,62,0,69,0,71,0], [69,0,66,0,62,0,0,0], [59,0,64,0,67,0,66,0], [64,0,61,0,0,0,0,0]
]
start(241)
for bar in 0..<64 {
    let guitar = bar >= 32
    let step = guitar ? 0.47 : 0.43
    let time = 0.4 + (guitar ? 119 : 0) + Double(bar % 32) * step * 8
    let chord = voicings[changes[bar % 32]]
    let transpose = guitar ? 5 : 0
    let quiet = bar % 32 >= 30
    let pattern = guitar ? [0, 2, 1, 3, 2] : [0, 1, 3, 2, 1]
    for (i, voice) in pattern.enumerated() where !quiet || i < 2 {
        let position = [0, 1, 3, 4, 6][i]
        note(chord[voice] + transpose, at: time + step * Double(position),
             nylon: !guitar, gain: i == 0 ? 0.50 : 0.23)
    }
    var phrase = tune[(bar % 8) + (bar % 32 >= 16 ? 8 : 0)]
    if bar % 32 == 15 || bar % 32 == 30 { phrase = [62] }
    if bar % 32 == 31 { phrase = [] }
    if bar % 8 == 7 && bar % 32 != 15 { phrase = [64,0,0,0,61,0] }
    for (i, pitch) in phrase.enumerated() where pitch > 0 {
        let octave = bar % 16 >= 8 && bar % 3 == 0 ? 12 : 0
        note(pitch + transpose + octave, at: time + step * Double(i) + 0.035,
             nylon: guitar, gain: i == 0 ? 0.86 : 0.65)
    }
}
room()
try save("score", 0.29)

// Moving air and window glass. Two low passes give the noise a soft band.
func air(_ seconds: Double, _ high: Double, _ low: Double) {
    start(seconds)
    var a = 0.0, b = 0.0
    add(0, seconds) { t in
        a += high * (random() - a)
        b += low * (a - b)
        return (a - b) * (0.83 + 0.15 * sin(t * 0.62) + 0.09 * sin(t * 1.64))
    }
}
air(29, 0.04, 0.008)
try save("breeze", 0.095, loop: true)

air(37, 0.41, 0.075)
for _ in 0..<1250 {
    let hz = random(480, 2400), gain = random(0.12, 0.75)
    add(random(0, 37), 0.09) { t in
        let drop = sin(tau * hz * t * (1 + 3 * t))
        return gain * (drop + 0.6 * random()) * exp(-t * 95)
    }
}
try save("rain", 0.14, loop: true)

air(31, 0.09, 0.006)
for _ in 0..<380 {
    let gain = random(0.3, 1.6), decay = random(80, 480)
    add(random(0, 31), 0.06) { t in random() * gain * exp(-t * decay) }
}
try save("fire", 0.13, loop: true)

for evening in [false, true] {
    air(evening ? 43 : 47, 0.055, 0.009)
    for time in [1.5, 5.1, 11, 12.8, 19, 26, 28.7, 36, 40] {
        let f = evening ? random(2900, 3300) : random(1600, 2500)
        for n in 0..<(evening ? 9 : Int(random(2, 6))) {
            let length = evening ? 0.047 : random(0.09, 0.22)
            let offset = Double(n) * (evening ? 0.12 : 0.25)
            let slide = evening ? 0.0 : random(-0.19, 0.23)
            let gain = evening ? 0.12 : random(0.27, 0.55)
            add(time + offset, length) { t in
                let x = t / length
                let phase = tau * f * t * (1 + x * slide) + 1.5 * sin(t * 62)
                return gain * sin(.pi * x) * sin(phase)
            }
        }
    }
    room()
    try save(evening ? "evening" : "morning", 0.10, loop: true)
}

// Indistinct overlapping vowel sounds with changing formants. No speech samples.
start(41)
for pitch in [104.0, 130, 162, 180, 206, 240] {
    var at = random(0, 1)
    while at < 41 {
        let length = random(0.13, 0.36), f = pitch * random(0.87, 1.13)
        let vowel = random(320, 760), slope = random(-0.15, 0.12)
        let gain = random(0.4, 1.1)
        for h in 1...9 {
            let hz = f * Double(h)
            let weight = gain * (exp(-pow((hz - vowel) / 180, 2)) + 0.6 / Double(h))
            add(at, length) { t in
                let x = t / length
                return weight * sin(.pi * x) * sin(tau * hz * t * (1 + slope * x))
            }
        }
        at += length + (random() < 0.5 ? 0 : random(0.18, 0.68))
    }
}
room()
try save("chatter", 0.115, loop: true)

func strike(_ at: Double, _ hz: Double, _ decay: Double, _ gain: Double) {
    for ratio in [1.0, 1.013, 2.57, 3.82] {
        add(at, 1.5) { t in
            let ring = sin(tau * hz * ratio * t)
            return gain * ring * min(1, t * 900) * exp(-decay * t * ratio) / ratio
        }
    }
}
start(2.1)
strike(0.02, 989, 3.5, 0.9)
strike(0.21, 1318, 3.9, 0.53)
room()
try save("bell", 0.16)
start(1.1)
strike(0.02, 1250, 13, 1)
strike(0.12, 1497, 18, 0.46)
strike(0.39, 810, 26, 0.68)
room()
try save("cups")
start(1)
for t in [0.02, 0.08, 0.17, 0.39, 0.44] {
    strike(t, random(1730, 2450), random(17, 38), random(0.35, 0.8))
}
room()
try save("cutlery", 0.175)

air(1.85, 0.86, 0.48)
for i in samples.indices {
    let t = Double(i) / rate
    let valve = min(1, t * 7) * min(1, (1.85 - t) * 2.4)
    samples[i] = valve * (samples[i] + 0.08 * sin(tau * t * (690 + 45 * t)))
}
room()
try save("steam", 0.145)

start(3.6)
var rumble = 0.0
add(0, 3.6) { t in
    rumble += 0.13 * (random() - rumble)
    let pulse = pow(0.5 + 0.5 * cos(tau * 25 * t + sin(t * 6)), 3)
    let breath = sin(.pi * t / 3.6) * (0.64 + 0.35 * sin(t * 5))
    return breath * (0.23 + pulse) * (rumble + 0.21 * sin(tau * 105 * t))
}
try save("purr")
start(1.25)
var phase = 0.0
add(0, 1) { t in
    let mouth = sin(.pi * pow(t, 0.72))
    phase += tau / rate * (355 + 192 * mouth - 91 * t + 6 * sin(t * 33))
    let vowel = sin(phase) + mouth * 0.58 * sin(2 * phase) + 0.23 * sin(3 * phase)
    return mouth * (vowel + 0.09 * random() + (1 - mouth) * 0.6 * sin(4 * phase))
}
room()
try save("meow", 0.13)
