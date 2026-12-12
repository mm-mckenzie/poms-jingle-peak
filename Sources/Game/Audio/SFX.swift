import AVFoundation

enum SFXId: CaseIterable {
    case jump, doubleJump, land, roll, whip, bounce, hurt, die, peppermint, ornament, powerGet, powerLose
    case checkpoint, smash, jingle, bossHit, bossDefeat, menuMove, menuSelect, shatter, pop, bell
}

enum SFXBank {
    static func render(_ id: SFXId) -> [Float] {
        let sr = Synth.sr
        func buf(_ s: Double) -> [Float] { [Float](repeating: 0, count: Int(s * sr)) }
        var b: [Float]
        switch id {
        case .jump:
            b = buf(0.25); Synth.tone(into: &b, start: 0, dur: 0.12, f0: 380, f1: 760, wave: .square, amp: 0.45)
        case .doubleJump:
            b = buf(0.4); Synth.tone(into: &b, start: 0, dur: 0.14, f0: 600, f1: 1300, wave: .triangle, amp: 0.35)
            Synth.noiseBurst(into: &b, start: 0, dur: 0.25, amp: 0.25, lowpass: 0.6)
        case .land:
            b = buf(0.15); Synth.noiseBurst(into: &b, start: 0, dur: 0.1, amp: 1.6, lowpass: 0.08)
        case .roll:
            b = buf(0.35); Synth.noiseBurst(into: &b, start: 0, dur: 0.3, amp: 0.35, lowpass: 0.15)
            Synth.tone(into: &b, start: 0, dur: 0.25, f0: 140, f1: 90, wave: .triangle, amp: 0.3)
        case .whip:
            b = buf(0.2); Synth.noiseBurst(into: &b, start: 0, dur: 0.14, amp: 0.4, lowpass: 0.7)
            Synth.tone(into: &b, start: 0, dur: 0.08, f0: 900, f1: 1800, wave: .sine, amp: 0.15)
        case .bounce:
            b = buf(0.3); Synth.tone(into: &b, start: 0, dur: 0.18, f0: 260, f1: 880, wave: .sine, amp: 0.5)
        case .hurt:
            b = buf(0.4); Synth.tone(into: &b, start: 0, dur: 0.25, f0: 520, f1: 180, wave: .square, amp: 0.28)
            Synth.noiseBurst(into: &b, start: 0, dur: 0.15, amp: 0.3, lowpass: 0.3)
        case .die:
            b = buf(1.0)
            for (i, m) in [72.0, 67, 64, 60].enumerated() {
                Synth.tone(into: &b, start: Int(Double(i) * 0.14 * sr), dur: 0.12, f0: Synth.midiHz(m), wave: .triangle, amp: 0.35)
            }
        case .peppermint:
            b = buf(0.3)
            Synth.bell(into: &b, start: 0, freq: Synth.midiHz(88), amp: 0.25, decay: 0.25)
            Synth.bell(into: &b, start: Int(0.05 * sr), freq: Synth.midiHz(93), amp: 0.25, decay: 0.3)
        case .ornament:
            b = buf(1.4)
            for (i, m) in [84.0, 88, 91, 96].enumerated() { Synth.bell(into: &b, start: Int(Double(i) * 0.09 * sr), freq: Synth.midiHz(m), amp: 0.3, decay: 0.7) }
        case .powerGet:
            b = buf(1.0)
            for (i, m) in [72.0, 76, 79, 84, 88].enumerated() {
                Synth.tone(into: &b, start: Int(Double(i) * 0.06 * sr), dur: 0.08, f0: Synth.midiHz(m), wave: .square, amp: 0.2)
            }
            Synth.shaker(into: &b, start: 0, amp: 0.3, len: 0.5)
        case .powerLose:
            b = buf(0.5); Synth.noiseBurst(into: &b, start: 0, dur: 0.35, amp: 0.4, lowpass: 0.5)
            Synth.tone(into: &b, start: 0, dur: 0.3, f0: 700, f1: 300, wave: .sine, amp: 0.2)
        case .checkpoint:
            b = buf(1.2)
            Synth.bell(into: &b, start: 0, freq: Synth.midiHz(79), amp: 0.35, decay: 0.6)
            Synth.bell(into: &b, start: Int(0.12 * sr), freq: Synth.midiHz(84), amp: 0.35, decay: 0.8)
        case .smash:
            b = buf(0.5); Synth.noiseBurst(into: &b, start: 0, dur: 0.35, amp: 0.6, lowpass: 0.5)
            for i in 0..<5 { Synth.bell(into: &b, start: Int(Double(i) * 0.03 * sr), freq: 2000 + Double(i) * 430, amp: 0.08, decay: 0.15) }
        case .shatter:
            b = buf(0.35)
            for i in 0..<4 { Synth.bell(into: &b, start: Int(Double(i) * 0.025 * sr), freq: 2600 + Double(i) * 520, amp: 0.1, decay: 0.12) }
        case .pop:
            b = buf(0.5); Synth.noiseBurst(into: &b, start: 0, dur: 0.18, amp: 0.8, lowpass: 0.3)
            Synth.tone(into: &b, start: 0, dur: 0.2, f0: 220, f1: 900, wave: .triangle, amp: 0.4)
            for i in 0..<4 { Synth.bell(into: &b, start: Int(Double(i) * 0.05 * sr), freq: 1500 + Double(i) * 380, amp: 0.07, decay: 0.2) }
        case .bell:
            b = buf(1.8); for (i, m) in [67.0, 72, 67].enumerated() { Synth.bell(into: &b, start: Int(Double(i) * 0.18 * sr), freq: Synth.midiHz(m), amp: 0.35, decay: 0.9) }
        case .jingle:
            b = buf(0.6)
            for i in 0..<5 { Synth.shaker(into: &b, start: Int(Double(i) * 0.09 * sr), amp: 0.35) }
        case .bossHit:
            b = buf(0.9); Synth.tone(into: &b, start: 0, dur: 0.2, f0: 160, f1: 60, wave: .sine, amp: 0.5)
            Synth.bell(into: &b, start: 0, freq: Synth.midiHz(76), amp: 0.3, decay: 0.6)
        case .bossDefeat:
            b = buf(2.2)
            for (i, m) in [60.0, 64, 67, 72, 76, 79, 84].enumerated() {
                Synth.bell(into: &b, start: Int(Double(i) * 0.12 * sr), freq: Synth.midiHz(m + 12), amp: 0.3, decay: 1.0)
            }
            Synth.shaker(into: &b, start: 0, amp: 0.2, len: 1.2)
        case .menuMove:
            b = buf(0.1); Synth.tone(into: &b, start: 0, dur: 0.03, f0: 1200, wave: .sine, amp: 0.2)
        case .menuSelect:
            b = buf(0.6); Synth.bell(into: &b, start: 0, freq: Synth.midiHz(84), amp: 0.3, decay: 0.4)
            Synth.bell(into: &b, start: Int(0.07 * sr), freq: Synth.midiHz(91), amp: 0.3, decay: 0.5)
        }
        return b
    }
}
