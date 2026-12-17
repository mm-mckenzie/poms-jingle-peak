// Port of Sources/Core/SaveData.swift. The browser keeps the save in localStorage (one JSON value, the same shape as
// the Mac's save.json); a broken or too-new one is set aside under "<key>.bad".
import { Story } from './Story.js';

export const currentVersion = 1;
const isInt = v => Number.isInteger(v);
const typed = (v, check, d) => v === undefined || v === null ? d : (check(v) ? v : (() => { throw new Error('bad save'); })());
const bool = v => typeof v === 'boolean', num = v => typeof v === 'number' && Number.isFinite(v), str = v => typeof v === 'string';
const strs = v => Array.isArray(v) && v.every(str), ints = v => Array.isArray(v) && v.every(isInt);

export function blankSave() {
  return { version: currentVersion, levels: {}, settings: { music: 0.7, sfx: 0.9, fullscreen: false, autoUpdate: true },
    greetedVersion: '', announcedLessons: [], arrivals: [], questGiven: false, rewardsUnlocked: false, creditsSeen: false };
}

/** Decodes like Swift's Codable: missing fields get their defaults, a field of the wrong type fails the whole save. */
export function decodeSave(j) {
  if (!j || typeof j !== 'object' || Array.isArray(j)) throw new Error('bad save');
  const d = blankSave();
  d.version = typed(j.version, isInt, currentVersion);
  const levels = typed(j.levels, v => typeof v === 'object' && !Array.isArray(v), {});
  for (const [id, r] of Object.entries(levels)) {
    if (!r || typeof r !== 'object' || Array.isArray(r)) throw new Error('bad save');
    d.levels[id] = { cleared: typed(r.cleared, bool, false), ornaments: typed(r.ornaments, ints, []), bestPeppermints: typed(r.bestPeppermints, isInt, 0) };
  }
  const s = typed(j.settings, v => typeof v === 'object' && !Array.isArray(v), {});
  d.settings = { music: typed(s.music, num, 0.7), sfx: typed(s.sfx, num, 0.9), fullscreen: typed(s.fullscreen, bool, false), autoUpdate: typed(s.autoUpdate, bool, true) };
  d.greetedVersion = typed(j.greetedVersion, str, '');
  d.announcedLessons = typed(j.announcedLessons, strs, []);
  d.arrivals = typed(j.arrivals, strs, []);
  d.questGiven = typed(j.questGiven, bool, false);
  d.rewardsUnlocked = typed(j.rewardsUnlocked, bool, false);
  d.creditsSeen = typed(j.creditsSeen, bool, false);
  return d;
}

const sortKeys = v => Array.isArray(v) ? v.map(sortKeys) : (v && typeof v === 'object' ? Object.fromEntries(Object.keys(v).sort().map(k => [k, sortKeys(v[k])])) : v);

/** Loads/saves the player's progress. `storage` is localStorage or anything with getItem/setItem/removeItem. */
export class SaveStore {
  constructor(storage, key = 'poms-jingle-peak.save') {
    this.storage = storage; this.key = key; this.data = blankSave();
    /** False when the browser won't keep anything (private browsing, storage turned off, full). */
    this.persistent = true;
    let raw = null;
    try { raw = storage ? storage.getItem(key) : null; } catch { this.persistent = false; }
    if (!storage) this.persistent = false;
    if (raw === null) return;
    try {
      const d = decodeSave(JSON.parse(raw));
      if (d.version > currentVersion) throw new Error('too new');
      this.data = d; this.data.version = currentVersion;
    } catch {
      try { storage.setItem(`${key}.bad`, raw); storage.removeItem(key); } catch { /* nothing more to do */ }
    }
  }
  save() {
    if (!this.storage) return false;
    try { this.storage.setItem(this.key, JSON.stringify(sortKeys(this.data), null, 2)); this.persistent = true; return true; }
    catch { this.persistent = false; return false; }
  }
  recordClear(level, ornaments, peppermints) {
    const r = this.data.levels[level] ?? { cleared: false, ornaments: [], bestPeppermints: 0 };
    r.cleared = true;
    r.ornaments = [...new Set([...r.ornaments, ...ornaments])].sort((a, b) => a - b);
    r.bestPeppermints = Math.max(r.bestPeppermints, peppermints);
    this.data.levels[level] = r;
    this.save();
  }
  isCleared(id) { return this.data.levels[id]?.cleared === true; }
  isUnlocked(id, m) {
    const p = m.place(id);
    if (!p) return false;
    const { world: w, level: l } = p;
    if (this.isCleared(id)) return true;
    if (m.worlds[w].isTutorial) {
      const home = m.worlds[w].levels[l].world;
      const h = home ? m.worlds.findIndex(x => x.id === home) : -1;
      if (!home || h < 0) return true;
      return this.isOpen(h, m);
    }
    if (l > 0) return this.isCleared(m.worlds[w].levels[l - 1].id);
    const before = m.worlds.slice(0, w).filter(x => !x.isTutorial).pop();
    if (!before) return true;
    const last = before.levels[before.levels.length - 1];
    return last ? this.isCleared(last.id) : true;
  }
  isOpen(w, m) { return w >= 0 && w < m.worlds.length && m.worlds[w].levels.length > 0 && this.isUnlocked(m.worlds[w].levels[0].id, m); }
  homeWorld(m) {
    let w = -1;
    m.worlds.forEach((x, i) => { if (x.levels.some(l => this.isCleared(l.id))) w = i; });
    return w < 0 ? 0 : this.worldAfter(w, m);
  }
  worldAfter(w, m) {
    return m.worlds[w].levels.every(l => this.isCleared(l.id) || !this.isUnlocked(l.id, m)) && this.isOpen(w + 1, m) ? w + 1 : w;
  }
  visibleWorlds(m) { return m.worlds.map((_, i) => i).filter(i => this.isOpen(i, m)); }
  arrival(m) {
    const w = this.visibleWorlds(m).find(i => {
      const world = m.worlds[i];
      return Story.arrivals[world.id] !== undefined && !this.data.arrivals.includes(world.id) && !world.levels.some(l => this.isCleared(l.id));
    });
    return w === undefined ? null : w;
  }
  arrived(world) { if (!this.data.arrivals.includes(world)) { this.data.arrivals.push(world); this.save(); } }
  newLessons(m) {
    const first = m.worlds.find(w => !w.isTutorial)?.id;
    if (!first) return [];
    return m.worlds.filter(w => w.isTutorial).flatMap(w => w.levels)
      .filter(l => l.world && l.world !== first && !this.isCleared(l.id) && !this.data.announcedLessons.includes(l.id) && this.isUnlocked(l.id, m))
      .map(l => l.id);
  }
  announced(lessons) { this.data.announcedLessons.push(...lessons); this.save(); }
  ornamentTally(m) {
    const levels = m.worlds.filter(w => !w.isTutorial).flatMap(w => w.levels);
    let have = 0; const missing = [];
    for (const l of levels) {
      const got = new Set((this.data.levels[l.id]?.ornaments ?? []).filter(i => i >= 0 && i < 3)).size;
      have += got;
      if (got < 3) missing.push({ id: l.id, count: 3 - got });
    }
    return { have, total: levels.length * 3, missing };
  }
  handOver(m) {
    const t = this.ornamentTally(m);
    if (t.have !== t.total) return false;
    this.data.questGiven = true; this.data.rewardsUnlocked = true; this.save();
    return true;
  }
  finaleOwed(m) {
    if (this.data.questGiven || this.data.rewardsUnlocked) return false;
    const story = m.worlds.filter(w => !w.isTutorial).pop();
    const boss = story?.levels[story.levels.length - 1]?.id;
    return boss ? this.isCleared(boss) : false;
  }
  finale(m) {
    if (this.data.rewardsUnlocked) return [];
    const t = this.ornamentTally(m), all = t.have === t.total;
    if (!this.data.questGiven) return all ? ['quest', 'handOver'] : ['quest'];
    return [];
  }
  startLevel(w, m) {
    const ids = m.worlds[w].levels.map(l => l.id);
    const lastOpen = () => { for (let i = ids.length - 1; i >= 0; i--) if (this.isUnlocked(ids[i], m)) return i; return -1; };
    if (m.worlds[w].isTutorial) {
      const i = ids.findIndex(id => !this.isCleared(id) && this.isUnlocked(id, m));
      if (i >= 0) return i;
      const j = lastOpen(); return j >= 0 ? j : 0;
    }
    const j = lastOpen(); return j >= 0 ? j : 0;
  }
}
