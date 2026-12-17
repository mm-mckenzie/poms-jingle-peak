// Ported from Sources/Game/Scenes/{ResultsScene,CreditsScene}.swift: results, the endings, the credits and Santa's List.
import { P, S, R, rnd } from '../engine/geom.js';
import { Node, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { tc } from '../engine/texture.js';
import { Palette } from '../art/Palette.js';
import { UIArt, addMenuBackdrop } from '../art/UIArt.js';
import { Snow } from '../art/Snow.js';
import { PomArt, PomNode } from '../art/PomArt.js';
import { StoryArt } from '../art/StoryArt.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TreeArt } from '../art/TreeArt.js';
import { PropArt } from '../art/PropArt.js';
import { GameScene } from './GameScene.js';
import { CutsceneScene } from './CutsceneScene.js';
import { Credits, Story } from '../../core/Story.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
const { abs } = Math;
const touch = () => globalThis.__pomTouch === true;

export class ResultsScene extends GameScene {
  constructor(router, result) { super(router); this.result = result; this.t = 0; }
  didMove() {
    const result = this.result, r = this.router;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'village');
    const add = (n, x, y) => { n.position = P(x, y); n.zPosition = 11; this.addChild(n); return n; };
    const p = UIArt.panel(S(820, 520)); p.position = P(640, 370); p.zPosition = 10; this.addChild(p);
    const tree = result.levelId.startsWith('w2');
    add(UIArt.label(result.levelId === 'w2-7' ? 'The star shines!' : (tree ? 'Lights on!' : 'Delivered!'), { size: 64, color: Palette.gold }), 640, 560);
    add(UIArt.label(result.name, { size: 38 }), 640, 490);
    add(sprite(EnemyArt.peppermint(), { size: S(48, 48) }), 470, 405);
    add(UIArt.label(`${result.peppermints} / ${result.totalPeppermints}`, { size: 40 }), 600, 405);
    const m = Math.trunc(result.time / 60), s = Math.trunc(result.time) % 60;
    add(UIArt.label(`Time ${m}:${String(s).padStart(2, '0')}`, { size: 40 }), 870, 405);
    for (let i = 0; i < 3; i++) {
      const o = sprite(EnemyArt.ornament(), { size: S(84, 96) });
      const has = result.ornaments.has(i);
      o.alpha = has ? 1 : 0.2;
      if (has) { o.setScale(0.1); o.run(A.sequence([A.wait(0.3 + i * 0.25), A.scaleTo(1, 0.25)])); }
      add(o, 540 + i * 100, 290);
    }
    add(UIArt.label(touch() ? 'Tap to continue' : 'Enter, Ⓐ or click to continue', { size: 30 }), 640, 170);
    r.audio?.playMusic('map');
    r.audio?.play('ornament');
  }
  tick(input, dt) {
    this.t += dt;
    if (!(this.t > 0.5)) return;
    if (this.anyConfirm(input)) {
      const r = this.router, id = this.result.levelId;
      r.audio?.play('menuSelect');
      if (this.result.boss) r.goEnding(id.startsWith('w3') ? 3 : (id.startsWith('w2') ? 2 : 1)); else r.goMap();
    }
  }
}

export class EndingScene extends GameScene {
  static treeText = 'The crack is wrapped up warm in a stripy scarf, and the star shines gold again. Old Drift said sorry, and the star said thank you. Thanks for playing!';
  static santaText = 'Santa is himself again! The workshop hums, the toy soldiers march, and the sleigh is packed. Christmas is coming, all the way from the North Pole to Jingle Peak.';
  static text = "Old Drift got his very first present! The great tree lights up and everyone on Jingle Peak has a merry Christmas. But what's that flicker up on the star…?";
  constructor(router, world, then) { super(router); this.world = world; this.then = then; this.pom = new PomNode(); this.pomState = new Pom(Vec2.zero); this.t = 0; }
  didMove() {
    const world = this.world;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'treetop');
    // Big lit tree
    const tree = tc.sprite('end.tree', { size: S(420, 560), anchor: P(0.5, 0) }, c => {
      c.roundRect(R(190, 0, 40, 60), 6, { fill: Palette.wood });
      for (let k = 0; k < 4; k++) {
        const by = 50 + k * 110, bw = 400 - k * 85;
        c.poly([P(210 - bw / 2, by), P(210 + bw / 2, by), P(210, by + 170)], { fill: Palette.pine });
        for (let j = 0; j < 6; j++) {
          const x = 210 - bw / 2 + 30 + j * (bw - 60) / 5, y = by + 20 + (j % 2) * 18;
          const col = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint][(j + k) % 4];
          c.glow(P(x, y), 16, { color: col, alpha: 0.9 }); c.circle(P(x, y), 7, { fill: col, width: 2 });
        }
      }
      c.glow(P(210, 520), 60, { color: Palette.gold, alpha: 0.9 });
      c.poly([P(210, 556), P(220, 532), P(246, 528), P(226, 512), P(232, 486), P(210, 500), P(188, 486), P(194, 512), P(174, 528), P(200, 532)], { fill: Palette.gold, width: 3 });
    });
    tree.position = P(640, 60); tree.zPosition = 5; this.addChild(tree);
    if (world === 3) {
      const santa = StoryArt.santa(false); santa.position = P(930, 60); santa.xScale = -1; santa.zPosition = 8; this.addChild(santa);
      santa.run(A.repeatForever(A.sequence([A.scaleYTo(1.04, 0.5), A.scaleYTo(1, 0.5)])));
    }
    if (world >= 2) {
      const star = sprite(TreeArt.star(5), { size: S(170, 170) }); star.position = P(645, 588); star.zPosition = 6; this.addChild(star);
      const b = sprite(TreeArt.bandage(), { size: S(85, 39) }); b.position.y = -26; b.zPosition = 1; star.addChild(b);
      star.run(A.repeatForever(A.sequence([A.scaleTo(1.06, 0.9), A.scaleTo(1, 0.9)])));
      const nan = StoryArt.nutmeg(); nan.position = P(world === 3 ? 1170 : 1010, 60); nan.xScale = -1; nan.zPosition = 8; this.addChild(nan);
    }
    const drift = sprite(EnemyArt.oldDrift(3), { size: S(220, 174) });
    drift.position = P(world === 3 ? 1130 : 1010, 470); drift.zPosition = 6;
    drift.run(A.repeatForever(A.sequence([A.moveBy(0, 12, 1.2), A.moveBy(0, -12, 1.2)])));
    this.addChild(drift);
    if (world === 1) { const gift = sprite(PropArt.present(0).texture, { size: S(60, 62) }); gift.position = P(950, 380); gift.zPosition = 7; this.addChild(gift); }
    const fx = new Node(); fx.zPosition = 8; this.addChild(fx);
    this.pom.effectsLayer = fx; this.pom.setScale(1.4); this.pom.position = P(330, 60); this.pom.zPosition = 8; this.addChild(this.pom);
    this.pomState.body.onGround = true;
    const p = UIArt.panel(S(560, 260)); p.position = P(300, 560); p.zPosition = 20; this.addChild(p);
    const tx = UIArt.paragraph(world === 3 ? EndingScene.santaText : (world === 2 ? EndingScene.treeText : EndingScene.text), { size: 28, width: 480 }); tx.position = P(300, 565); tx.zPosition = 21; this.addChild(tx);
    this.router.audio?.playMusic('ending');
    for (let i = 0; i < 12; i++) {
      const s = sprite(PomArt.puff(), { size: S(18, 18) });
      s.color = [Palette.gold, Palette.candyRed, Palette.ice][i % 3]; s.colorBlendFactor = 1;
      s.position = P(640 + rnd(-180, 180), rnd(120, 560)); s.zPosition = 9;
      s.run(A.repeatForever(A.sequence([A.fadeAlphaTo(0.2, rnd(0.5, 1.2)), A.fadeAlphaTo(1, 0.6)])));
      this.addChild(s);
    }
  }
  tick(input, dt) {
    this.t += dt;
    this.pom.sync(this.pomState, [], dt); this.pom.position = P(330, 60);
    if (this.t > 1.0 && this.anyConfirm(input)) { this.router.audio?.play('menuSelect'); this.then(); }
  }
}

/// The credits roll up the screen after Santa is freed. The first time they play to the end; after that they can be skipped.
export class CreditsScene extends GameScene {
  static speed = 60; static gap = 58;
  constructor(router, skippable, then) { super(router); this.then = then; this.skippable = skippable; this.roll = new Node(); this.t = 0; this.finished = false; }
  get rollHeight() { return Credits.lines.length * CreditsScene.gap; }
  didMove() {
    const r = this.router;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'aurora');
    const snow = Snow.layers(0.4, { size: this.size }); snow.zPosition = 30; this.addChild(snow);
    this.roll.position = P(640, -40); this.roll.zPosition = 20; this.addChild(this.roll);
    Credits.lines.forEach((line, i) => {
      if (!line) return;
      const big = i === 0, made = line.startsWith('Made ');
      const l = UIArt.label(line, { size: big ? 56 : (made ? 40 : 32), color: big || made ? Palette.gold : Palette.scarfWhite });
      l.position.y = -i * CreditsScene.gap; this.roll.addChild(l);
    });
    const pom = new PomNode(); pom.setScale(1.1); pom.position = P(640, -this.rollHeight - 220); this.roll.addChild(pom);
    const p = new Pom(Vec2.zero); p.body.onGround = true; pom.sync(p, [], 0);
    if (this.skippable) {
      const hint = UIArt.label(r.input.hasController ? 'Ⓐ: skip' : (touch() ? 'Tap: skip' : 'Enter: skip'), { size: 21, color: Palette.gold });
      hint.position = P(1180, 30); hint.zPosition = 40; this.addChild(hint);
    }
    r.audio?.playMusic('ending');
  }
  tick(input, dt) {
    if (this.finished) return;
    this.t += dt;
    this.roll.position.y = -40 + this.t * CreditsScene.speed;
    const over = this.roll.position.y > this.rollHeight + 720 + 120;
    const skip = this.skippable && this.t > 0.5 && (this.anyConfirm(input) || input.pausePressed);
    if (over || skip) {
      this.finished = true;
      this.router.save.data.creditsSeen = true; this.router.save.save();
      this.then();
    }
  }
}

/// Santa's List: every golden ornament in the three story worlds, what's still missing, and the hand-over.
export class SantaListScene extends GameScene {
  static backAt = P(90, 675);
  constructor(router) { super(router); this.takeAt = null; this.t = 0; }
  didMove() {
    const r = this.router, m = r.manifest;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'santa');
    const tally = r.save.ornamentTally(m), save = r.save.data;
    const add = (n, x, y, z = 20) => { n.position = P(x, y); n.zPosition = z; this.addChild(n); return n; };
    add(UIArt.button('Map', 24, { size: S(130, 50) }), SantaListScene.backAt.x, SantaListScene.backAt.y);
    add(UIArt.label("Santa's List", { size: 54, color: Palette.gold }), 640, 664);
    add(UIArt.paragraph("Santa wants every golden ornament from Jingle Peak, the Great Tree and the Road North (3 in every level; Snowman School's don't count).", { size: 22, width: 1000 }), 640, 606);
    add(UIArt.label(`★ ${tally.have} / ${tally.total}`, { size: 46, color: tally.have === tally.total ? Palette.gold : Palette.scarfWhite }), 640, 540);
    m.worlds.filter(w => !w.isTutorial).forEach((w, k) => {
      const x = 230 + k * 410;
      add(UIArt.panel(S(390, 380)), x, 300, 10);
      add(UIArt.label(w.name, { size: 26, color: Palette.gold }), x, 462);
      w.levels.forEach((l, i) => {
        const got = new Set((save.levels[l.id]?.ornaments ?? []).filter(o => o >= 0 && o < 3)).size;
        const levelName = r.level(l.id)?.data.name ?? l.id;
        const y = 420 - i * 40;
        add(UIArt.label(`${i + 1}. ${levelName}`, { size: 20, color: got === 3 ? Palette.mint : Palette.scarfWhite }), x - 40, y);
        add(UIArt.label('★'.repeat(got) + '☆'.repeat(3 - got), { size: 22, color: Palette.gold }), x + 145, y);
      });
    });
    let foot;
    if (save.rewardsUnlocked) foot = UIArt.paragraph('Santa has all 66! Your rewards: Maker World on the map, and the Admin Panel on the title screen.', { size: 24, width: 1100 });
    else if (tally.have === tally.total) {
      foot = UIArt.button('Take them to Santa!', 32, { size: S(420, 64), color: Palette.holly });
      this.takeAt = R(640 - 210, 70 - 32, 420, 64);
    } else {
      const left = tally.total - tally.have;
      foot = UIArt.paragraph(`Find ${left} more golden ornament${left === 1 ? '' : 's'}, then come back to Santa's Workshop. The ☆ show where they're hiding.`, { size: 24, width: 1100 });
    }
    add(foot, 640, 70);
    r.audio?.playMusic('map');
  }
  tick(input, dt) {
    this.t += dt;
    if (!(this.t > 0.3)) return;
    const c = this.click, r = this.router, b = SantaListScene.backAt;
    if (c && abs(c.x - b.x) < 65 && abs(c.y - b.y) < 25) { this.leave(); return; }
    if (input.pausePressed) { this.leave(); return; }
    const t = this.takeAt;
    if (t && ((c && c.x >= t.x && c.x <= t.x + t.width && c.y >= t.y && c.y <= t.y + t.height) || r.input.confirmPressed || input.jumpPressed)) { this.take(); return; }
    if (!t && (r.input.confirmPressed || input.jumpPressed)) this.leave();
  }
  leave() { this.router.audio?.play('menuSelect'); this.router.goMap(); }
  take() {
    const r = this.router;
    if (!r.save.handOver(r.manifest)) return;
    r.audio?.play('ornament');
    r.show(new CutsceneScene(r, Story.handOver, () => r.goSantasList()));
  }
}
