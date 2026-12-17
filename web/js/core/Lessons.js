// Port of Sources/Core/Lessons.swift (Lesson.conversation is added with Story.js).
import { Tuning } from './Tuning.js';
import { Vec2 } from './Math.js';
import { Bell } from './ActorsMore.js';
import { GiantSnowball } from './Boss.js';

export const nanAhead = 4.0;
const keys = { move: '← → or A D', jump: 'Space', roll: 'X', whip: 'C', up: 'W or ↑', down: 'S or ↓', pause: 'Esc' };
const pad = { move: 'the stick', jump: 'Ⓐ', roll: 'Ⓧ', whip: 'Ⓑ', up: 'Up', down: 'Down', pause: 'Menu' };
export const lessonWords = new Set(Object.keys(keys));
export function fillLesson(text, usePad) { for (const [k, v] of Object.entries(usePad ? pad : keys)) text = text.split(`{${k}}`).join(v); return text; }

/** Decides when the next lesson begins. Each is given once per visit. */
export class LessonPlan {
  constructor(lessons, climb = false) { this.lessons = lessons; this.next = 0; this.climb = climb; }
  get current() { return this.next > 0 ? this.lessons[this.next - 1] : null; }
  due(pom) {
    if (!pom.isAlive || !pom.body.onGround || pom.isRolling) return null;
    const column = pom.body.box.center.x / Tuning.tile;
    const row = Math.round(pom.body.box.minY / Tuning.tile); // Swift .rounded(): halves away from zero (rows are ≥ 0)
    let found = -1;
    for (let i = this.lessons.length - 1; i >= 0; i--) {
      const at = this.lessons[i].at;
      if (this.climb ? (row === at[1] && column >= at[0] && column < at[0] + nanAhead) : column >= at[0]) { found = i; break; }
    }
    if (found < 0 || found < this.next) return null;
    this.next = found + 1;
    return this.lessons[found];
  }
}

/** Practice snow cannon: rolls big snowballs to the left until enough have been sent back. */
export class SnowLauncher extends Bell {
  static size = { w: 96, h: 110 };
  static period = 3.0; static range = 12.0;
  hits = 0; timer = 1.2;
  get needed() { return Math.trunc(this.props.hits ?? 2); }
  get puff() { return this.rung ? 0 : Math.max(0, 1 - this.timer / 0.6); }
  update(dt, world) {
    super.update(dt, world);
    const dx = this.box.center.x - world.pom.body.box.center.x;
    if (this.rung || !(dx > 0) || !(dx < SnowLauncher.range * Tuning.tile)) { this.timer = Math.max(this.timer, 1.0); return; }
    this.timer -= dt;
    if (this.timer <= 0) {
      this.timer = SnowLauncher.period;
      const b = new GiantSnowball('giantSnowball', new Vec2(this.box.minX - 50, this.box.minY), {});
      b.owner = this; b.vel.x = -400; world.spawn(b);
    }
  }
  hit(world) { if (this.rung) return; this.hits += 1; if (this.hits >= this.needed) this.ring(world); else world.emit({ e: 'jingle' }); }
  pomTouched(world, stomp) {}
  whipped(world) {}
}

const speakers = new Set(['Pom', 'Nan Nutmeg', 'Old Drift', 'The Star', 'Santa']);
/** A lesson's talk as a cutscene, with the keys or buttons the player is using filled in. */
export function lessonConversation(lesson, usePad) {
  return { theme: 'village', music: 'map', underTree: false, santa: false,
    lines: lesson.lines.map(l => ({ who: speakers.has(l.who) ? l.who : 'Nan Nutmeg', text: fillLesson(l.text, usePad), cue: null })) };
}
