// Ported from Sources/Game/Scenes/LevelScene.swift: plays one level, steps the LevelSession and draws it.
import { PressCarry } from './PressCarry.js';
import { Color } from '../engine/color.js';
import { CGPath } from '../engine/cg.js';
import { P, S, rnd } from '../engine/geom.js';
import { Node, ShapeNode, CameraNode, sprite, ViewExtent } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex } from '../art/Palette.js';
import { Theme } from '../art/Theme.js';
import { Backdrop } from '../art/BackdropArt.js';
import { Snow } from '../art/Snow.js';
import { TileLayer } from '../art/TileArt.js';
import { PropArt } from '../art/PropArt.js';
import { PomArt, PomNode } from '../art/PomArt.js';
import { StoryArt } from '../art/StoryArt.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TreeArt } from '../art/TreeArt.js';
import { UIArt } from '../art/UIArt.js';
import { ActorViews, RopeNode } from '../views/ActorViews.js';
import { LevelCamera, HUD, BossCues, Guides, LessonPanel, PauseOverlay } from '../views/LevelParts.js';
import { GameScene } from './GameScene.js';
import { LevelSession } from '../../core/LevelSession.js';
import { LessonPlan, nanAhead } from '../../core/Lessons.js';
import { Speaker } from '../../core/Story.js';
import { Tuning } from '../../core/Tuning.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
import { Tile } from '../../core/TileMap.js';
import { OldDrift, CrookedStar } from '../../core/Boss.js';
import { GloomSanta } from '../../core/GloomSanta.js';
import { Slush } from '../../core/ActorsMore.js';
import { IceFloe } from '../../core/ActorsNorth.js';
import { Twinkle, Bauble, Gondola } from '../../core/Platforms.js';
import { PowerupGift } from '../../core/ActorsBasic.js';
const { sin, cos, abs, min, max, hypot } = Math;
export const isBoss = a => a instanceof OldDrift || a instanceof CrookedStar || a instanceof GloomSanta;

export class LevelScene extends GameScene {
  /// `adminRun`: a run from the Admin Panel (never counts toward anything). `maker`: a maker level.
  constructor(router, id, def, { adminRun = null, maker = null } = {}) {
    super(router);
    this.levelId = id; this.adminRun = adminRun; this.maker = maker;
    this.session = new LevelSession(def);
    this.lessons = new LessonPlan(def.data.lessons, def.data.climb);
    this.theme = Theme.named(def.data.theme);
    this.world = new Node(); this.cam = new CameraNode(); this.effects = new Node(); this.pomNode = new PomNode();
    this.actorNodes = new Map(); this.ropeNodes = [];
    this.camCtl = new LevelCamera();
    this.isPausedGame = false; this.pauseOverlay = null; this.completeTimer = null; this.victoryT = null;
    this.treeStar = null; this.presentNode = null; this.t = 0; this.snowLevel = 0; this.shake = 0;
    this.darkness = null; this.trackNode = new Node(); this.cues = new BossCues(); this.lastPower = null;
    this.lessonPanel = null; this.nans = [];
    const o = router.options;
    if (o.startAt && o.startAt.length === 2) { const p = LevelSession.tileToPx(o.startAt); this.session.pom = new Pom(p); this.session.lastCheckpoint = p; }
    if (adminRun) {
      this.session.invincible = adminRun.invincible;
      if (adminRun.checkpoint != null) this.session.begin(adminRun.checkpoint);
    }
    if (o.bossHits != null) { const b = this.session.actors.find(isBoss); if (b) b.hits = o.bossHits; }
  }

  didMove() {
    const session = this.session, size = this.size;
    this.backgroundColor = this.theme.skyTop;
    this.addChild(this.world);
    this.addChild(this.cam); this.camera = this.cam;
    this.backdrop = new Backdrop(this.theme); this.cam.addChild(this.backdrop);
    this.snowLevel = session.def.data.snow;
    this.snow = Snow.layers(this.snowLevel, { size }); this.snow.position = P(-size.width / 2, -size.height / 2);
    this.cam.addChild(this.snow);
    this.hud = new HUD(); this.cam.addChild(this.hud);

    this.tileLayer = new TileLayer(session.map, this.theme);
    this.world.addChild(this.tileLayer);
    this.world.addChild(this.seaUnderFloes());
    const d = session.def.data;
    const busy = [...d.actors.map(a => a.at), ...d.checkpoints, d.goal, d.start];
    for (const l of this.lessons.lessons) for (let c = 0; c <= Math.trunc(nanAhead) + 1; c++) busy.push([l.at[0] + c, l.at[1]]);
    const columns = new Set(busy.map(b => Math.trunc(b[0]))), cells = new Set(busy.flatMap(b => [0, 1].map(k => Math.trunc(b[0]) * 1000 + Math.trunc(b[1]) - k)));
    // When climbing, the same column is used over and over, so only the spot itself counts.
    this.world.addChild(PropArt.decorate(session.map, this.theme, (c, r) => d.climb ? cells.has(c * 1000 + r) : columns.has(c)));
    this.drawTracks();
    this.world.addChild(Guides.arrows(session.def)); this.world.addChild(Guides.powerEnds(session));
    if (session.isBoss) this.world.addChild(this.cues);
    for (const l of this.lessons.lessons) {
      const n = StoryArt.nutmeg(); n.setScale(0.72); n.xScale = -0.72; n.zPosition = 9;
      n.position = P((l.at[0] + nanAhead + 0.5) * Tuning.tile, l.at[1] * Tuning.tile); this.world.addChild(n); this.nans.push(n);
    }
    for (const r of session.ropes) { const n = new RopeNode(r); this.world.addChild(n); this.ropeNodes.push(n); }
    this.effects.zPosition = 40; this.world.addChild(this.effects);
    this.pomNode.effectsLayer = this.effects; this.pomNode.zPosition = 30;
    this.world.addChild(this.pomNode);
    this.router.audio?.playMusic(d.music);
    if (session.actors.some(a => a instanceof OldDrift)) {
      const star = sprite(EnemyArt.treeStar(false), { size: S(140, 140) });
      star.position = P(session.map.pixelWidth / 2, session.map.pixelHeight - 130);
      star.zPosition = 5; this.world.addChild(star); this.treeStar = star;
    }
    this.syncVisuals([], 0);
  }

  /// After the last hit: Pom walks to Old Drift, gives him a present, and the treetop star lights up.
  victoryInput(dt) {
    const inp = this.router.blankInput();
    const star = this.session.actors.find(a => a instanceof CrookedStar);
    if (star) return this.healing(star, dt);
    const vt = this.victoryT, drift = this.session.actors.find(a => a.kind === 'oldDrift');
    if (vt == null || !drift) return inp;
    this.victoryT = vt + dt;
    const pom = this.session.pom.body.box;
    const dx = drift.box.center.x - pom.center.x;
    if (abs(dx) > 1.2 * Tuning.tile) inp.moveX = dx > 0 ? 0.55 : -0.55;
    if (vt < 1.0 && vt + dt >= 1.0) {
      const gift = sprite(PropArt.present(1).texture, { size: S(56, 58) });
      gift.position = P(pom.center.x, pom.maxY + 20); gift.zPosition = 45;
      this.world.addChild(gift); this.presentNode = gift;
      const target = P(drift.box.center.x, drift.box.minY + 40);
      gift.run(A.sequence([A.group([A.moveTo(target.x, target.y, 0.8), A.rotateBy(Math.PI * 2, 0.8)]), A.scaleTo(1.3, 0.15), A.scaleTo(1, 0.15)]));
      this.router.audio?.play('menuSelect');
    }
    if (vt < 2.0 && vt + dt >= 2.0 && this.treeStar) {
      const st = this.treeStar;
      st.texture = EnemyArt.treeStar(true);
      st.run(A.sequence([A.scaleTo(1.35, 0.2), A.scaleTo(1, 0.25)]));
      st.run(A.repeatForever(A.sequence([A.fadeAlphaTo(0.8, 0.5), A.fadeAlphaTo(1, 0.5)])));
      this.sparkleBurst(new Vec2(st.position.x, st.position.y), Palette.gold);
      this.router.audio?.play('ornament');
    }
    return inp;
  }

  /// After the last set: the star sinks down, Pom ties his scarf round the crack, and it shines.
  healing(star, dt) {
    const inp = this.router.blankInput(), vt = this.victoryT; if (vt == null) return inp;
    this.victoryT = vt + dt;
    const dx = star.box.center.x - this.session.pom.body.box.center.x;
    inp.moveX = abs(dx) > 1.4 * Tuning.tile ? (dx > 0 ? 0.6 : -0.6) : 0;
    const n = this.actorNodes.get(star);
    if (vt < 1.8 && vt + dt >= 1.8 && n) {
      const b = sprite(TreeArt.bandage(), { size: S(110, 51) }); b.position.y = -34; b.zPosition = 2; b.setScale(2.4); b.alpha = 0; n.addChild(b);
      b.run(A.group([A.scaleTo(1, 0.35), A.fadeIn(0.2)])); this.router.audio?.play('menuSelect');
    }
    if (vt < 2.6 && vt + dt >= 2.6) {
      this.router.audio?.play('ornament'); Snow.setIntensity(this.snow, 0.8);
      for (let k = 0; k < 4; k++) {
        const r = ShapeNode.circle(60); r.strokeColor = Palette.gold; r.lineWidth = 14; r.position = P(star.box.center.x, star.box.center.y); r.zPosition = 9; r.alpha = 0; this.effects.addChild(r);
        r.run(A.sequence([A.wait(k * 0.22), A.fadeAlphaTo(0.9, 0.05), A.group([A.scaleTo(14, 1.1), A.fadeOut(1.1)]), A.removeFromParent()]));
      }
      this.sparkleBurst(star.box.center, Palette.gold);
    }
    return inp;
  }

  tick(input, dt) {
    this.t += dt;
    const router = this.router, session = this.session;
    const p = this.lessonPanel;
    if (p && !this.isPausedGame) {      // Esc skips the lesson here instead of pausing
      const over = p.tick(this.anyConfirm(input), input.pausePressed, this.click ? this.cam.convertFrom(this.click, this) : null, dt, router.audio);
      if (over) { p.removeFromParent(); this.lessonPanel = null; }
      this.hud.prompt.isHidden = !over;
      const still = Object.create(session.pom); still.body = Object.create(session.pom.body); still.body.vel = Vec2.zero; this.pomNode.sync(still, [], dt);      // he stands and listens
      const n = this.nans[this.lessons.next - 1];
      n.position.y = this.lessons.lessons[this.lessons.next - 1].at[1] * Tuning.tile + (p.speaking === Speaker.nutmeg ? abs(sin(this.t * 11)) * 7 : 0);
      return;
    }
    // The little pause button at the top (clicks arrive in scene coordinates).
    let pauseClicked = false;
    if (!this.isPausedGame && this.click) {
      const q = this.cam.convertFrom(this.click, this);
      pauseClicked = hypot(q.x - HUD.pauseButton.x, q.y - HUD.pauseButton.y) < (globalThis.__pomTouch === true ? 64 : 30);   // a finger needs more room
    }
    if ((input.pausePressed || pauseClicked) && this.completeTimer == null) { this.setPaused(!this.isPausedGame); return; }
    if (this.isPausedGame) { this.pauseOverlay?.tick(input, router.input.confirmPressed, router.input.backPressed); return; }
    if (router.options.defeatBoss && this.victoryT == null && this.t > 1.0) {
      const d = session.actors.find(isBoss);
      if (d && !d.isBeaten) { d.hits = d.maxHits - 1; d.hit(session); this.handle([{ e: 'bossDefeated' }]); }
    }
    this.presses ??= new PressCarry();
    session.step(this.presses.feed(this.victoryT != null ? this.victoryInput(dt) : input, dt, session.accumulator), dt);
    const ev = session.events;
    this.handle(ev);
    const pomEvents = ev.filter(e => e.e === 'pom').map(e => e.p);
    this.syncVisuals(pomEvents, dt);
    if (!router.options.noLessons && this.completeTimer == null) {
      const l = this.lessons.due(session.pom);
      if (l) {
        const panel = new LessonPanel(l, router.input.hasController); this.cam.addChild(panel); this.lessonPanel = panel;
        this.hud.prompt.isHidden = true; router.audio?.play('menuMove');
        return;
      }
    }
    if (this.completeTimer != null) {
      this.completeTimer -= dt;
      if (this.completeTimer <= 0) { this.completeTimer = null; this.finish(); }
    }
  }

  handle(events) {
    const session = this.session;
    for (const e of events) {
      this.router.audio?.handle(e);
      switch (e.e) {
      case 'levelComplete': this.completeTimer = session.isBoss ? 1.6 : 1.2; break;
      case 'bossDefeated':
        this.victoryT = 0;
        // Clear the remaining hazards so the celebration is safe.
        for (const a of session.actors) if (['fallingIcicle', 'giantSnowball', 'gloomShard', 'gloomBeam'].includes(a.kind)) a.alive = false;
        break;
      case 'respawned':
        for (const [a, n] of this.actorNodes) if (!session.actors.includes(a)) { n.removeFromParent(); this.actorNodes.delete(a); }
        break;
      case 'pom':
        if (e.p === 'fired') { this.shake = 0.12; this.confetti(session.pom.body.box.center); }
        break;
      case 'gateOpened': this.shake = 0.2; break;
      case 'powerLost': if (this.lastPower) this.hud.prompt.powerEnded(this.lastPower, this.t); break;
      case 'bossSlam': this.shake = 0.35; break;
      case 'bossHit': this.shake = 0.25; break;
      case 'healed': this.sparkleBurst(session.pom.body.box.center, Palette.candyRed); break;
      case 'ornament': case 'collected': this.sparkleBurst(session.pom.body.box.center, Palette.gold); break;
      case 'enemyDefeated': this.sparkleBurst(session.pom.body.box.center, Color.WHITE); break;
      }
    }
    if (events.some(e => e.e === 'pom' && e.p === 'smashed')) {
      // Find cells that changed since our copy and redraw them.
      const changed = [], old = this.tileLayer.map;
      const pc = Math.trunc(session.pom.body.box.center.x / Tuning.tile), pr = Math.trunc(session.pom.body.box.center.y / Tuning.tile);
      for (let c = pc - 4; c <= pc + 4; c++) for (let r = pr - 4; r <= pr + 4; r++) if (old.tile(c, r) === Tile.breakable && session.map.tile(c, r) === Tile.empty) changed.push([c, r]);
      this.tileLayer.update(session.map, changed);
      for (const [c, r] of changed) this.iceBurst(P((c + 0.5) * Tuning.tile, (r + 0.5) * Tuning.tile));
    }
  }

  syncVisuals(events, dt) {
    const session = this.session, cam = this.cam, t = this.t;
    this.pomNode.sync(session.pom, events, dt);
    const loaded = (session.pom.flight?.wait ?? 0) > 0;      // tucked inside a cannon
    this.pomNode.isHidden = loaded || session.pom.state.kind === 'dead' && session.deathTimer != null && Math.trunc(t * 10) % 2 === 0;
    const camX = cam.position.x, camY = cam.position.y, climb = session.def.data.climb;
    for (const a of session.actors) {
      let n = this.actorNodes.get(a);
      if (!n) { n = ActorViews.make(a, climb); this.world.addChild(n); this.actorNodes.set(a, n); }
      // Nothing to animate (or draw) well outside the view.
      const far = a.kind !== 'avalanche' && !(a instanceof Slush) && (a.box.maxX < camX - 1100 - ViewExtent.x || a.box.minX > camX + 1100 + ViewExtent.x
        || climb && (a.box.maxY < camY - 800 || a.box.minY > camY + 800 + ViewExtent.top));
      n.isPaused = far;
      if (far) { n.isHidden = true; continue; }
      n.isHidden = false;
      ActorViews.sync(n, a, t, session.time);
      if (a instanceof PowerupGift) n.alpha = session.pom.power === a.power ? 0.25 : 1;   // already yours
    }
    session.ropes.forEach((r, i) => {
      const far = abs(r.anchor.x - camX) > 1300 + ViewExtent.x || climb && abs(r.anchor.y - camY) > 1300 + ViewExtent.top;
      this.ropeNodes[i].isHidden = far;
      if (!far) this.ropeNodes[i].sync(r, t);
    });
    const bounds = { width: session.map.pixelWidth, height: session.map.pixelHeight };
    cam.position = this.camCtl.update(session.pom.body.box.center, session.pom.facing, session.pom.power === 'rocketSled', climb, bounds, dt);
    // In the plane the screen moves by itself: show exactly the part Pom has to stay inside.
    if (session.view != null) cam.position.x = session.view + Tuning.planeView / 2;
    if (this.shake > 0) {
      this.shake = max(0, this.shake - dt);
      cam.position.x += sin(t * 70) * 14 * this.shake / 0.35; cam.position.y += cos(t * 57) * 10 * this.shake / 0.35;
    }
    this.tileLayer.stream(cam.position);
    this.backdrop.scroll(cam.position);
    // Section snow (blizzards).
    let target = session.def.data.snow;
    if (session.activeSection != null) { const sn = session.def.data.sections[session.activeSection].snow; if (sn != null) target = sn; }
    if (abs(target - this.snowLevel) > 0.01) { this.snowLevel += (target - this.snowLevel) * min(1, dt * 1.5); Snow.setIntensity(this.snow, this.snowLevel); }
    this.syncDarkness(dt);
    this.hud.sync(session);
    const d = session.actors.find(isBoss);
    if (d) {
      this.hud.syncBoss(d);
      if (d instanceof OldDrift) this.cues.syncDrift(session, d, t); else if (d instanceof CrookedStar) this.cues.syncStar(session, d, t);
    }
    if (session.pom.power) this.lastPower = session.pom.power;
    this.hud.prompt.sync(session, t, this.router.input.hasController, this.lessons.current);
  }

  /// Open water round the ice floes, so the gaps read as sea rather than sky.
  seaUnderFloes() {
    const sea = new Node(); sea.zPosition = -2;
    for (const f of this.session.actors.filter(a => a instanceof IceFloe)) {
      const top = f.home.minY - 14, x0 = f.home.minX - 4 * 64, w = f.home.w + 8 * 64;
      const water = sprite({ color: hex(0x1C4E7A), size: S(w, top + 64) }); water.anchorPoint = P(0, 1);
      water.position = P(x0, top); sea.addChild(water);
      const foam = sprite({ color: hex(0x8FC7E2), size: S(w, 8) }); foam.anchorPoint = P(0, 1);
      foam.position = P(x0, top); sea.addChild(foam);
    }
    return sea;
  }

  /// Cables behind gondolas and dotted trails for stars and trains, so their routes can be read ahead of time.
  drawTracks() {
    this.trackNode.zPosition = 1; this.world.addChild(this.trackNode);
    for (const p of this.session.platforms) {
      if (p instanceof Twinkle || p instanceof Bauble) continue;
      const path = new CGPath(), n = 48;
      const lift = p instanceof Gondola || p.kind === 'cableCar' ? 93 : (p.kind === 'toyTrain' ? -22 : -10);
      for (let k = 0; k <= n; k++) {
        const h = p.trackPoint(k / n), q = P(h.x, h.y + lift);
        if (k === 0) path.move(q); else path.addLine(q);
      }
      const dotted = p.kind === 'rideStar' || p.kind === 'skyLantern';
      const line = new ShapeNode(dotted ? path.copy(0, [3, 22]) : path);
      line.strokeColor = dotted ? Palette.gold.withAlpha(0.7) : Palette.outline.withAlpha(0.75);
      line.lineWidth = dotted ? 7 : 5; line.lineCap = 'round';
      this.trackNode.addChild(line);
    }
  }

  syncDarkness(dt) {
    const data = this.session.def.data;
    if (!data.dark.length && !data.darkRows.length) return;
    const c = this.session.pom.body.box.center;
    const x = data.climb ? c.y / Tuning.tile : c.x / Tuning.tile;
    const want = (data.climb ? data.darkRows : data.dark).some(r => x >= r[0] && x < r[1]) ? 0.93 : 0;
    if (!this.darkness) { const d = sprite(UIArt.lantern(), { size: S(3000, 3000) }); d.zPosition = 60; d.alpha = want; this.world.addChild(d); this.darkness = d; }
    const d = this.darkness;
    d.alpha += (want - d.alpha) * min(1, dt * 3); d.isHidden = d.alpha < 0.01;
    d.position = P(c.x, c.y + 20); d.setScale(1 + 0.015 * sin(this.t * 9));
  }

  confetti(p) {
    for (let i = 0; i < 14; i++) {
      const s = sprite({ color: [Palette.candyRed, Palette.gold, Palette.mint, Palette.ice][i % 4], size: S(12, 8) });
      s.position = P(p.x, p.y); s.zPosition = 45; this.effects.addChild(s);
      const a = rnd(0, 2 * Math.PI), r = rnd(50, 120);
      s.run(A.sequence([A.group([A.moveBy(cos(a) * r, sin(a) * r - 30, 0.6), A.rotateBy(8, 0.6), A.fadeOut(0.6)]), A.removeFromParent()]));
    }
  }
  sparkleBurst(p, color) {
    for (let i = 0; i < 8; i++) {
      const s = sprite(PomArt.puff(), { size: S(14, 14) });
      s.color = color; s.colorBlendFactor = 1; s.position = P(p.x, p.y); s.zPosition = 45;
      this.effects.addChild(s);
      const a = rnd(0, 2 * Math.PI);
      s.run(A.sequence([A.group([A.moveBy(cos(a) * 60, sin(a) * 60, 0.4), A.fadeOut(0.4)]), A.removeFromParent()]));
    }
  }
  iceBurst(p) {
    for (let i = 0; i < 10; i++) {
      const s = sprite({ color: Palette.ice, size: S(10, 10) });
      s.position = P(p.x, p.y); s.zPosition = 45; s.zRotation = rnd(0, 3);
      this.effects.addChild(s);
      s.run(A.sequence([A.group([A.moveBy(rnd(-40, 160), rnd(-20, 140), 0.5), A.fadeOut(0.5), A.rotateBy(4, 0.5)]), A.removeFromParent()]));
    }
  }

  setPaused(on) {
    if (on === this.isPausedGame) return;
    this.isPausedGame = on;
    if (on) { const o = new PauseOverlay(this); this.cam.addChild(o); this.pauseOverlay = o; }
    else { this.pauseOverlay?.removeFromParent(); this.pauseOverlay = null; }
    this.router.touch?.setPaused(on);
  }

  finish() {
    const r = this.router, s = this.session;
    if (this.adminRun) { r.finishAdminRun(this.adminRun, s.isBoss); return; }      // testing never counts as progress
    if (this.maker) { r.finishMakerPlay(this.maker, true); return; }
    r.goResults({ levelId: this.levelId, name: s.def.data.name, peppermints: s.peppermints, totalPeppermints: s.totalPeppermints, ornaments: s.ornaments, time: s.time, boss: s.isBoss });
  }
}
