// Ported from Sources/Game/Scenes/{LevelCamera,HUD,Prompt,LessonPanel,PauseOverlay}.swift.
import { Color } from '../engine/color.js';
import { CGPath } from '../engine/cg.js';
import { P, S, R } from '../engine/geom.js';
import { Node, LabelNode, ShapeNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { tc } from '../engine/texture.js';
import { Palette } from '../art/Palette.js';
import { UIArt, MenuNode } from '../art/UIArt.js';
import { EnemyArt } from '../art/EnemyArt.js';
import { TreeArt } from '../art/TreeArt.js';
import { PowerText } from '../art/Powers.js';
import { Tuning } from '../../core/Tuning.js';
import { Speaker, StoryPlayer } from '../../core/Story.js';
import { fillLesson, lessonConversation } from '../../core/Lessons.js';
import { OldDrift, CrookedStar } from '../../core/Boss.js';
import { PowerNames } from './ActorViews.js';
const { sin, cos, abs, min, max } = Math;

/// Smooth follow with look-ahead, a vertical dead zone, and level-bounds clamping.
export class LevelCamera {
  constructor() { this.pos = P(640, 360); this.lookAhead = 0; this.initialized = false; }
  update(target, facing, sled, climb, bounds, dt) {
    const desiredLook = facing * (sled ? 360 : (climb ? 50 : 180));
    this.lookAhead += (desiredLook - this.lookAhead) * min(1, 3 * dt);
    const goal = P(target.x + this.lookAhead, this.pos.y);
    const ty = target.y + (climb ? 150 : 120);
    if (ty > this.pos.y + 80) goal.y = ty - 80; else if (ty < this.pos.y - 80) goal.y = ty + 80;
    if (!this.initialized) { this.pos = P(target.x, ty); this.initialized = true; }
    const k = min(1, 8 * dt);
    this.pos.x += (goal.x - this.pos.x) * k;
    this.pos.y += (goal.y - this.pos.y) * k;
    const hw = 640, hh = 360;
    this.pos.x = min(max(this.pos.x, hw), max(hw, bounds.width - hw));
    this.pos.y = min(max(this.pos.y, hh), max(hh, bounds.height + 128 - hh));
    return P(this.pos.x, this.pos.y);
  }
}

/// The one place the game tells the player what to do right now.
export class Prompt extends Node {
  static barWidth = 300;
  constructor() {
    super();
    this.shownKey = ''; this.content = new Node(); this.bar = null; this.until = null;
    this.addChild(this.content); this.position = P(0, 232); this.isHidden = true;
  }
  show(key, title, help, color, hasBar) {
    this.isHidden = false;
    if (key === this.shownKey) return;
    this.shownKey = key;
    this.content.removeAllChildren(); this.bar = null;
    const w = max(360, max([...title].length * 20, [...help].length * 13) + 70), h = help === '' ? 60 : (hasBar ? 104 : 88);
    const size = S(Math.round(w / 20) * 20, h);
    this.content.addChild(tc.sprite(`ui.prompt.${Math.trunc(size.width)}x${h}.${color.description}`, { size }, c => {
      c.roundRect(R(4, 4, size.width - 8, h - 8), 22, { fill: Palette.navy.withAlpha(0.88), stroke: color, width: 5 });
    }));
    const t = UIArt.label(title, { size: 32, color }); t.position.y = help === '' ? 0 : h / 2 - 28; t.zPosition = 1; this.content.addChild(t);
    if (help !== '') { const l = UIArt.label(help, { size: 22 }); l.position.y = h / 2 - 60; l.zPosition = 1; this.content.addChild(l); }
    if (hasBar) {
      const back = sprite({ color: Palette.outline, size: S(Prompt.barWidth + 6, 12) }); back.position.y = -h / 2 + 18; back.zPosition = 1; this.content.addChild(back);
      const b = sprite({ color, size: S(Prompt.barWidth, 7) }); b.anchorPoint = P(0, 0.5); b.position = P(-Prompt.barWidth / 2, -h / 2 + 18); b.zPosition = 2; this.content.addChild(b); this.bar = b;
    }
    this.content.setScale(0.6); this.content.removeAllActions(); this.content.run(A.sequence([A.scaleTo(1.08, 0.12), A.scaleTo(1, 0.1)]));
  }
  powerEnded(p, t) { this.show(`end.${p}`, PowerText.over(p), '', Color.WHITE, false); this.until = t + 2; }

  sync(s, t, pad, lesson = null) {
    if (s.pom.power) {
      const p = s.pom.power;
      this.until = null;
      this.show(`power.${p}`, PowerNames[p], PowerText.help(p), PowerText.color(p), true);
      if (this.bar) this.bar.xScale = max(0.01, 1 - (s.powerProgress ?? 0));
      return;
    }
    const drift = s.actors.find(a => a instanceof OldDrift);
    if (drift && drift.hint && s.pom.isAlive) {
      this.position.y = 112;                    // below Old Drift, so it never hides him
      switch (drift.hint) {
      case 'returnSnowball': this.show('boss.ball', 'Hit the snowball back at him!', pad ? 'Whip it with Ⓑ as it reaches you, or jump on it' : (touchLike() ? 'Whip it as it reaches you, or jump on it' : 'Whip it with C as it reaches you, or jump on it'), Palette.ice, false); break;
      case 'dodgeFlop': this.show('boss.flop', 'Belly-flop! Run from the red spot', '', Palette.candyRed, false); break;
      case 'bonk': this.show('boss.bonk', "He's dizzy: jump on him!", '', Palette.gold, false); break;
      case 'dodgeIcicles': this.show('boss.ice', 'Icicles! Keep moving', '', Color.WHITE, false); break;
      }
      return;
    }
    const star = s.actors.find(a => a instanceof CrookedStar);
    if (star && s.pom.isAlive && !star.isBeaten) {
      this.position = P(-400, 232);      // beside the star, not over it
      const ph = star.phase;
      if (ph.k === 'tell' && (ph.a === 'beam' || ph.a === 'beams')) this.show('star.beam', 'Beam! Off the line', '', TreeArt.gloomGlow, false);
      else if (ph.k === 'tell') this.show('star.shard', 'Shards! Whip them', '', Color.WHITE, false);
      else if (ph.k === 'healing') this.show(`star.heal.${star.hits}`, `It's healing! ${star.hits} of 5`, '', Palette.gold, false);
      else if (star.bulbs.length === 0) { this.isHidden = true; this.shownKey = ''; }
      else this.show(`star.left.${star.left}`, star.left === 1 ? 'Light the last bulb' : (star.left === 2 ? 'Light both bulbs' : `Light all ${star.left} bulbs`), '', Palette.gold, false);
      return;
    }
    if (s.actors.some(a => a.kind === 'gloomTide' && a.active === true)) { this.show('gloom', 'The gloom is rising! Climb!', '', TreeArt.gloomGlow, false); return; }
    if (this.until != null && t < this.until) return;
    this.until = null;
    if (lesson && !s.completed) { this.show(`lesson.${lesson.title}.${pad}`, lesson.title, fillLesson(lesson.hint, pad), Palette.gold, false); return; }
    this.isHidden = true; this.shownKey = '';
  }
}
/** True while the on-screen touch controls are in use (set by the touch layer). */
export const touchLike = () => globalThis.__pomTouch === true;

/// Marks drawn over the boss arena.
export class BossCues extends Node {
  constructor() {
    super();
    this.spot = ShapeNode.ellipseOf(S(230, 34));
    this.side = UIArt.label('➜', { size: 90, color: Palette.ice });
    this.pointer = UIArt.label('▼', { size: 54, color: Palette.gold });
    this.iceSpots = []; this.lines = []; this.marks = [];
    this.spot.fillColor = Palette.candyRed.withAlpha(0.55); this.spot.strokeColor = Palette.candyRed; this.spot.lineWidth = 5;
    for (let i = 0; i < 3; i++) { const e = ShapeNode.ellipseOf(S(56, 16)); e.fillColor = Palette.ice.withAlpha(0.6); e.strokeColor = Color.WHITE; e.lineWidth = 3; this.iceSpots.push(e); }
    for (const n of [this.spot, this.side, this.pointer, ...this.iceSpots]) { n.isHidden = true; this.addChild(n); }
    this.zPosition = 45;
  }
  syncStar(s, d, t) {
    while (this.lines.length < 3) { const n = sprite({ color: TreeArt.gloomGlow, size: S(10, 900) }); n.anchorPoint = P(0.5, 0); this.lines.push(n); this.addChild(n); }
    while (this.marks.length < 5) { const n = UIArt.label('▼', { size: 40, color: Palette.gold }); this.marks.push(n); this.addChild(n); }
    const locked = d.phase.k === 'tell' && d.phase.t <= CrookedStar.lockTime;
    this.lines.forEach((n, i) => {
      n.isHidden = i >= d.aims.length; if (i >= d.aims.length) return;
      n.position = P(d.aims[i], Tuning.tile); n.size.width = locked ? 88 : 10; n.alpha = locked ? (Math.trunc(t * 20) % 2 === 0 ? 0.5 : 0.25) : 0.7;
    });
    const dark = d.bulbs.filter(b => !b.lit && b.alive);
    this.marks.forEach((n, i) => { n.isHidden = i >= dark.length; if (i < dark.length) n.position = P(dark[i].box.center.x, dark[i].box.maxY + 34 + abs(sin(t * 5)) * 10); });
  }
  syncDrift(s, d, t) {
    const floor = Tuning.tile, width = s.map.pixelWidth, ph = d.phase;
    const landing = (ph.k === 'tell' && ph.a === 'swoop') || ph.k === 'swooping', ballSoon = ph.k === 'tell' && ph.a === 'snowball';
    this.spot.isHidden = !landing; this.spot.position = P(d.target.x, floor + 6); this.spot.setScale(1 + 0.08 * sin(t * 18));
    this.side.isHidden = !ballSoon;
    this.side.position = P((d.ballFromLeft ? 80 : width - 80) + sin(t * 14) * 12, floor + 60); this.side.zRotation = d.ballFromLeft ? 0 : Math.PI;
    const ball = s.actors.find(a => a.alive && a.kind === 'giantSnowball' && a.returning === false);
    const hit = d.isDizzy ? d.box : ball?.box;
    this.pointer.isHidden = hit == null;
    if (hit) this.pointer.position = P(hit.center.x, hit.maxY + (d.isDizzy ? 110 : 44) + abs(sin(t * 7)) * 16);
    const ice = s.actors.filter(a => a.alive && a.kind === 'fallingIcicle');
    this.iceSpots.forEach((e, i) => { e.isHidden = i >= ice.length; if (i < ice.length) e.position = P(ice[i].box.center.x, floor + 4); });
  }
}

export const Guides = {
  /// Signposts along the level's proven route.
  arrows(def) {
    const layer = new Node(); layer.zPosition = 2;
    const tex = tc.texture('ui.arrow', { size: S(84, 84) }, c => {
      c.glow(P(42, 42), 42, { color: Palette.gold, alpha: 0.5 });
      c.circle(P(42, 42), 29, { fill: Palette.candyRed, width: 4 });
      c.circle(P(42, 42), 24, { fill: Palette.navy, width: 0 });
      c.poly([P(62, 42), P(42, 60), P(42, 49), P(24, 49), P(24, 35), P(42, 35), P(42, 24)], { fill: Palette.gold, width: 3 });
    });
    for (const a of def.arrows) {
      const n = sprite(tex, { size: S(84, 84) });
      n.position = P((a[0] + 0.5) * Tuning.tile, (a[1] + 0.5) * Tuning.tile); n.zRotation = a[2] * Math.PI / 4;
      const dx = cos(n.zRotation) * 8, dy = sin(n.zRotation) * 8;
      n.run(A.repeatForever(A.sequence([A.moveBy(dx, dy, 0.5), A.moveBy(-dx, -dy, 0.5)])));
      layer.addChild(n);
    }
    return layer;
  },
  /// A finish post where each power-up stretch ends.
  powerEnds(s) {
    const layer = new Node(); layer.zPosition = 3;
    const d = s.def.data;
    d.sections.forEach((sec, i) => {
      const p = s.sectionEnd(i);
      const post = tc.sprite('ui.powerend', { size: S(40, 190), anchor: P(0.5, 0) }, c => {
        c.roundRect(R(14, 2, 12, 180), 5, { fill: Palette.candyRed, width: 3 });
        c.setFillColor(Palette.scarfWhite);
        for (let y = 12; y < 172; y += 24) c.fill(R(16, y, 8, 11));
        c.circle(P(20, 178), 9, { fill: Palette.gold, width: 3 });
      });
      post.position = P(p.x, p.y); layer.addChild(post);
      // The last gift inside the stretch decides which power runs out here.
      const last = d.power((d.climb ? sec.endY ?? 0 : sec.endX) - 0.5) ?? sec.power;
      const l = UIArt.label(PowerText.ends(last), { size: 22, color: Palette.gold }); l.position = P(p.x, p.y + 208); layer.addChild(l);
    });
    return layer;
  },
};

/// Hearts, peppermint count, ornament slots and pause button. Child of the camera.
export class HUD extends Node {
  static pauseButton = P(0, 320);
  static heartTex(full) {
    return tc.texture(`hud.heart${full}`, { size: S(48, 44) }, c => {
      const p = new CGPath();
      p.move(P(24, 4));
      p.addCurve(P(4, 28), P(12, 14), P(4, 20));
      p.addArc(P(14, 30), 10, Math.PI, 0, true);
      p.addArc(P(34, 30), 10, Math.PI, 0, true);
      p.addCurve(P(24, 4), P(44, 20), P(36, 14));
      c.fillStroke(p, { fill: full ? Palette.candyRed : Palette.dusk.withAlpha(0.6) });
      if (full) { c.setFillColor(Palette.snowWhite); c.fillEllipse(R(6, 30, 18, 10)); c.fillEllipse(R(22, 32, 20, 9)); }
    });
  }
  constructor() {
    super();
    this.hearts = []; this.slots = []; this.bossPips = [];
    this.prompt = new Prompt();
    const top = 360 - 40, left = -640 + 40;
    for (let i = 0; i < Tuning.maxHearts; i++) {
      const h = sprite(HUD.heartTex(true), { size: S(48, 44) });
      h.position = P(left + i * 54, top); this.addChild(h); this.hearts.push(h);
    }
    const mint = sprite(EnemyArt.peppermint(), { size: S(40, 40) });
    mint.position = P(left + 190, top); this.addChild(mint);
    this.mintLabel = new LabelNode('Avenir-Black');
    this.mintLabel.fontSize = 34; this.mintLabel.horizontalAlignmentMode = 'left'; this.mintLabel.verticalAlignmentMode = 'center';
    this.mintLabel.position = P(left + 216, top - 2); this.addChild(this.mintLabel);
    const right = 640 - 40;
    for (let i = 0; i < 3; i++) {
      const s = sprite(EnemyArt.ornament(), { size: S(42, 48) });
      s.position = P(right - (2 - i) * 50, top); s.alpha = 0.25; this.addChild(s); this.slots.push(s);
    }
    this.addChild(this.prompt);
    const pause = tc.sprite('hud.pause', { size: S(48, 48) }, c => {
      c.circle(P(24, 24), 20, { fill: Palette.navy.withAlpha(0.7), width: 3 });
      for (const x of [16, 27]) c.roundRect(R(x, 15, 6, 18), 2, { fill: Color.WHITE, width: 0 });
    });
    pause.position = HUD.pauseButton; pause.alpha = 0.95; this.addChild(pause);
    this.zPosition = 1000;
  }
  syncBoss(d) {
    const star = d instanceof CrookedStar;
    if (!this.bossPips.length) {
      for (let i = 0; i < d.maxHits; i++) {
        const p = sprite(star ? TreeArt.star(0) : EnemyArt.oldDrift(0), { size: star ? S(70, 70) : S(66, 52) });
        p.position = P((i - (d.maxHits - 1) / 2) * 72, -320); this.addChild(p); this.bossPips.push(p);
      }
    }
    this.bossPips.forEach((p, i) => { if (star) { p.texture = TreeArt.star(i < d.hits ? 5 : 0); p.alpha = i < d.hits ? 1 : 0.6; } else p.alpha = i < d.maxHits - d.hits ? 1 : 0.2; });
  }
  sync(s) {
    this.hearts.forEach((h, i) => { h.texture = HUD.heartTex(i < s.pom.hearts); });
    this.mintLabel.text = `${s.peppermints}`;
    this.slots.forEach((sl, i) => { sl.alpha = s.ornaments.has(i) ? 1 : 0.25; });
  }
}

/// Types out a conversation, a word at a time, without words ever jumping to the next row.
export class TalkText extends LabelNode {
  constructor(width) {
    super('Avenir-Heavy');
    this.numberOfLines = 0; this.preferredMaxLayoutWidth = width; this.horizontalAlignmentMode = 'left'; this.verticalAlignmentMode = 'top';
    this.fontSize = 30;
  }
  show(text, letters) { this.text = text; this.reveal = letters; }
  static nameTag(who) {
    const col = { [Speaker.pom]: Palette.candyRed, [Speaker.nutmeg]: Palette.pine, [Speaker.drift]: Palette.cloudDark, [Speaker.star]: TreeArt.gloom, [Speaker.santa]: Palette.holly }[who] ?? Palette.pine;
    return UIArt.button(who, 25, { size: S(210, 50), color: col });
  }
}

/// Nan's lesson, just below the hearts and ornaments while the level waits. Same keys as a cutscene.
export class LessonPanel extends Node {
  static skipAt = P(480, 64);
  constructor(lesson, pad) {
    super();
    this.player = new StoryPlayer(lessonConversation(lesson, pad));
    this.words = new TalkText(1000); this.tagNode = null; this.cued = -1; this.t = 0;
    const touch = touchLike();
    this.next = UIArt.label(pad ? 'Ⓐ Next' : (touch ? 'Tap: Next' : 'Enter: Next'), { size: 21, color: Palette.gold });
    this.zPosition = 1500;
    const panel = UIArt.panel(S(1120, 190)); panel.position.y = 186; this.addChild(panel);
    this.words.position = P(-500, 234); this.words.zPosition = 1; this.addChild(this.words);
    const title = UIArt.label(lesson.title, { size: 25, color: Palette.gold }); title.position = P(0, 258); title.zPosition = 2; this.addChild(title);
    this.next.position = P(455, 118); this.next.zPosition = 2; this.addChild(this.next);
    const skip = UIArt.button(pad ? 'Skip (Menu)' : (touch ? 'Skip' : 'Skip (Esc)'), 21, { size: S(160, 44), color: Palette.navy });
    skip.position = LessonPanel.skipAt; skip.zPosition = 2; this.addChild(skip);
    this.sync();
  }
  get speaking() { return this.player.done || this.player.lineFinished ? null : this.player.line.who; }
  /// `click` is in the panel's own coordinates. True when the lesson is over.
  tick(confirm, skip, click, dt, audio) {
    this.t += dt; this.player.tick(dt);
    const skipClicked = click ? abs(click.x - LessonPanel.skipAt.x) < 80 && abs(click.y - LessonPanel.skipAt.y) < 22 : false;
    if (skip || skipClicked) this.player.skip();
    else if (this.t > 0.3 && confirm) this.player.confirm();        // a jump pressed on the way in doesn't count
    if (this.player.done) { audio?.play('menuSelect'); return true; }
    if (this.player.index !== this.cued && this.cued >= 0) audio?.play('menuMove');
    this.sync();
    return false;
  }
  sync() {
    if (this.player.index !== this.cued) {
      this.cued = this.player.index; this.tagNode?.removeFromParent();
      const n = TalkText.nameTag(this.player.line.who); n.position = P(-430, 272); n.zPosition = 3; this.addChild(n); this.tagNode = n;
    }
    this.words.show(this.player.line.text, this.player.shown);
    this.next.isHidden = !this.player.lineFinished;
  }
}

/// Pause menu: Resume, Back to Checkpoint, Restart Level, Controls, Settings, Quit.
export class PauseOverlay extends Node {
  constructor(level) {
    super();
    this.level = level; this.mode = 0; this.sub = null;
    this.mainMenu = new MenuNode(['Resume', 'Back to Checkpoint', 'Restart Level', 'Controls', 'Settings', level.maker ? 'Back to Maker' : (level.adminRun == null ? 'Quit to Map' : 'Quit to Admin Panel')]);
    const dim = sprite({ color: Color.BLACK.withAlpha(0.55), size: S(1400, 800) }); this.addChild(dim);
    this.panel = UIArt.panel(S(860, 560)); this.addChild(this.panel);
    const title = UIArt.label('Paused', { size: 56, color: Palette.gold }); title.position = P(0, 210); title.name = 'title'; this.addChild(title);
    this.mainMenu.position = P(0, 110); this.mainMenu.audio = level.router.audio;
    this.addChild(this.mainMenu);
    this.panel.zPosition = 1; title.zPosition = 2; this.mainMenu.zPosition = 2;
    this.zPosition = 2000;
  }
  tick(input, confirm, back) {
    const level = this.level, router = level.router;
    switch (this.mode) {
    case 0: {
      this.mainMenu.handle(input, 1 / 60);
      const clicked = this.mainMenu.mouse(level.pointer, level.click, level);
      if (confirm || input.jumpPressed || clicked) {
        router.audio?.play('menuSelect');
        switch (this.mainMenu.selected) {
        case 0: level.setPaused(false); break;
        case 1: level.setPaused(false); level.session.giveUp(); break;
        case 2: if (level.maker) router.goMakerPlay(level.maker); else if (level.adminRun) router.goAdminRun(level.adminRun, false); else router.goLevel(level.levelId); break;
        case 3: this.showControls(); break;
        case 4: this.showSettings(); break;
        default: if (level.maker) router.finishMakerPlay(level.maker, false); else if (level.adminRun) router.goAdminPanel(); else router.goMap();
        }
      }
      break; }
    case 1:
      if (back || level.anyConfirm(input)) this.closeSub();
      break;
    default: {
      const s = this.sub; if (!(s instanceof MenuNode)) return;
      let h = s.handle(input, 1 / 60);
      const clicked = s.mouse(level.pointer, level.click, level);
      if (clicked && clicked.row < 2) h = clicked.side;        // click left/right half of a volume row
      const conf = confirm || (clicked?.row ?? 0) >= 2;
      const settings = router.save.data.settings;
      if (h !== 0 || conf || input.jumpPressed) {
        const step = h !== 0 ? h * 0.1 : 0.1;
        switch (s.selected) {
        case 0: { let v = settings.music + step; if (h === 0 && v > 1.001) v = 0; settings.music = min(1, max(0, Math.round(v * 10) / 10)); router.audio?.setMusicVolume(settings.music); break; }
        case 1: { let v = settings.sfx + step; if (h === 0 && v > 1.001) v = 0; settings.sfx = min(1, max(0, Math.round(v * 10) / 10)); router.audio?.setSfxVolume(settings.sfx); router.audio?.play('peppermint'); break; }
        case 2: router.toggleFullScreen(); break;
        default: if (conf || input.jumpPressed) { this.closeSub(); return; }
        }
        router.save.save();
        this.refreshSettings();
      }
      if (back) this.closeSub();
    } }
  }
  settingsItems() {
    const s = this.level.router.save.data.settings, fs = this.level.router.isFullScreen();
    return [`Music  ◀ ${Math.round(s.music * 100)}% ▶`, `Sound  ◀ ${Math.round(s.sfx * 100)}% ▶`, `Full Screen: ${fs ? 'On' : 'Off'}`, 'Back'];
  }
  showSettings() {
    this.mode = 2; this.mainMenu.isHidden = true;
    const n = new Node();
    const m = new MenuNode(this.settingsItems(), 36, 70);
    m.position = P(0, 100); m.audio = this.level.router.audio; m.zPosition = 2; this.addChild(m); this.sub = m;
    const note = UIArt.label(this.level.router.save.persistent ? 'Progress is saved in this browser. Clearing its site data erases it.' : 'This browser is not keeping saves, so progress ends when the page closes.', { size: 20, color: Palette.ice });
    note.position = P(0, -205); note.zPosition = 2; this.addChild(note); this.subNote = note;
  }
  refreshSettings() {
    const m = this.sub; if (!(m instanceof MenuNode)) return;
    this.settingsItems().forEach((t, i) => { if (m.items[i] !== t) m.setItem(i, t); });
  }
  showControls() {
    this.mode = 1; this.mainMenu.isHidden = true;
    const n = new Node();
    const rows = [['Move', 'Arrows / WASD', 'Stick / D-pad'], ['Jump', 'Space / Z / W / ↑', 'Ⓐ'], ['Ropes', 'Hold W / ↑ to climb', 'Stick up'], ['Jump off rope', 'Space, or ← → + W / ↑', 'Ⓐ'], ['Snowball Roll', 'X / Shift / S / ↓', 'Ⓧ'],
      ['Scarf Whip', 'C', 'Ⓑ'], ['Pause', 'Esc / P', 'Menu'], ['Drop through', 'Down + Jump', 'Down + Ⓐ']];
    rows.forEach((r, i) => {
      const y = 136 - i * 43;
      r.forEach((text, j) => {
        const l = new LabelNode(j === 0 ? 'Avenir-Black' : 'Avenir-Heavy');
        l.text = text; l.fontSize = 28; l.fontColor = j === 0 ? Palette.gold : Color.WHITE;
        l.horizontalAlignmentMode = 'left'; l.position = P([-380, -130, 190][j], y);
        n.addChild(l);
      });
    });
    const touch = UIArt.label('Touch screen: the stick on the left, Jump, Roll and Whip on the right', { size: 20, color: Palette.ice }); touch.position = P(0, -180); n.addChild(touch);
    const back = UIArt.label('Enter, Ⓐ, click or tap to go back', { size: 26 }); back.position = P(0, -220); n.addChild(back);
    n.zPosition = 2; this.addChild(n); this.sub = n;
  }
  closeSub() { this.sub?.removeFromParent(); this.sub = null; this.subNote?.removeFromParent(); this.subNote = null; this.mode = 0; this.mainMenu.isHidden = false; }
}
