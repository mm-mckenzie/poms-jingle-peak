// Ported from Sources/Game/Scenes/MapScene.swift: level select, a snowy path with lantern nodes from worlds.json.
import { CGPath } from '../engine/cg.js';
import { P, S, R } from '../engine/geom.js';
import { Node, ShapeNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { tc } from '../engine/texture.js';
import { Palette, hex } from '../art/Palette.js';
import { UIArt, addMenuBackdrop } from '../art/UIArt.js';
import { PomNode } from '../art/PomArt.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TreeArt } from '../art/TreeArt.js';
import { NorthArt } from '../art/NorthArt.js';
import { PropArt } from '../art/PropArt.js';
import { GameScene } from './GameScene.js';
import { CornerButtons, WhatsNewCard, LessonCard } from './TitleParts.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
const { abs, min } = Math;

export class MapArt {
    static mountain() {
        let mtn = tc.sprite("map.mountain", { size: S(1280, 720), anchor: P(0, 0) }, ((c) => {
            let p = new CGPath()
            p.move(P(-40, 0)); p.addLine(P(560, 640)); p.addLine(P(640, 690))
            p.addLine(P(720, 650)); p.addLine(P(1320, 0)); p.close()
            c.fillStroke(p, { fill: hex(0x5D6FA6), width: 6 })
            let cap = new CGPath()
            cap.move(P(430, 500)); cap.addLine(P(560, 640)); cap.addLine(P(640, 690))
            cap.addLine(P(720, 650)); cap.addLine(P(850, 510))
            for (let x = 850.0; x >= 430; x += -30) { cap.addLine(P(x, 500 + (Math.trunc(x / 30) % 2 == 0 ? -14 : 8))) }
            cap.close()
            c.fillStroke(cap, { fill: Palette.snowWhite, width: 5 })
            // the giant tree on the summit
            c.poly([P(610, 680), P(670, 680), P(640, 716)], { fill: Palette.pine, width: 3 })
        }))
        mtn.zPosition = 1; return mtn
    }

    /// The road north: the frozen sea, the tundra under the northern lights, and Santa's workshop at the Pole.
    static north() {
        let n = tc.sprite("map.north", { size: S(1280, 720), anchor: P(0, 0) }, ((c) => {
            for (const [i, col] of NorthArt.auroraColors.entries()) {                          // the aurora
                let p = new CGPath(), y = 600.0 + (i) * 26
                p.move(P(80, y)); p.addCurve(P(1240, y + 40), P(420, y + 90), P(820, y - 80))
                c.addPath(p); c.setStrokeColor(col.withAlpha(0.45)); c.setLineWidth(18); c.strokePath()
            }
            let sea = new CGPath(); sea.move(P(-40, -10)); sea.addLine(P(-40, 300))
            sea.addCurve(P(1320, 260), P(400, 280), P(900, 200)); sea.addLine(P(1320, -10)); sea.close()
            c.fillStroke(sea, { fill: hex(0x2C5E8A), width: 6 })
            for (const [x, y, w] of [[90.0, 120.0, 90.0], [230, 70, 70], [360, 150, 80], [520, 90, 100], [700, 140, 70], [880, 80, 90]]) {     // floes
                c.ellipse(R(x, y, w, w * 0.3), { fill: hex(0xDDEFFA), width: 4 })
            }
            let land = new CGPath(); land.move(P(-40, 250)); land.addCurve(P(1320, 300), P(300, 420), P(800, 300))
            land.addLine(P(1320, 560)); land.addCurve(P(-40, 470), P(900, 600), P(300, 440)); land.close()
            c.fillStroke(land, { fill: hex(0xD3D7E6), width: 6 })
            let pole = new CGPath(); pole.move(P(600, 480)); pole.addCurve(P(1320, 470), P(800, 620), P(1100, 640))
            pole.addLine(P(1320, 300)); pole.addCurve(P(600, 480), P(1000, 330), P(760, 380)); pole.close()
            c.fillStroke(pole, { fill: Palette.snowWhite, width: 6 })
            let x = 1060.0, y = 520.0                                                           // Santa's workshop
            c.roundRect(R(x, y, 170, 96), 6, { fill: Palette.candyRed })
            c.poly([P(x - 16, y + 92), P(x + 186, y + 92), P(x + 85, y + 158)], { fill: Palette.snowWhite })
            c.roundRect(R(x + 66, y, 38, 58), 10, { fill: Palette.wood })
            for (const k of [18.0, 122]) { c.roundRect(R(x + k, y + 40, 30, 30), 4, { fill: Palette.windowGlow }) }
            c.line(P(x + 210, y), P(x + 210, y + 120), { color: Palette.outline, width: 9 })     // the North Pole itself
            c.line(P(x + 210, y), P(x + 210, y + 120), { color: Palette.scarfWhite, width: 5 })
            c.circle(P(x + 210, y + 126), 9, { fill: Palette.gold, width: 3 })
            let px = 640.0, py = 330.0                                                         // the mail plane, waiting
            c.roundRect(R(px, py, 80, 22), 11, { fill: Palette.candyRed, width: 4 })
            c.roundRect(R(px + 24, py - 8, 36, 10), 5, { fill: hex(0xC02A3A), width: 3 })
            c.poly([P(px + 4, py + 18), P(px - 4, py + 38), P(px + 16, py + 22)], { fill: Palette.candyRed, width: 3 })
        }))
        n.zPosition = 1; return n
    }

    /// Gentle snowy hills rising to Nan's schoolhouse.
    static schoolyard() {
        let s = tc.sprite("map.school", { size: S(1280, 720), anchor: P(0, 0) }, ((c) => {
            let back = new CGPath(); back.move(P(-40, -10)); back.addLine(P(-40, 250))
            back.addCurve(P(1320, 440), P(420, 420), P(820, 250)); back.addLine(P(1320, -10)); back.close()
            c.fillStroke(back, { fill: hex(0x6477B0), width: 6 })
            // the schoolhouse
            let x = 1010.0, y = 420.0
            c.roundRect(R(x, y, 190, 110), 6, { fill: Palette.candyRed })
            c.poly([P(x - 18, y + 106), P(x + 208, y + 106), P(x + 95, y + 178)], { fill: Palette.snowWhite })
            c.roundRect(R(x + 78, y + 158, 34, 44), 4, { fill: Palette.wood })
            c.circle(P(x + 95, y + 176), 10, { fill: Palette.gold, width: 3 })
            c.poly([P(x + 68, y + 200), P(x + 122, y + 200), P(x + 95, y + 228)], { fill: Palette.snowWhite, width: 4 })
            c.roundRect(R(x + 76, y, 38, 62), 12, { fill: Palette.wood })
            for (const k of [22.0, 134]) { c.roundRect(R(x + k, y + 42, 34, 34), 4, { fill: Palette.windowGlow }) }
            let front = new CGPath(); front.move(P(-40, -10)); front.addLine(P(-40, 170))
            front.addCurve(P(1320, 420), P(300, 330), P(860, 180)); front.addLine(P(1320, -10)); front.close()
            c.fillStroke(front, { fill: hex(0x8EA2D6), width: 6 })
            for (const [px, py, h] of [[250.0, 330.0, 70.0], [320, 340, 54], [700, 335, 66], [860, 330, 210]]) {      // the last is the climbing class's tree
                for (let k = 0; k < 3; k++) { let w = h * 0.5 - (k) * h * 0.12, b = py + (k) * h * 0.3; c.poly([P(px - w, b), P(px + w, b), P(px, b + h * 0.6)], { fill: Palette.pine, width: 3 }) }
            }
        }))
        s.zPosition = 1; return s
    }
}


export class MapScene extends GameScene {
  static workshop = 'santas-workshop';
  static workshopAt = P(1150, 430);
  static switchAt = P(640, 76);
  static backButton = P(90, 675);
  constructor(router) {
    super(router);
    this.ids = []; this.points = []; this.index = 0;
    this.pom = new PomNode(); this.pomState = new Pom(Vec2.zero);
    this.nameLabel = null; this.lastAxis = null; this.mapPos = null; this.land = new Node(); this.switcher = null; this.lastUp = null;
    this.hintText = null;
  }
  get manifest() { return this.router.manifest; }
  get world() { return this.router.mapWorld ?? 0; }
  unlocked(i) { return this.ids[i] === MapScene.workshop || this.router.save.isUnlocked(this.ids[i], this.manifest); }

  didMove() {
    const r = this.router;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'ridge');
    this.addChild(this.land);
    const fx = new Node(); fx.zPosition = 9; this.addChild(fx);
    this.pom.effectsLayer = fx; this.pom.setScale(0.8); this.pom.zPosition = 10;
    this.addChild(this.pom);
    this.pomState.body.onGround = true;
    this.setHint();
    const back = UIArt.button('Title', 24, { size: S(130, 50) });
    back.position = MapScene.backButton; back.zPosition = 20; this.addChild(back);
    this.corner = new CornerButtons(r, true); this.addChild(this.corner);
    this.card = new WhatsNewCard(r); this.addChild(this.card);
    this.lessonCard = new LessonCard(r); this.addChild(this.lessonCard);
    const m = this.manifest;
    if (m && m.worlds.length) {
      if (r.mapWorld == null) r.mapWorld = (r.lastLevelPlayed ? m.place(r.lastLevelPlayed)?.world : null) ?? r.save.homeWorld(m);
      const seen = r.save.visibleWorlds(m);
      this.showWorld(seen.includes(r.mapWorld) ? r.mapWorld : r.save.homeWorld(m), 0);
    }
    r.audio?.playMusic('map');
  }
  setHint() {
    const pad = this.router.input.hasController, touch = globalThis.__pomTouch === true;
    const text = pad ? 'Stick ← →: choose    ↑ ↓: switch world    Ⓐ: play' : (touch ? 'Tap a lantern to choose it, and again to play' : '← → choose    ↑ ↓ switch world    Enter: play    or click');
    if (text === this.hintText) return;
    this.hint?.removeFromParent();
    this.hint = UIArt.label(text, { size: 22 }); this.hint.position = P(640, 24); this.hint.zPosition = 20; this.addChild(this.hint); this.hintText = text;
  }

  /// Draws one world's map. `slide`: which side it comes in from.
  showWorld(w, slide) {
    const m = this.manifest, r = this.router, save = r.save;
    r.mapWorld = w;
    this.land.removeAllChildren(); this.land.removeAllActions();
    // Lessons for a world that is still a secret are left out, like the world itself.
    const world = m.worlds[w];
    const levels = world.levels.filter(l => !world.isTutorial || save.isUnlocked(l.id, m));
    const done = levels.map(l => save.data.levels[l.id]?.cleared === true);
    this.land.addChild(world.isTutorial ? MapArt.schoolyard() : (world.id === 'w2' ? TreeArt.map(done.slice(0, -1), done[done.length - 1] === true) : (world.id === 'w3' ? MapArt.north() : MapArt.mountain())));
    this.ids = levels.map(l => l.id);
    this.points = levels.map(l => P(140 + l.map[0] * 1000, 90 + l.map[1] * 560));
    if (world.id === 'w3' && save.data.questGiven) { this.ids.push(MapScene.workshop); this.points.push(P(MapScene.workshopAt.x, MapScene.workshopAt.y)); }
    // Dotted path
    if (this.points.length > 1) {
      const path = new CGPath(); path.move(this.points[0]);
      for (let i = 1; i < this.points.length; i++) {
        const a = this.points[i - 1], b = this.points[i];
        path.addQuadCurve(b, P((a.x + b.x) / 2 + 60, (a.y + b.y) / 2 - 40));
      }
      const line = new ShapeNode(path.copy(0, [14, 12])); line.strokeColor = Palette.scarfWhite; line.lineWidth = 7; line.zPosition = 2;
      this.land.addChild(line);
    }
    this.ids.forEach((id, i) => {
      const pt = this.points[i];
      if (id === MapScene.workshop) {
        const t = save.ornamentTally(m), sign = sprite(PropArt.wreathSign().texture, { size: S(96, 110) });
        sign.anchorPoint = P(0.5, 0); sign.position = P(pt.x, pt.y); sign.zPosition = 3; this.land.addChild(sign);
        const tally = UIArt.label(save.data.rewardsUnlocked ? `★ ${t.have}/${t.total} ✓` : `★ ${t.have}/${t.total}`, { size: 24, color: Palette.gold });
        tally.position = P(pt.x, pt.y - 26); tally.zPosition = 4; this.land.addChild(tally);
        return;
      }
      const rec = save.data.levels[id];
      const node = sprite(EnemyArt.checkpoint(rec?.cleared === true), { size: S(48, 105) });
      node.anchorPoint = P(0.5, 0); node.position = P(pt.x, pt.y); node.zPosition = 3;
      node.alpha = this.unlocked(i) ? 1 : 0.45;
      this.land.addChild(node);
      const orn = UIArt.label(`★ ${rec?.ornaments?.length ?? 0}/3`, { size: 22, color: Palette.gold });
      orn.position = P(pt.x + 62, pt.y + 20); orn.zPosition = 4;
      if (this.unlocked(i)) this.land.addChild(orn);
    });
    this.index = save.startLevel(w, m);
    if (r.lastLevelPlayed) { const i = this.ids.indexOf(r.lastLevelPlayed); if (i >= 0) this.index = i; }
    this.mapPos = null;
    if (slide !== 0) { this.land.position.x = slide * 160; this.land.alpha = 0; this.land.run(A.group([A.moveToX(0, 0.2), A.fadeIn(0.2)])); }
    this.showSwitcher(); this.updateName();
  }

  /// The world on show and its neighbour `d` steps away, among those that aren't secret.
  neighbour(d) {
    const seen = this.router.save.visibleWorlds(this.manifest).filter(w => d > 0 ? w > this.world : w < this.world);
    if (!seen.length) return null;
    return seen.reduce((a, b) => abs(b - this.world) < abs(a - this.world) ? b : a);
  }
  /// ◀ World name ▶ along the bottom. An arrow with nowhere to go is left out.
  showSwitcher() {
    const m = this.manifest;
    this.switcher?.removeFromParent();
    const n = new Node(); n.position = P(MapScene.switchAt.x, MapScene.switchAt.y); n.zPosition = 20;
    n.addChild(UIArt.button(m.worlds[this.world].name, 28, { size: S(400, 54), color: Palette.navy }));
    for (const [d, text] of [[-1, '◀'], [1, '▶']]) {
      let name;
      const w = this.neighbour(d);
      if (w != null) name = m.worlds[w].name; else if (d > 0 && this.makerNext) name = 'Maker World'; else continue;
      const b = UIArt.button(text, 28, { size: S(70, 54) }); b.position.x = d * 245; n.addChild(b);
      const l = UIArt.label(name, { size: 20, color: Palette.gold }); l.position.x = d * 385; n.addChild(l);
    }
    this.addChild(n); this.switcher = n;
  }
  /// Santa's reward: Maker World comes after the last world.
  get makerNext() { return this.router.save.data.rewardsUnlocked && this.neighbour(1) == null; }
  /// Past the last world comes the first again (or Maker World, once it's open).
  changeWorld(d) {
    const r = this.router;
    if (d > 0 && this.makerNext) { r.audio?.play('menuMove'); r.goMakerMap(); return; }
    const seen = r.save.visibleWorlds(this.manifest);
    if (seen.length <= 1) return;
    const w = this.neighbour(d) ?? (d > 0 ? seen[0] : seen[seen.length - 1]);
    if (w == null) return;
    r.audio?.play('menuMove'); this.pomState.facing = d;
    this.showWorld(w, d);
  }

  updateName() {
    this.nameLabel?.removeFromParent();
    if (!this.ids.length) return;
    const id = this.ids[this.index];
    const name = id === MapScene.workshop ? "Santa's Workshop" : (this.router.level(id)?.data.name ?? id);
    const l = UIArt.label(`${this.index + 1}. ${name}`, { size: 44, color: Palette.scarfWhite });
    l.position = P(640, 670); l.zPosition = 20;
    this.addChild(l); this.nameLabel = l;
  }
  /// The unlocked level whose lantern is under a point.
  levelAt(p) {
    const m = this.manifest;
    const i = this.points.findIndex((pt, i) => abs(p.x - pt.x - 15) < 62 && p.y > pt.y - 22 && p.y < pt.y + 112 && (this.ids[i] === MapScene.workshop || this.router.save.isUnlocked(this.ids[i], m)));
    return i >= 0 ? i : null;
  }
  play() {
    if (!this.unlocked(this.index)) return;
    const r = this.router;
    r.audio?.play('menuSelect');
    if (this.ids[this.index] === MapScene.workshop) { r.lastLevelPlayed = MapScene.workshop; r.goSantasList(); } else r.startLevel(this.ids[this.index]);
  }

  tick(input, dt) {
    const r = this.router, click = this.click;
    this.setHint();
    if (this.card.tick(r.input.confirmPressed || input.jumpPressed, input.pausePressed, click, dt)) return;
    const lc = this.lessonCard.tick(r.input.confirmPressed || input.jumpPressed, input.pausePressed, click, dt);
    if (lc === 'busy') return;
    if (lc !== 'none') {
      const w = this.manifest.place(lc.show)?.world;
      if (w != null) { r.lastLevelPlayed = lc.show; this.pomState.facing = -1; this.showWorld(w, -1); }
      return;
    }
    if (this.corner.tick(click)) return;
    const up = input.moveY > 0.5 ? 1 : (input.moveY < -0.5 ? -1 : 0);
    if (up !== 0 && this.lastUp != null && up !== this.lastUp) { this.lastUp = up; this.changeWorld(up); return; }
    this.lastUp = up;
    if (click && abs(click.y - MapScene.switchAt.y) < 30) {
      const x = click.x - MapScene.switchAt.x;
      for (const d of [-1, 1]) if (abs(x - d * 330) < 130 && (this.neighbour(d) != null || d > 0 && this.makerNext)) { this.changeWorld(d); return; }     // the arrow or the name beside it
    }
    if (this.points.length) {
      const target = this.points[this.index];
      this.pom.sync(this.pomState, [], dt);
      const goal = P(target.x - 34, target.y);
      if (!this.mapPos) this.mapPos = goal;
      const k = min(1, dt * 8);
      this.mapPos = P(this.mapPos.x + (goal.x - this.mapPos.x) * k, this.mapPos.y + (goal.y - this.mapPos.y) * k);
      this.pom.position = P(this.mapPos.x, this.mapPos.y);
    }
    const axis = input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0);
    if (axis !== 0 && this.lastAxis != null && axis !== this.lastAxis) {
      const ni = this.index + axis;
      if (ni >= 0 && ni < this.ids.length && (this.ids[ni] === MapScene.workshop || r.save.isUnlocked(this.ids[ni], this.manifest))) {
        this.index = ni; r.audio?.play('menuMove'); this.updateName();
        this.pomState.facing = axis;
      }
    }
    this.lastAxis = axis;
    // A mouse only has to point at a lantern; on a touch screen the first tap chooses it and the second plays.
    const touch = globalThis.__pomTouch === true;
    if (!touch && this.pointer) { const i = this.levelAt(this.pointer); if (i != null && i !== this.index) { this.pomState.facing = i > this.index ? 1 : -1; this.index = i; r.audio?.play('menuMove'); this.updateName(); } }
    if (click) {
      if (abs(click.x - MapScene.backButton.x) < 65 && abs(click.y - MapScene.backButton.y) < 25) { r.goTitle(); return; }
      const i = this.levelAt(click);
      if (i != null) {
        if (i !== this.index) { this.pomState.facing = i > this.index ? 1 : -1; this.index = i; r.audio?.play('menuMove'); this.updateName(); return; }
        this.play(); return;
      }
    }
    if ((r.input.confirmPressed || input.jumpPressed) && this.ids.length) this.play();
    else if (input.pausePressed) r.goTitle();
  }
}
