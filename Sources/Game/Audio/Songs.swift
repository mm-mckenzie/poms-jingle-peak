import Foundation

struct Note { let beat: Double; let midi: Int; let len: Double }

struct Song {
    let bpm: Double
    let lead: [Note]
    let bass: [Note]
    let bells: [Note]
    let loopBeats: Int
    let sleigh: Bool
    let drums: Bool
}

/// Original festive loops. Melodies are generated from each song's chord progression with a
/// fixed seed and fixed rhythm cells, so every tune is new rather than an arrangement of an existing one.
enum Songs {
    struct Spec {
        let key: Int            // MIDI of the tonic (octave 4)
        let chords: [(Int, Bool)] // (semitones above tonic, isMinor) — one per bar
        let bpm: Double
        let seed: Int
        let sleigh: Bool
        let drums: Bool
        let density: Int        // 0 sparse … 2 busy
    }

    static let specs: [String: Spec] = [
        "title":   Spec(key: 60, chords: [(0, false), (7, false), (9, true), (5, false), (0, false), (5, false), (7, false), (0, false)], bpm: 116, seed: 11, sleigh: true, drums: false, density: 1),
        "map":     Spec(key: 65, chords: [(0, false), (2, true), (5, false), (7, false), (0, false), (9, true), (5, false), (7, false)], bpm: 108, seed: 23, sleigh: true, drums: false, density: 0),
        "village": Spec(key: 60, chords: [(0, false), (9, true), (5, false), (7, false), (0, false), (4, true), (5, false), (7, false)], bpm: 132, seed: 37, sleigh: true, drums: true, density: 2),
        "caverns": Spec(key: 57, chords: [(0, true), (8, false), (3, false), (10, false), (0, true), (5, true), (8, false), (7, false)], bpm: 96, seed: 41, sleigh: false, drums: false, density: 0),
        "ridge":   Spec(key: 62, chords: [(0, false), (9, true), (7, false), (9, false), (0, false), (4, true), (7, false), (9, false)], bpm: 140, seed: 53, sleigh: true, drums: true, density: 2),
        "woods":    Spec(key: 67, chords: [(0, false), (5, false), (9, true), (7, false), (0, false), (2, true), (5, false), (7, false)], bpm: 120, seed: 89, sleigh: true, drums: true, density: 1),
        "toyworks": Spec(key: 62, chords: [(0, true), (5, true), (10, false), (3, false), (8, false), (5, true), (7, false), (0, true)], bpm: 126, seed: 97, sleigh: false, drums: true, density: 2),
        "summit":   Spec(key: 64, chords: [(0, false), (7, false), (9, true), (4, true), (5, false), (0, false), (5, false), (7, false)], bpm: 148, seed: 103, sleigh: true, drums: true, density: 2),
        "boss":    Spec(key: 64, chords: [(0, true), (8, false), (10, false), (7, false), (0, true), (8, false), (5, true), (7, false)], bpm: 152, seed: 67, sleigh: true, drums: true, density: 2),
        "boughs":   Spec(key: 65, chords: [(0, false), (5, false), (2, true), (7, false), (0, false), (9, true), (2, true), (7, false)], bpm: 124, seed: 211, sleigh: true, drums: true, density: 1),
        "candles":  Spec(key: 62, chords: [(0, true), (3, false), (10, false), (5, false), (0, true), (8, false), (3, false), (7, false)], bpm: 112, seed: 223, sleigh: true, drums: false, density: 2),
        "hollow":   Spec(key: 55, chords: [(0, true), (5, true), (8, false), (3, false), (0, true), (10, false), (8, false), (7, false)], bpm: 100, seed: 227, sleigh: false, drums: true, density: 1),
        "lights":   Spec(key: 69, chords: [(0, false), (4, true), (5, false), (7, false), (9, true), (5, false), (2, true), (7, false)], bpm: 138, seed: 229, sleigh: true, drums: true, density: 2),
        "frost":    Spec(key: 64, chords: [(0, true), (10, false), (8, false), (10, false), (0, true), (3, false), (5, true), (7, false)], bpm: 132, seed: 233, sleigh: true, drums: true, density: 1),
        "crown":    Spec(key: 67, chords: [(0, false), (9, true), (5, false), (2, true), (4, true), (9, true), (5, false), (7, false)], bpm: 150, seed: 239, sleigh: true, drums: true, density: 2),
        "crooked":  Spec(key: 61, chords: [(0, true), (1, false), (8, false), (7, false), (0, true), (5, true), (1, false), (7, false)], bpm: 144, seed: 241, sleigh: false, drums: true, density: 2),
        // World 3, the road north
        "frozenSea": Spec(key: 62, chords: [(0, false), (7, false), (5, false), (7, false), (9, true), (5, false), (2, true), (7, false)], bpm: 112, seed: 307, sleigh: true, drums: false, density: 1),
        "tundra":    Spec(key: 57, chords: [(0, true), (7, true), (8, false), (10, false), (0, true), (5, true), (3, false), (7, false)], bpm: 134, seed: 311, sleigh: false, drums: true, density: 2),
        "aurora":    Spec(key: 66, chords: [(0, false), (4, true), (9, true), (5, false), (0, false), (2, true), (7, false), (5, false)], bpm: 104, seed: 313, sleigh: true, drums: false, density: 0),
        "flight":    Spec(key: 65, chords: [(0, false), (7, false), (9, true), (5, false), (0, false), (7, false), (5, false), (7, false)], bpm: 156, seed: 317, sleigh: true, drums: true, density: 2),
        "gates":     Spec(key: 60, chords: [(0, true), (8, false), (3, false), (7, false), (0, true), (10, false), (8, false), (7, false)], bpm: 128, seed: 331, sleigh: false, drums: true, density: 2),
        "wrapping":  Spec(key: 67, chords: [(0, false), (9, true), (2, true), (7, false), (0, false), (5, false), (2, true), (7, false)], bpm: 136, seed: 337, sleigh: true, drums: true, density: 2),
        "hangar":    Spec(key: 63, chords: [(0, false), (5, false), (8, false), (10, false), (0, false), (3, true), (5, false), (10, false)], bpm: 144, seed: 347, sleigh: true, drums: true, density: 2),
        "santa":     Spec(key: 59, chords: [(0, true), (5, true), (10, false), (3, false), (8, false), (1, false), (7, false), (7, false)], bpm: 154, seed: 349, sleigh: true, drums: true, density: 2),
        "ending":  Spec(key: 60, chords: [(0, false), (5, false), (7, false), (0, false), (9, true), (5, false), (7, false), (0, false)], bpm: 100, seed: 79, sleigh: true, drums: false, density: 1),
    ]

    /// Rhythm cells (beat offsets, durations) for one 4-beat bar.
    static let cells: [[(Double, Double)]] = [
        [(0, 1), (1, 0.5), (1.5, 0.5), (2, 1.5), (3.5, 0.5)],
        [(0, 0.5), (0.5, 0.5), (1, 1), (2, 0.5), (2.5, 0.5), (3, 1)],
        [(0, 1.5), (1.5, 0.5), (2, 2)],
        [(0, 0.75), (0.75, 0.75), (1.5, 0.5), (2, 0.5), (2.5, 0.5), (3, 0.5), (3.5, 0.5)],
        [(0, 2), (2, 1), (3, 1)],
    ]

    static func rand(_ seed: Int, _ a: Int, _ b: Int) -> Double { hash2(seed * 7 + a, b, seed) }

    static func build(_ s: Spec) -> Song {
        let bars = s.chords.count * 2  // phrase A then a varied repeat
        var lead: [Note] = [], bass: [Note] = [], bells: [Note] = []
        var last = s.key + 12 + 4
        for bar in 0..<bars {
            let (root, minor) = s.chords[bar % s.chords.count]
            let triad = [0, minor ? 3 : 4, 7].map { s.key + root + $0 }
            let base = Double(bar * 4)
            // Bass: root on 1 and 3, fifth on 2.5 for busier songs.
            bass.append(Note(beat: base, midi: s.key + root - 24 + (root > 6 ? -12 : 0) + 12, len: 1.5))
            bass.append(Note(beat: base + 2, midi: s.key + root - 12 + (root > 6 ? -12 : 0), len: 1.5))
            if s.density >= 2 { bass.append(Note(beat: base + 3.5, midi: s.key + root - 12 + 7 + (root > 6 ? -12 : 0), len: 0.5)) }
            // Bells: arpeggio on off-beats, an octave up.
            for (i, off) in [0.5, 1.5, 2.5, 3.5].enumerated() where s.density > 0 || i % 2 == 0 {
                bells.append(Note(beat: base + off, midi: triad[i % 3] + 12, len: 0.4))
            }
            // Lead: rhythm cell per bar; second half reuses first-half cells with a variation.
            let half = bar / s.chords.count
            let cellIndex = Int(rand(s.seed, bar % s.chords.count, 1) * Double(cells.count)) % cells.count
            let cell = (half == 1 && bar % 4 == 3) ? cells[2] : cells[cellIndex]
            let chordTones = (triad + triad.map { $0 + 12 }).map { $0 + 12 }
            for (k, (off, len)) in cell.enumerated() {
                let strong = off == 0 || off == 2
                var candidates: [Int]
                if strong { candidates = chordTones }
                else { candidates = scale(key: s.key + 12, minor: s.chords[0].1).filter { abs($0 - last) <= 4 } }
                if candidates.isEmpty { candidates = chordTones }
                candidates.sort { abs($0 - last) < abs($1 - last) }
                let pick = Int(rand(s.seed, bar * 10 + k, half) * Double(min(3, candidates.count)))
                var m = candidates[min(pick, candidates.count - 1)]
                if m > s.key + 31 { m -= 12 }; if m < s.key + 9 { m += 12 }
                lead.append(Note(beat: base + off, midi: m, len: len * 0.9))
                last = m
            }
        }
        // Resolve the loop on the tonic.
        if let i = lead.indices.last { lead[i] = Note(beat: lead[i].beat, midi: s.key + 12 + 12, len: lead[i].len) }
        return Song(bpm: s.bpm, lead: lead, bass: bass, bells: bells, loopBeats: bars * 4, sleigh: s.sleigh, drums: s.drums)
    }

    static func scale(key: Int, minor: Bool) -> [Int] {
        let steps = minor ? [0, 2, 3, 5, 7, 8, 10] : [0, 2, 4, 5, 7, 9, 11]
        return (0..<3).flatMap { o in steps.map { key + $0 + 12 * o } }
    }

    static func render(_ id: String) -> [Float]? {
        guard let spec = specs[id] else { return nil }
        let song = build(spec)
        let spb = 60 / song.bpm
        let total = Int(Double(song.loopBeats) * spb * Synth.sr)
        var b = [Float](repeating: 0, count: total)
        func at(_ beat: Double) -> Int { Int(beat * spb * Synth.sr) }
        for n in song.lead {
            Synth.tone(into: &b, start: at(n.beat), dur: n.len * spb, f0: Synth.midiHz(Double(n.midi)), wave: .square, amp: 0.075, attack: 0.01, release: 0.12)
            Synth.tone(into: &b, start: at(n.beat), dur: n.len * spb, f0: Synth.midiHz(Double(n.midi)) * 1.003, wave: .triangle, amp: 0.09, attack: 0.01, release: 0.15)
        }
        for n in song.bass {
            Synth.tone(into: &b, start: at(n.beat), dur: n.len * spb * 0.8, f0: Synth.midiHz(Double(n.midi)), wave: .triangle, amp: 0.22, attack: 0.008, release: 0.06)
        }
        for n in song.bells { Synth.bell(into: &b, start: at(n.beat), freq: Synth.midiHz(Double(n.midi)), amp: 0.05, decay: 0.5) }
        let eighths = song.loopBeats * 2
        for i in 0..<eighths {
            if song.sleigh { Synth.shaker(into: &b, start: at(Double(i) * 0.5), amp: i % 2 == 0 ? 0.05 : 0.03) }
            if song.drums && i % 2 == 0 {
                Synth.tone(into: &b, start: at(Double(i) * 0.5), dur: 0.06, f0: 150, f1: 50, wave: .sine, amp: i % 4 == 0 ? 0.35 : 0.18, release: 0.05)
            }
        }
        // Wrap any tail that ran past the loop end back to the start (seamless loop).
        return b
    }
}
