import AVFoundation

/// Tiny offline synthesizer: renders mono Float buffers.
enum Synth {
    static let sr = 44_100.0

    static func midiHz(_ m: Double) -> Double { 440 * pow(2, (m - 69) / 12) }

    enum Wave { case sine, square, triangle, saw, noise }

    static func osc(_ w: Wave, _ phase: Double) -> Double {
        let p = phase - floor(phase)
        switch w {
        case .sine: return sin(2 * .pi * p)
        case .square: return p < 0.5 ? 0.6 : -0.6
        case .triangle: return 4 * abs(p - 0.5) - 1
        case .saw: return 2 * p - 1
        case .noise: return Double.random(in: -1...1)
        }
    }

    /// Attack/decay envelope over `len` seconds with exponential tail.
    static func env(_ t: Double, attack: Double, len: Double, release: Double) -> Double {
        if t < 0 { return 0 }
        if t < attack { return t / attack }
        if t < len { return 1 - 0.3 * (t - attack) / max(len - attack, 0.0001) }
        let r = t - len
        return r > release ? 0 : 0.7 * exp(-5 * r / release)
    }

    /// Adds a tone into `buf` starting at sample `start`. freq sweeps from f0 to f1.
    static func tone(into buf: inout [Float], start: Int, dur: Double, f0: Double, f1: Double? = nil, wave: Wave,
                     amp: Double, attack: Double = 0.005, release: Double = 0.08) {
        let total = Int((dur + release) * sr)
        var phase = 0.0
        let fEnd = f1 ?? f0
        for i in 0..<total {
            let idx = start + i
            guard idx >= 0, idx < buf.count else { continue }
            let t = Double(i) / sr
            let k = min(1, t / dur)
            let f = f0 * pow(fEnd / f0, k)
            phase += f / sr
            buf[idx] += Float(osc(wave, phase) * amp * env(t, attack: attack, len: dur, release: release))
        }
    }

    /// Bell: a few inharmonic sine partials with a long exponential decay.
    static func bell(into buf: inout [Float], start: Int, freq: Double, amp: Double, decay: Double = 1.2) {
        let partials: [(Double, Double)] = [(1, 1), (2.76, 0.45), (5.4, 0.25), (8.93, 0.1)]
        let total = Int(decay * 1.6 * sr)
        for i in 0..<total {
            let idx = start + i
            guard idx >= 0, idx < buf.count else { continue }
            let t = Double(i) / sr
            var v = 0.0
            for (m, a) in partials { v += sin(2 * .pi * freq * m * t) * a * exp(-t * (3 + m) / decay) }
            buf[idx] += Float(v * amp * min(1, t / 0.002))
        }
    }

    /// Sleigh-bell shake: bright filtered noise burst.
    static func shaker(into buf: inout [Float], start: Int, amp: Double, len: Double = 0.07) {
        let total = Int(len * sr)
        var prev = 0.0
        for i in 0..<total {
            let idx = start + i
            guard idx >= 0, idx < buf.count else { continue }
            let t = Double(i) / sr
            let n = Double.random(in: -1...1)
            let hp = n - prev; prev = n
            let shimmer = sin(2 * .pi * 6200 * t) * 0.3 + sin(2 * .pi * 8100 * t) * 0.2
            buf[idx] += Float((hp * 0.6 + shimmer) * amp * exp(-t / (len * 0.35)) * min(1, t / 0.002))
        }
    }

    static func noiseBurst(into buf: inout [Float], start: Int, dur: Double, amp: Double, lowpass: Double = 0.2) {
        let total = Int(dur * sr)
        var y = 0.0
        for i in 0..<total {
            let idx = start + i
            guard idx >= 0, idx < buf.count else { continue }
            let t = Double(i) / sr
            y += lowpass * (Double.random(in: -1...1) - y)
            buf[idx] += Float(y * amp * exp(-3 * t / dur) * min(1, t / 0.003))
        }
    }

    static func pcm(_ samples: [Float]) -> AVAudioPCMBuffer {
        let fmt = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1)!
        let b = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: AVAudioFrameCount(samples.count))!
        b.frameLength = AVAudioFrameCount(samples.count)
        let ch = b.floatChannelData![0]
        for i in 0..<samples.count { ch[i] = max(-1, min(1, samples[i])) }
        return b
    }
}
