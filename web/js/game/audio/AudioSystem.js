// Ported from Sources/Game/Audio/Music.swift: round-robin sound-effect players and a looping music player, on Web Audio.
// Sounds and songs are rendered in a worker (Songs, SFX), then played from buffers, as on the Mac.
// Browser differences: nothing can sound until the first tap, click or key (browsers require it), and the sound
// pauses while the page is hidden (a phone locked or the tab switched).
const SLOTS = 8;
const pomSounds = { jumped: 'jump', doubleJumped: 'doubleJump', wallJumped: 'doubleJump', landed: 'land', rolled: 'roll', whipped: 'whip',
  bounced: 'bounce', hurt: 'hurt', died: 'die', smashed: 'smash', loaded: 'land', fired: 'pop' };
const eventSounds = { collected: 'peppermint', ornament: 'ornament', checkpoint: 'checkpoint', powerGained: 'powerGet', powerLost: 'powerLose',
  enemyDefeated: 'bounce', jingle: 'jingle', bossHit: 'bossHit', bossDefeated: 'bossDefeat', shatter: 'shatter', bossSlam: 'smash',
  healed: 'ornament', bell: 'bell', gateOpened: 'powerGet' };

export class AudioSystem {
  constructor(music = 0.7, sfx = 0.9) {
    this.sfx = {}; this.songs = {}; this.preparing = new Set();
    this.current = null; this.wanted = null; this.musicSource = null;
    this.slots = new Array(SLOTS).fill(null); this.next = 0; this.unlocked = false;
    const AC = globalThis.AudioContext ?? globalThis.webkitAudioContext;
    this.ok = !!AC;
    if (!this.ok) return;
    try { this.ctx = new AC({ latencyHint: 'interactive' }); } catch { this.ok = false; return; }
    this.musicGain = this.ctx.createGain(); this.musicGain.gain.value = music; this.musicGain.connect(this.ctx.destination);
    this.sfxGain = this.ctx.createGain(); this.sfxGain.gain.value = sfx; this.sfxGain.connect(this.ctx.destination);
    this.startWorker();
    this.send({ kind: 'sfx' });
    // These two are always wanted first; the rest are made when a level asks for them.
    this.prepare('title'); this.prepare('map');
    const unlock = () => {
      if (document.hidden) return;
      this.unlocked = true;
      if (this.ctx.state !== 'running') this.ctx.resume().catch(() => {});
    };
    for (const ev of ['pointerdown', 'keydown', 'touchend']) addEventListener(ev, unlock, { capture: true });
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) this.ctx.suspend().catch(() => {});
      else if (this.unlocked) this.ctx.resume().catch(() => {});
    });
  }
  startWorker() {
    try {
      this.worker = new Worker(new URL('./audioWorker.js', import.meta.url), { type: 'module' });
      this.worker.onmessage = ({ data }) => this.received(data);
      this.worker.onerror = () => { this.worker = null; };
    } catch { this.worker = null; }
  }
  /** Without a worker (very old browsers), render on the page, a little later so the screen draws first. */
  async send(msg) {
    if (this.worker) { this.worker.postMessage(msg); return; }
    const [{ renderSFX, SFXIds }, { renderSong }] = await Promise.all([import('./SFX.js'), import('./Songs.js')]);
    setTimeout(() => {
      if (msg.kind === 'sfx') for (const id of SFXIds) this.received({ kind: 'sfx', id, samples: renderSFX(id) });
      else this.received({ kind: 'song', id: msg.id, samples: renderSong(msg.id) });
    }, 0);
  }
  received({ kind, id, samples }) {
    if (!samples) { if (kind === 'song') { this.preparing.delete(id); console.warn(`no song called ${id}`); } return; }
    const b = this.ctx.createBuffer(1, samples.length, 44100);
    b.copyToChannel ? b.copyToChannel(samples, 0) : b.getChannelData(0).set(samples);
    if (kind === 'sfx') { this.sfx[id] = b; return; }
    this.songs[id] = b; this.preparing.delete(id);
    if (this.wanted === id && this.current !== id) this.playMusic(id);
  }
  prepare(id) {
    if (this.songs[id] || this.preparing.has(id)) return;
    this.preparing.add(id); this.send({ kind: 'song', id });
  }

  setMusicVolume(v) { if (this.ok) this.musicGain.gain.value = v; }
  setSfxVolume(v) { if (this.ok) this.sfxGain.gain.value = v; }

  play(id) {
    if (!this.ok || this.ctx.state !== 'running') return;
    const b = this.sfx[id]; if (!b) return;
    const k = this.next; this.next = (this.next + 1) % SLOTS;
    try { this.slots[k]?.stop(); } catch { /* already over */ }    // each player plays one sound at a time (.interrupts)
    const s = this.ctx.createBufferSource(); s.buffer = b; s.connect(this.sfxGain); s.start();
    this.slots[k] = s;
  }
  playMusic(id) {
    this.wanted = id;
    if (!this.ok || this.current === id) return;
    const b = this.songs[id];
    if (!b) { this.prepare(id); return; }
    this.current = id;
    this.stopSource();
    const s = this.ctx.createBufferSource(); s.buffer = b; s.loop = true; s.connect(this.musicGain); s.start();
    this.musicSource = s;
  }
  stopSource() { try { this.musicSource?.stop(); } catch { /* not started */ } this.musicSource?.disconnect(); this.musicSource = null; }
  stopMusic() { this.stopSource(); this.current = null; this.wanted = null; }

  handle(e) {
    const id = e.e === 'pom' ? pomSounds[e.p] : eventSounds[e.e];
    if (id) this.play(id);
  }
}
