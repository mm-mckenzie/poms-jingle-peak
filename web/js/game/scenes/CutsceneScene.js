// Ported from Sources/Game/Scenes/CutsceneScene.swift: plays a conversation from Story, then whatever comes next.
// Enter / Space / Ⓐ / click / tap: next. Esc / Menu / the button: skip.
import { P, S } from '../engine/geom.js';
import { Node, ShapeNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette } from '../art/Palette.js';
import { Theme } from '../art/Theme.js';
import { Backdrop } from '../art/BackdropArt.js';
import { Snow } from '../art/Snow.js';
import { UIArt } from '../art/UIArt.js';
import { PomNode } from '../art/PomArt.js';
import { StoryArt } from '../art/StoryArt.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TreeArt } from '../art/TreeArt.js';
import { PropArt } from '../art/PropArt.js';
import { TalkText } from '../views/LevelParts.js';
import { GameScene } from './GameScene.js';
import { Speaker, StoryPlayer } from '../../core/Story.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
const { sin, cos, abs, min, max } = Math;
const FLOOR = 236;

export class CutsceneScene extends GameScene {
  static skipAt = P(1165, 672);
  static driftHome = P(960, 470);
  constructor(router, story, then) {
    super(router);
    this.then = then; this.player = new StoryPlayer(story);
    this.boss = !story.lines.some(l => l.who === Speaker.nutmeg);
    this.pom = new PomNode(); this.pomState = new Pom(Vec2.zero);
    this.nutmeg = StoryArt.nutmeg();
    this.drift = sprite(EnemyArt.oldDrift(0), { size: S(264, 209) });
    this.star = sprite(EnemyArt.treeStar(true), { size: S(70, 70) });
    this.santa = null; this.peak = null; this.stage = new Node(); this.words = new TalkText(1000); this.nameTag = null;
    this.cued = -1; this.t = 0; this.shake = 0; this.finished = false;
  }
  /// The boss on stage is the star itself.
  get starTalks() { return this.player.story.lines.some(l => l.who === Speaker.star); }

  didMove() {
    const story = this.player.story, r = this.router;
    this.backgroundColor = Palette.nightSky;
    this.addChild(this.stage);
    const b = new Backdrop(Theme.named(story.theme)); b.position = P(640, 360); b.scroll(P(400, 360)); this.stage.addChild(b);
    this.snow = Snow.layers(0.5, { size: this.size }); this.snow.zPosition = 30; this.addChild(this.snow);
    const ground = StoryArt.snowGround(); ground.position = P(640, 0); ground.zPosition = 10; this.stage.addChild(ground);
    const star = this.star; star.zPosition = 6;
    if (story.santa) {
      star.isHidden = true;
      const s = StoryArt.santa(story.lines.some(l => l.cue === 'santaGloomy')); s.position = P(930, FLOOR); s.zPosition = 12; this.stage.addChild(s); this.santa = s;
      for (let i = 0; i < 5; i++) { const g = PropArt.present(i % 3); g.position = P(1090 + (i % 3) * 40, FLOOR + 24 + Math.trunc(i / 3) * 50); g.zPosition = 11; this.stage.addChild(g); }
    } else if (this.starTalks) {
      star.texture = TreeArt.star(0); star.size = { width: 290, height: 290 }; star.position = P(900, 480);
    } else if (this.boss) {
      star.texture = EnemyArt.treeStar(false); star.size = { width: 130, height: 130 }; star.position = P(560, 600);
    } else {
      const peak = StoryArt.farPeak(); peak.position = P(560, 225); peak.zPosition = 5; this.stage.addChild(peak); this.peak = peak;
      star.position = P(560, 225 + 302);
      if (story.underTree) {
        peak.isHidden = true; star.isHidden = true;
        const tree = TreeArt.tallTree(); tree.position = P(560, 225); tree.zPosition = 5.5; this.stage.addChild(tree);
      }
      this.nutmeg.position = P(190, FLOOR); this.nutmeg.zPosition = 12; this.stage.addChild(this.nutmeg);
      for (let i = 0; i < 3; i++) { const g = PropArt.present(i); g.position = P(60 + (i % 2) * 34, FLOOR + (i === 2 ? 70 : 24)); g.zPosition = 11 + i * 0.1; this.stage.addChild(g); }
    }
    this.stage.addChild(star);
    const fx = new Node(); fx.zPosition = 14; this.stage.addChild(fx);
    this.pom.effectsLayer = fx; this.pom.setScale(1.5); this.pom.zPosition = 13; this.stage.addChild(this.pom);
    this.pomState.body.onGround = true; this.pomState.facing = this.boss ? 1 : -1;
    this.drift.position = P(1500, 700); this.drift.zPosition = 15; this.stage.addChild(this.drift);

    const panel = UIArt.panel(S(1120, 190)); panel.position = P(640, 112); panel.zPosition = 40; this.addChild(panel);
    this.words.position = P(140, 160); this.words.zPosition = 41; this.addChild(this.words);
    const pad = r.input.hasController, touch = globalThis.__pomTouch === true;
    this.next = UIArt.label(pad ? 'Ⓐ Next' : (touch ? 'Tap: Next' : 'Enter: Next'), { size: 21, color: Palette.gold }); this.next.position = P(1095, 46); this.next.zPosition = 42; this.addChild(this.next);
    const skip = UIArt.button(pad ? 'Skip (Menu)' : (touch ? 'Skip' : 'Skip (Esc)'), 23, { size: S(180, 50), color: Palette.navy });
    skip.position = CutsceneScene.skipAt; skip.zPosition = 42; this.addChild(skip);
    r.audio?.playMusic(story.music);
    this.beginLine(); this.sync(0);
  }

  tick(input, dt) {
    if (this.player.done) return;
    this.t += dt; this.player.tick(dt);
    const c = this.click;
    const skipClicked = c ? abs(c.x - CutsceneScene.skipAt.x) < 90 && abs(c.y - CutsceneScene.skipAt.y) < 25 : false;
    if (input.pausePressed || skipClicked) this.player.skip();
    else if (this.t > 0.3 && this.anyConfirm(input)) this.player.confirm();
    if (this.player.done) { this.router.audio?.play('menuSelect'); this.then(); return; }
    if (this.player.index !== this.cued) { this.router.audio?.play('menuMove'); this.beginLine(); }
    this.sync(dt);
  }

  beginLine() {
    this.cued = this.player.index;
    const l = this.player.line, r = this.router, star = this.star, drift = this.drift, snow = this.snow;
    this.nameTag?.removeFromParent();
    const tag = TalkText.nameTag(l.who);
    tag.position = P(l.who === Speaker.drift || l.who === Speaker.star || l.who === Speaker.santa ? 1010 : 250, 206); tag.zPosition = 43; this.addChild(tag); this.nameTag = tag;
    if (l.cue === 'driftArrives') this.pomState.facing = 1;
    else if (l.who === Speaker.nutmeg) this.pomState.facing = -1;
    if (!l.cue) return;
    const move = (to, d) => A.moveTo(to.x, to.y, d).ease('easeInEaseOut');
    switch (l.cue) {
    case 'driftArrives':
      drift.run(move(CutsceneScene.driftHome, 0.9)); r.audio?.play('smash'); this.shake = 0.35;
      Snow.setIntensity(snow, 1.2); break;
    case 'starGoesOut':
      drift.run(A.sequence([move(P(star.position.x + 170, star.position.y + 10), 0.7), A.run(() => {
        star.texture = EnemyArt.treeStar(false); this.shake = 0.35; r.audio?.play('shatter'); Snow.setIntensity(snow, 2);
      })])); break;
    case 'driftLeaves':
      star.texture = EnemyArt.treeStar(false); Snow.setIntensity(snow, 2);
      drift.removeAllActions(); drift.run(move(P(1500, 760), 1.1)); break;
    case 'driftSulks': drift.texture = EnemyArt.oldDrift(1); Snow.setIntensity(snow, 0.4); break;
    case 'driftStorms':
      if (!this.starTalks) drift.texture = EnemyArt.oldDrift(0);
      Snow.setIntensity(snow, 2); this.shake = 0.5; r.audio?.play('smash'); break;
    case 'driftVisits':
      drift.texture = EnemyArt.oldDrift(3); drift.run(move(CutsceneScene.driftHome, 0.8)); r.audio?.play('jingle'); this.pomState.facing = 1; break;
    case 'starTurns':
      star.texture = TreeArt.star(0); star.size = { width: 130, height: 130 }; star.run(A.rotateTo(0.35, 0.5)); r.audio?.play('shatter'); this.shake = 0.3; Snow.setIntensity(snow, 1.2); break;
    case 'treeGrows': {
      const tree = TreeArt.tallTree(); tree.position = P(star.position.x, 225 + 215); tree.zPosition = 5.5; tree.setScale(0.12); this.stage.addChild(tree);
      const d = 2.2; tree.run(A.group([A.scaleTo(1, d), A.moveToY(225, d)]).ease('easeIn'));
      star.run(A.moveToY(1250, d).ease('easeIn')); this.peak?.run(A.fadeOut(d));
      this.shake = 2.2; r.audio?.play('smash'); break; }
    case 'gloomFliesNorth': {
      const wisp = ShapeNode.ellipseOf(S(70, 34)); wisp.fillColor = TreeArt.gloom; wisp.strokeColor = TreeArt.gloomDark; wisp.lineWidth = 4;
      wisp.position = P(star.position.x, star.position.y); wisp.zPosition = 7; this.stage.addChild(wisp);
      wisp.run(A.sequence([A.moveTo(1450, 700, 1.6).ease('easeIn'), A.removeFromParent()])); star.run(A.sequence([A.fadeAlphaTo(0.4, 0.1), A.fadeAlphaTo(1, 0.4)]));
      r.audio?.play('shatter'); this.shake = 0.3; break; }
    case 'letter': {
      const note = StoryArt.letter(); note.position = P(260, 760); note.zPosition = 14; this.stage.addChild(note);
      note.run(A.group([A.moveTo(230, FLOOR + 120, 1.0).ease('easeOut'), A.rotateBy(0.6, 1.0)])); r.audio?.play('menuSelect'); break; }
    case 'santaGloomy':
      if (this.santa) this.santa.texture = StoryArt.santa(true).texture; Snow.setIntensity(snow, 1.6); this.shake = 0.4; r.audio?.play('smash'); break;
    case 'santaFreed':
      if (this.santa) this.santa.texture = StoryArt.santa(false).texture; Snow.setIntensity(snow, 0.3); r.audio?.play('jingle'); break;
    case 'ornaments':
      for (let i = 0; i < 9; i++) {
        const o = sprite(EnemyArt.ornament(), { size: S(42, 48) }); o.zPosition = 16;
        const a = i / 9 * 2 * Math.PI, c = P(640, 470);
        o.position = P(c.x, c.y); o.setScale(0.1); this.stage.addChild(o);
        o.run(A.sequence([A.wait(i * 0.08), A.group([A.scaleTo(1, 0.3), A.moveTo(c.x + cos(a) * 190, c.y + sin(a) * 110, 0.5)])]));
      }
      r.audio?.play('ornament'); break;
    case 'present': {
      const g = PropArt.present(1); g.setScale(0.1); g.position = P(345, FLOOR + 232); g.zPosition = 14; this.stage.addChild(g);
      g.run(A.sequence([A.scaleTo(1.5, 0.25), A.scaleTo(1.25, 0.15)])); r.audio?.play('ornament'); break; }
    }
  }

  sync(dt) {
    const l = this.player.line, t = this.t;
    this.pom.sync(this.pomState, [], dt);
    const bob = who => l.who === who && !this.player.lineFinished ? abs(sin(t * 11)) * 9 : 0;
    this.pom.position = P(this.boss ? 330 : 400, FLOOR + bob(Speaker.pom));
    this.nutmeg.position.y = FLOOR + bob(Speaker.nutmeg);
    this.drift.anchorPoint = P(0.5, 0.5 - sin(t * 2) * 0.03 - bob(Speaker.drift) / 209);
    if (this.santa) this.santa.position.y = FLOOR + bob(Speaker.santa);
    if (this.starTalks) { this.star.zRotation = sin(t * 1.6) * 0.08; this.star.setScale(1 + bob(Speaker.star) / 150); }
    this.shake = max(0, this.shake - dt);
    this.stage.position = P(sin(t * 70) * 12 * min(0.6, this.shake), cos(t * 57) * 12 * min(0.6, this.shake));
    this.next.isHidden = !this.player.lineFinished;
    this.words.show(l.text, this.player.shown);
  }
}
