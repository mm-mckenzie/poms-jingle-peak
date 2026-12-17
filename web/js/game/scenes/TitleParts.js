// Ported from Sources/Game/Scenes/{CornerButtons,UpdateCard,LessonCard}.swift.
// In the browser the page is always the newest version: no updater, no Auto Update switch; the card only says what's new.
import { P, S, R } from '../engine/geom.js';
import { Node, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette } from '../art/Palette.js';
import { UIArt } from '../art/UIArt.js';
import { StoryArt } from '../art/StoryArt.js';
import { WhatsNew } from '../../core/WhatsNew.js';
const inRect = (r, p) => p.x >= r.x && p.x <= r.x + r.width && p.y >= r.y && p.y <= r.y + r.height;

/// The small buttons at the edge of the title and map screens: the way into the Admin Panel (Santa's reward).
export class CornerButtons extends Node {
  /// `onMap`: the map has its Title button in that corner.
  constructor(router, onMap = false) {
    super(); this.router = router; this.onMap = onMap; this.shown = []; this.zPosition = 40; this.refresh();
  }
  wanted() {
    const out = [];
    if (this.router.hasAdminPanel) out.push({ id: 'admin', text: 'Admin Panel', at: P(this.onMap ? 110 : 135, 610), w: 180, color: Palette.navy });
    return out;
  }
  refresh() {
    const w = this.wanted();
    if (w.map(x => x.id + x.text).join('|') === this.shown.map(x => x.id + x.text).join('|')) return;
    for (const s of this.shown) s.node.removeFromParent();
    this.shown = w.map(b => {
      const n = UIArt.button(b.text, 22, { size: S(b.w, 48), color: b.color }); n.position = b.at; this.addChild(n);
      return { id: b.id, text: b.text, node: n, area: R(b.at.x - b.w / 2, b.at.y - 24, b.w, 48) };
    });
  }
  /// True when the click was for one of these buttons.
  tick(click) {
    this.refresh();
    const hit = click ? this.shown.find(s => inRect(s.area, click)) : null;
    if (!hit) return false;
    this.router.audio?.play('menuSelect');
    this.router.goAdminPanel();
    return true;
  }
}

/// The big "what's new" card, shown once after the game has been updated. Nothing behind it reacts.
export class WhatsNewCard extends Node {
  static size = S(1160, 640);
  constructor(router) {
    super();
    this.router = router; this.shownCard = false; this.content = new Node(); this.buttons = []; this.t = 0;
    this.position = P(640, 360); this.zPosition = 600; this.isHidden = true;
    this.addChild(sprite({ color: Palette.outline.withAlpha(0.75), size: S(1280, 720) }));
    this.content.zPosition = 1; this.addChild(this.content);
  }
  build() {
    this.shownCard = true; this.isHidden = false; this.buttons = []; this.content.removeAllChildren();
    const c = this.content;
    c.addChild(UIArt.panel(WhatsNewCard.size));
    const label = (s, size, y, color) => { const l = UIArt.label(s, { size, color }); l.position.y = y; l.zPosition = 1; c.addChild(l); };
    label("Pom's Jingle Peak was updated!", 58, 232, Palette.gold);
    label(`You now have ${WhatsNew.name}. Your progress is safe.`, 32, 160);
    WhatsNew.lines.forEach((text, i) => {
      const y = 72 - i * 88;
      const dot = UIArt.label('★', { size: 34, color: Palette.gold }); dot.position = P(-505, y); dot.zPosition = 1; c.addChild(dot);
      const l = UIArt.paragraph(text, { size: 31, width: 930 }); l.horizontalAlignmentMode = 'left'; l.position = P(-465, y); l.zPosition = 1; c.addChild(l);
    });
    const w = 340, b = UIArt.button("Let's play!", 33, { size: S(w, 78), color: Palette.pine }); b.position = P(0, -238); b.zPosition = 1; c.addChild(b);
    this.buttons.push({ id: 'ok', area: R(-w / 2, -277, w, 78) });
    c.setScale(0.7); c.run(A.sequence([A.scaleTo(1.04, 0.14), A.scaleTo(1, 0.1)])); this.router.audio?.play('ornament');
  }
  /// True while the card is up (so the screen behind it should do nothing).
  tick(confirm, back, click, dt) {
    if (!this.router.justUpdated) { this.isHidden = true; this.shownCard = false; return false; }
    if (!this.shownCard) this.build();
    this.t += dt;
    const hit = click ? this.buttons.find(b => inRect(b.area, P(click.x - this.position.x, click.y - this.position.y)))?.id : null;
    if (!(this.t > 0.4) || !(confirm || back || hit)) return true;        // a key still held from before doesn't count
    const r = this.router;
    r.justUpdated = false; r.save.data.greetedVersion = WhatsNew.version; r.save.save();
    r.audio?.play('menuSelect');
    this.t = 0;
    return true;
  }
}

/// The popup on the map when a new world has brought new lessons to Snowman School. Each lesson is announced once.
export class LessonCard extends Node {
  constructor(router) {
    super();
    this.router = router; this.content = new Node(); this.lessons = []; this.buttons = []; this.nan = StoryArt.nutmeg(); this.t = 0;
    this.position = P(640, 360); this.zPosition = 590; this.isHidden = true;        // under the update popup
    this.addChild(sprite({ color: Palette.outline.withAlpha(0.75), size: S(1280, 720) }));
    this.content.zPosition = 1; this.addChild(this.content);
  }
  build(m) {
    this.isHidden = false; this.t = 0; this.buttons = []; this.content.removeAllChildren();
    const c = this.content, r = this.router;
    c.addChild(UIArt.panel(S(1000, 520)));
    const label = (s, size, y, color, x = 0) => { const l = UIArt.label(s, { size, color }); l.position = P(x, y); l.zPosition = 1; c.addChild(l); };
    const button = (id, text, x, w, color) => {
      const b = UIArt.button(text, 31, { size: S(w, 74), color }); b.position = P(x, -178); b.zPosition = 1; c.addChild(b);
      this.buttons.push({ id, area: R(x - w / 2, -215, w, 74) });
    };
    const levels = m.worlds.flatMap(w => w.levels).filter(l => this.lessons.includes(l.id));
    const last = levels[levels.length - 1];
    const world = last ? (m.worlds.find(w => w.id === last.world)?.name ?? '') : '';
    const names = levels.map(l => r.level(l.id)?.data.name ?? l.id);
    label(levels.length === 1 ? 'New lesson unlocked!' : 'New lessons unlocked!', 58, 180, Palette.gold);
    this.nan.removeFromParent(); this.nan.position = P(-350, -100); this.nan.zPosition = 1; c.addChild(this.nan);
    label(`${world} is open, so there's`, 32, 100, undefined, 110);
    label('something new at Snowman School:', 32, 56, undefined, 110);
    label(names.join(', '), 46, -12, Palette.mint, 110);
    label("It's optional. You can take it any time.", 27, -80, Palette.ice, 110);
    const pad = r.input.hasController, touch = globalThis.__pomTouch === true;
    button('show', pad ? 'Show me (Ⓐ)' : (touch ? 'Show me' : 'Show me (Enter)'), -170, 360, Palette.pine);
    button('later', pad ? 'Later (Menu)' : (touch ? 'Later' : 'Later (Esc)'), 220, 290, Palette.navy);
    c.setScale(0.7); c.run(A.sequence([A.scaleTo(1.04, 0.14), A.scaleTo(1, 0.1)])); r.audio?.play('powerGet');
  }
  /// 'none': nothing to say. 'busy': the card is up. {show: id}: the player wants to see this lesson.
  tick(confirm, back, click, dt) {
    const r = this.router;
    if (this.isHidden) {
      this.lessons = r.save.newLessons(r.manifest);
      if (!this.lessons.length) return 'none';
      this.build(r.manifest);
    }
    this.t += dt;
    const hit = click ? this.buttons.find(b => inRect(b.area, P(click.x - this.position.x, click.y - this.position.y)))?.id : null;
    if (!(this.t > 0.6) || !(confirm || back || hit)) return 'busy';         // a key still held from before doesn't count
    r.save.announced(this.lessons); this.isHidden = true; r.audio?.play('menuSelect');
    return hit === 'show' || (hit == null && confirm) ? { show: this.lessons[0] } : 'busy';
  }
}
