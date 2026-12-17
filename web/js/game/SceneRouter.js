// Ported from Sources/Game/SceneRouter.swift: owns shared services and switches between scenes.
import { Color } from './engine/color.js';
import { InputManager } from './platform/input.js';
import { Scenes } from './scenes/registry.js';
import { SaveStore } from '../core/SaveData.js';
import { MakerShelf } from '../core/Maker.js';
import { HubFeed } from '../core/Hub.js';
import { Story } from '../core/Story.js';
import { WhatsNew } from '../core/WhatsNew.js';
import { InputState } from '../core/Input.js';
import { LevelData, LevelDefinition, WorldManifest } from '../core/LevelData.js';
import { TileMap } from '../core/TileMap.js';
import { ActorRegistry } from '../core/Registry.js';
import { AudioSystem } from './audio/AudioSystem.js';

const FADE = { color: new Color(0.1, 0.16, 0.36, 1), duration: 0.35 };

/** Every level's files, read once at start in one file (they are small), so a level opens straight away. */
export async function loadResources(url = 'levels.json') {
  const r = await fetch(url, { cache: 'no-cache' });
  if (!r.ok) throw new Error(`levels.json: ${r.status}`);
  const j = await r.json();
  return { manifest: new WorldManifest(j.worlds), files: new Map(Object.entries(j.levels)) };
}

export class SceneRouter {
  constructor(view, resources, options = {}) {
    this.view = view; this.options = options;
    this.input = new InputManager();
    let storage = null; try { storage = globalThis.localStorage ?? null; } catch { storage = null; }
    this.save = new SaveStore(options.saveStorage ?? storage);
    this.makerShelf = new MakerShelf(options.saveStorage ?? storage);
    ActorRegistry.registerDefaults?.();
    this.manifest = resources.manifest; this.files = resources.files;
    this.audio = options.mute ? null : new AudioSystem(this.save.data.settings.music, this.save.data.settings.sfx); this.touch = null;
    this.lastLevelPlayed = null; this.makerSlot = null; this.adminChoice = null; this.mapWorld = null;
    this.justUpdated = false; this.updateAnnounced = true;
    this.framesRendered = 0;
  }
  /** The Admin Panel: Santa's reward for all 66 ornaments. */
  get hasAdminPanel() { return this.save.data.rewardsUnlocked; }
  blankInput() { return new InputState(); }

  /** A level's definition, fresh (or null if it can't be read). */
  level(id) {
    const f = this.files.get(id);
    if (!f || f.txt == null || f.json == null) return null;
    try {
      let arrows = []; try { if (f.arrows) arrows = JSON.parse(f.arrows); } catch { arrows = []; }
      return new LevelDefinition(new LevelData(JSON.parse(f.json)), TileMap.fromAscii(f.txt), (Array.isArray(arrows) ? arrows : []).filter(a => a.length === 3));
    } catch (e) { console.error(`PomsJinglePeak: failed to load level ${id}`, e); return null; }
  }

  start() {
    // The page is always the newest version, so What's New is shown once after each update.
    this.justUpdated = this.options.showUpdated || WhatsNew.shouldGreet(this.save.data.greetedVersion);
    // A first visit: nothing to announce now, but the next version's card should show.
    if (!this.save.data.greetedVersion) { this.save.data.greetedVersion = WhatsNew.version; this.save.save(); }
    // Owned by the router, not a scene, so a restart can't clear it: pause whatever level is showing.
    const pauseLevel = () => { const l = this.view.scene; if (l instanceof Scenes.Level && l.completeTimer == null && l.victoryT == null) l.setPaused(true); };
    this.input.onControllerDisconnected = pauseLevel;
    if (!this.options.keepPlaying) this.input.onFocusLost = pauseLevel;
    const o = this.options, sc = o.scene;
    if (o.level) this.goLevel(o.level);
    else if (sc === 'map') this.goMap();
    else if (sc === 'admin') this.goAdminPanel();
    else if (sc === 'credits') this.goCredits(() => this.goFinale());
    else if (sc === 'santas-list') this.goSantasList();
    else if (sc === 'maker-map') this.goMakerMap();
    else if (sc === 'hub') this.goHub();
    else if (sc === 'maker') { if (!this.makerShelf.slots[0]) { const l = Scenes.MakerLevel.blank(); l.name = 'Demo'; l.start = [2, 2]; l.goal = [50, 2]; this.makerShelf.save(l, 0); } this.goMaker(0); }
    else if (sc === 'ending3') this.goEnding(3);
    else if (sc && sc.startsWith('story-')) {
      const id = sc.slice(6), way = Story.arrivals[id];
      if (way) this.show(new Scenes.Cutscene(this, way, () => this.goMap())); else this.startLevel(id);
    }
    else if (sc && sc.startsWith('ending')) this.goEnding(sc === 'ending2' ? 2 : 1);
    else if (sc === 'results') this.show(new Scenes.Results(this, { levelId: 'w1-1', name: 'Gingerbread Village', peppermints: 97, totalPeppermints: 120, ornaments: new Set([0, 2]), time: 154, boss: false }));
    else this.goTitle();
  }

  show(scene) {
    if (this.options.noFade) this.view.presentScene(scene); else this.view.presentScene(scene, FADE);
    this.touch?.sceneChanged(scene);
  }
  goTitle() { this.show(new Scenes.Title(this)); }

  isFullScreen() { return document.fullscreenElement != null || document.webkitFullscreenElement != null; }
  toggleFullScreen() {
    const d = document, el = d.documentElement;
    try {
      if (this.isFullScreen()) (d.exitFullscreen ?? d.webkitExitFullscreen)?.call(d);
      else (el.requestFullscreen ?? el.webkitRequestFullscreen)?.call(el);
    } catch { /* not allowed here (an iPhone): nothing to do */ }
  }

  /// ?click=x,y@frame: a synthetic click for automated checks.
  debugClick() { const c = (this.options.clicks ?? []).find(c => c.frame === this.framesRendered); return c ? { x: c.x, y: c.y } : null; }
  frameRendered() {
    this.framesRendered += 1;
    for (const k of this.options.keys ?? []) if (k.frame === this.framesRendered) { this.input.tapped.add(k.code); }
  }

  /// From the map: the first level of a world and every boss open with a cutscene, then the level begins.
  startLevel(id) {
    const story = Story.scenes[id];
    if (!story) { this.goLevel(id); return; }
    this.lastLevelPlayed = id;
    this.show(new Scenes.Cutscene(this, story, () => this.goLevel(id)));
  }
  goLevel(id) {
    const def = this.level(id);
    if (!def) { this.goTitle(); return; }
    this.lastLevelPlayed = id;
    this.show(new Scenes.Level(this, id, def));
  }
  /// Plays a level from the Admin Panel: nothing about it is remembered.
  goAdminRun(run, intro = true) {
    const def = this.level(run.level);
    if (!this.hasAdminPanel || !def) { this.goTitle(); return; }
    const play = () => this.show(new Scenes.Level(this, run.level, def, { adminRun: run }));
    const story = Story.scenes[run.level];
    if (intro && run.checkpoint == null && story) this.show(new Scenes.Cutscene(this, story, play)); else play();
  }
  /// A finished Admin Panel run: a boss is followed by its ending and the way to the next world, then back to the panel.
  finishAdminRun(run, boss) {
    const w = this.manifest.place(run.level)?.world;
    if (!boss || w == null) { this.goAdminPanel(); return; }
    this.show(new Scenes.Ending(this, w, () => {
      const m = this.manifest, next = m.worlds[w + 1], story = next ? Story.arrivals[next.id] : null;
      if (!story) { this.goAdminPanel(); return; }
      this.show(new Scenes.Cutscene(this, story, () => this.goAdminPanel()));
    }));
  }
  goAdminPanel() { if (this.hasAdminPanel) this.show(new Scenes.AdminPanel(this)); else this.goTitle(); }
  goResults(r) {
    this.save.recordClear(r.levelId, r.ornaments, r.peppermints);
    // Finishing a world's last open level moves the map on to the next world.
    const m = this.manifest, pl = m.place(r.levelId);
    if (pl) {
      const lv = m.worlds[pl.world].levels; let last = -1;
      for (let i = lv.length - 1; i >= 0; i--) if (this.save.isUnlocked(lv[i].id, m)) { last = i; break; }
      this.mapWorld = pl.level === last ? this.save.worldAfter(pl.world, m) : pl.world;
    }
    this.show(new Scenes.Results(this, r));
  }
  /// The map; but first, once, the cutscene that leads to a world that has just opened.
  goMap() {
    const m = this.manifest;
    // Santa beaten, but the game was quit before his quest: give it now (after the credits, if they never finished).
    if (this.save.finaleOwed(m)) { if (this.save.data.creditsSeen) this.goFinale(); else this.goCredits(() => this.goFinale()); return; }
    const w = this.save.arrival(m), story = w != null ? Story.arrivals[m.worlds[w].id] : null;
    if (!story) { this.show(new Scenes.Map(this)); return; }
    this.show(new Scenes.Cutscene(this, story, () => {
      this.save.arrived(m.worlds[w].id); this.mapWorld = w; this.lastLevelPlayed = null;
      this.show(new Scenes.Map(this));
    }));
  }
  /// After a boss: its ending; after Santa, the credits and then what Santa has to say.
  goEnding(world = 1) {
    this.show(new Scenes.Ending(this, world, () => { if (world === 3) this.goCredits(() => this.goFinale()); else this.goMap(); }));
  }
  goCredits(then) { this.show(new Scenes.Credits(this, this.save.data.creditsSeen, then)); }
  /// Santa's quest (once), and the rewards straight away if every ornament is already found. Ends on the road north.
  goFinale() {
    const m = this.manifest, steps = this.save.finale(m);
    this.mapWorld = m.worlds.findIndex(w => w.id === 'w3');
    const next = () => {
      if (!steps.length) { this.goMap(); return; }
      switch (steps.shift()) {
      case 'quest':
        this.save.data.questGiven = true; this.save.save();      // given as soon as he starts asking
        this.show(new Scenes.Cutscene(this, Story.santaQuest, next)); break;
      case 'handOver':
        this.save.handOver(m);
        this.show(new Scenes.Cutscene(this, Story.handOver, next)); break;
      }
    };
    next();
  }
  goSantasList() { this.show(new Scenes.SantaList(this)); }

  // ── Maker World ──
  goMakerMap() { this.show(new Scenes.MakerMap(this)); }
  goMaker(slot) { this.makerSlot = slot; this.show(new Scenes.Maker(this, slot)); }
  goMakerPlay(play) {
    let def = null; try { def = play.level.definition(); } catch { def = null; }
    if (!def) { this.goMakerMap(); return; }
    this.show(new Scenes.Level(this, 'maker', def, { maker: play }));
  }
  /// Back from playing a maker level. Finishing it from the start marks a level from a slot as beaten.
  finishMakerPlay(play, finished) {
    if (play.slot != null) {
      const l = this.makerShelf.slots[play.slot];
      if (finished && play.fromStart && l && JSON.stringify(l.toJSON()) === JSON.stringify(play.level.toJSON())) { l.beaten = true; this.makerShelf.save(l, play.slot); }
      this.goMaker(play.slot);
    } else if (play.fromHub) this.goHub(); else this.goMakerMap();
  }
  goHub() { this.show(new Scenes.Hub(this)); }
  /// Opens a ready-made GitHub issue for the level, in a new tab. Returns what to tell the player.
  /// The tab is opened before anything is awaited, so the browser counts it as the player's own click.
  async share(level) {
    const tab = this.options.noOpen ? null : window.open('about:blank', '_blank');
    const code = await level.shareCode();
    try { await navigator.clipboard?.writeText(code); } catch { /* not allowed: the issue page still has the code, or the box */ }
    const { url, full: inLink } = await HubFeed.shareLink(level);
    if (tab) { try { tab.opener = null; tab.location.href = url; } catch { window.open(url, '_blank', 'noopener'); } }
    return inLink ? 'A new tab is opening. Press Submit there to send it.' : 'Code copied. Paste your code into the box.';
  }
}
