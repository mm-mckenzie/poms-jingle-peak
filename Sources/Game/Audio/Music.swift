import AVFoundation

/// Owns the audio engine: round-robin SFX players and a looping music player.
final class AudioSystem {
    let engine = AVAudioEngine()
    let musicPlayer = AVAudioPlayerNode()
    var sfxPlayers: [AVAudioPlayerNode] = []
    var sfx: [SFXId: AVAudioPCMBuffer] = [:]
    var songs: [String: AVAudioPCMBuffer] = [:]
    var current: String?
    var wanted: String?
    var next = 0
    var ok = false
    let format = AVAudioFormat(standardFormatWithSampleRate: Synth.sr, channels: 1)!

    var musicVolume: Float = 0.7 { didSet { musicPlayer.volume = musicVolume } }
    var sfxVolume: Float = 0.9 { didSet { for p in sfxPlayers { p.volume = sfxVolume } } }

    init(music: Double, sfx sfxVol: Double) {
        engine.attach(musicPlayer)
        engine.connect(musicPlayer, to: engine.mainMixerNode, format: format)
        for _ in 0..<8 {
            let p = AVAudioPlayerNode(); engine.attach(p)
            engine.connect(p, to: engine.mainMixerNode, format: format)
            sfxPlayers.append(p)
        }
        for id in SFXId.allCases { sfx[id] = Synth.pcm(SFXBank.render(id)) }
        do { try engine.start(); ok = true } catch { NSLog("PomsJinglePeak: audio unavailable: \(error)") }
        musicVolume = Float(music); sfxVolume = Float(sfxVol)
        musicPlayer.volume = musicVolume
        for p in sfxPlayers { p.volume = sfxVolume; if ok { p.play() } }
        // These two are always wanted first; the rest are made when a level asks for them.
        prepare("title"); prepare("map")
    }

    private var preparing: Set<String> = []
    private let composer = DispatchQueue(label: "poms.songs", qos: .userInitiated)
    /// Renders a song off the main thread, then plays it if it's still the one wanted.
    private func prepare(_ id: String) {
        guard songs[id] == nil, preparing.insert(id).inserted else { return }
        composer.async {
            guard let samples = Songs.render(id) else { NSLog("PomsJinglePeak: no song called \(id)"); return }
            let buf = Synth.pcm(samples)
            DispatchQueue.main.async {
                self.songs[id] = buf; self.preparing.remove(id)
                if self.wanted == id && self.current != id { self.playMusic(id) }
            }
        }
    }

    func play(_ id: SFXId) {
        guard ok, let b = sfx[id] else { return }
        let p = sfxPlayers[next]; next = (next + 1) % sfxPlayers.count
        p.scheduleBuffer(b, at: nil, options: .interrupts)
        if !p.isPlaying { p.play() }
    }

    func playMusic(_ id: String) {
        wanted = id
        guard ok, current != id else { return }
        guard let b = songs[id] else { prepare(id); return }
        current = id
        musicPlayer.stop()
        musicPlayer.scheduleBuffer(b, at: nil, options: .loops)
        musicPlayer.play()
    }

    func stopMusic() { musicPlayer.stop(); current = nil; wanted = nil }

    func handle(_ e: SessionEvent) {
        switch e {
        case .pom(let p):
            switch p {
            case .jumped: play(.jump)
            case .doubleJumped, .wallJumped: play(.doubleJump)
            case .landed: play(.land)
            case .rolled: play(.roll)
            case .whipped: play(.whip)
            case .bounced: play(.bounce)
            case .hurt: play(.hurt)
            case .died: play(.die)
            case .smashed: play(.smash)
            case .loaded: play(.land)
            case .fired: play(.pop)
            default: break
            }
        case .collected: play(.peppermint)
        case .ornament: play(.ornament)
        case .checkpoint: play(.checkpoint)
        case .powerGained: play(.powerGet)
        case .powerLost: play(.powerLose)
        case .enemyDefeated: play(.bounce)
        case .jingle: play(.jingle)
        case .bossHit: play(.bossHit)
        case .bossDefeated: play(.bossDefeat)
        case .shatter: play(.shatter)
        case .bossSlam: play(.smash)
        case .healed: play(.ornament)
        case .bell: play(.bell)
        case .gateOpened: play(.powerGet)
        default: break
        }
    }
}
