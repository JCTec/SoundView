import Foundation

/// Synthesized stems for the preview library (`-previewLibrary`), so previews,
/// screenshots and UI tests run the real decode → peak tiers → draw pipeline
/// instead of showing loading placeholders forever.
///
/// Tones and seeded noise only, no music. Mono 8 kHz keeps a 4-minute stem
/// under 8 MB; files are cached under Caches and rebuilt when missing.
enum PreviewStemSynth {
    static let sampleRate: Double = 8_000
    private static let beat: Double = 0.5 // 120 BPM

    /// One WAV per stem of `song`, rendering any that aren't cached yet.
    static func stemURLs(for song: SongPackage) throws -> [(id: String, url: URL)] {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let folder = caches.appendingPathComponent("PreviewStems/\(song.id)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return try song.stems.map { stem in
            let url = folder.appendingPathComponent("\(stem.id)-v1.wav")
            if !FileManager.default.fileExists(atPath: url.path) {
                let staging = folder.appendingPathComponent("\(UUID().uuidString).wav")
                try AudioFileIO.writeWAV(pcm: render(voice: stem.index, duration: song.duration), to: staging)
                try FileManager.default.moveItem(at: staging, to: url)
            }
            return (stem.id, url)
        }
    }

    /// A recognizable envelope per lane: 0 phrases, 1 hits, 2 pulses, 3 strums, 4 swells.
    static func render(voice: Int, duration: TimeInterval) -> AudioFileIO.PCMBuffer {
        let frames = Int(duration * sampleRate)
        var noise = SeededNoise(seed: UInt64(voice + 1))
        var samples = [Float](repeating: 0, count: frames)
        for frame in 0..<frames {
            let time = Double(frame) / sampleRate
            samples[frame] = Float(sample(voice: voice, at: time, noise: &noise))
        }
        return AudioFileIO.PCMBuffer(sampleRate: sampleRate, channelCount: 1, interleaved: samples)
    }

    private static func sample(voice: Int, at time: Double, noise: inout SeededNoise) -> Double {
        let sinceBeat = time.truncatingRemainder(dividingBy: beat)
        switch voice % 5 {
        case 0: // Vocals: 3 s phrases, 1 s rests, vibrato.
            let phrase = time.truncatingRemainder(dividingBy: 4)
            let envelope = phrase < 3 ? sin(.pi * phrase / 3) : 0
            return 0.7 * envelope * sin(2 * .pi * (330 + 6 * sin(2 * .pi * 5 * time)) * time)
        case 1: // Drums: noise hits on every beat, accents on 2 and 4.
            let accent = Int(time / beat) % 2 == 1 ? 0.9 : 0.6
            return accent * exp(-18 * sinceBeat) * noise.next()
        case 2: // Bass: a decaying 55 Hz pulse per beat.
            return 0.8 * exp(-4 * sinceBeat) * sin(2 * .pi * 55 * time)
        case 3: // Guitar: a strum every two beats.
            let sinceStrum = time.truncatingRemainder(dividingBy: 2 * beat)
            return 0.6 * exp(-3 * sinceStrum) * (sin(2 * .pi * 196 * time) + 0.4 * noise.next())
        default: // Keys: an 8 s swell.
            let swell = 0.5 - 0.5 * cos(2 * .pi * time / 8)
            return 0.5 * swell * (sin(2 * .pi * 262 * time) + sin(2 * .pi * 330 * time))
        }
    }
}

/// SplitMix64 → uniform noise in [-1, 1]; seeded so previews look the same every run.
private struct SeededNoise {
    private var state: UInt64

    init(seed: UInt64) { state = seed }

    mutating func next() -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        mixed ^= mixed >> 31
        return Double(mixed >> 11) / Double(1 << 53) * 2 - 1
    }
}
