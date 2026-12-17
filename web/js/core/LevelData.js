// Port of Sources/Core/LevelData.swift. Level JSON is used as is, with Swift's defaults filled in.
import { Tuning } from './Tuning.js';
import { TileMap } from './TileMap.js';

/** What a gift holds, from its `power` property. */
export function powerFromGift(v) { v = v ?? 0; return v >= 3 ? 'jingleBoots' : (v >= 2 ? 'stickyMittens' : (v >= 1 ? 'rocketSled' : 'gustScarf')); }

export class LevelData {
  constructor(j) {
    for (const k of ['id', 'name', 'theme', 'music', 'start', 'goal']) if (j[k] === undefined) throw new Error(`level is missing ${k}`);
    this.id = j.id; this.name = j.name; this.theme = j.theme; this.music = j.music;
    this.snow = j.snow ?? 0.6; this.start = j.start; this.goal = j.goal;
    this.checkpoints = j.checkpoints ?? []; this.actors = (j.actors ?? []).map(a => ({ type: a.type, at: a.at, props: a.props ?? null }));
    this.ropes = j.ropes ?? []; this.sections = j.sections ?? []; this.boss = j.boss ?? false;
    this.dark = j.dark ?? []; this.lessons = j.lessons ?? []; this.climb = j.climb ?? false;
    this.darkRows = j.darkRows ?? []; this.plane = j.plane ?? false; this.scroll = j.scroll ?? 360;
  }

  static frozenAsPlatforms(map, data) {
    for (const s of data.sections) {
      if (s.power !== 'jingleBoots' || data.climb) continue;
      for (let c = Math.max(0, Math.trunc(s.start[0])); c <= Math.min(map.width - 1, Math.trunc(s.endX)); c++)
        for (let r = 0; r < map.height; r++) if (map.tile(c, r) === 'F') map.set(c, r, '=');
    }
  }

  /** How far into the level a spot given in tiles is: the column, or the row when climbing. */
  progressAt(at) { return this.climb ? at[1] : at[0]; }
  /** The same for a point in pixels. */
  progressP(p) { return (this.climb ? p.y : p.x) / Tuning.tile; }
  end(s) { return this.climb ? (s.endY ?? s.start[1]) : s.endX; }
  /** The power-up stretch at this point of the way (index or null). */
  section(progress) {
    const i = this.sections.findIndex(s => progress >= this.progressAt(s.start) && progress < this.end(s));
    return i < 0 ? null : i;
  }
  /** The power Pom holds there: the latest gift inside the stretch decides. */
  power(progress) {
    const i = this.section(progress);
    if (i === null) return null;
    const s = this.sections[i];
    let gift = null;
    for (const a of this.actors) {
      if (a.type !== 'powerupGift') continue;
      const p = this.progressAt(a.at);
      if (!(p >= this.progressAt(s.start) - 2 && p <= progress && p < this.end(s))) continue;
      // Swift's max(by:) keeps the last of equal elements.
      if (gift === null || !(p < this.progressAt(gift.at))) gift = a;
    }
    return gift ? powerFromGift(gift.props?.power) : s.power;
  }
}

export class WorldManifest {
  constructor(j) { this.worlds = j.worlds.map(w => ({ ...w, isTutorial: w.tutorial === true })); }
  get levelOrder() { return this.worlds.flatMap(w => w.levels.map(l => l.id)); }
  place(id) {
    for (let w = 0; w < this.worlds.length; w++) { const l = this.worlds[w].levels.findIndex(x => x.id === id); if (l >= 0) return { world: w, level: l }; }
    return null;
  }
}

export class LevelDefinition {
  constructor(data, map, arrows = []) { this.data = data; this.map = map; this.arrows = arrows; }
}

/** Loads with a `read(path)` that gives text or null (fetch in the browser, fs in the tests). */
export const LevelLoader = {
  async load(id, read) {
    const ascii = await read(`levels/${id}.txt`), json = await read(`levels/${id}.json`);
    if (ascii === null || json === null) throw new Error(`no level ${id}`);
    let arrows = [];
    try { const a = await read(`levels/${id}.arrows.json`); if (a !== null) arrows = JSON.parse(a); } catch { arrows = []; }
    return new LevelDefinition(new LevelData(JSON.parse(json)), TileMap.fromAscii(ascii), (Array.isArray(arrows) ? arrows : []).filter(a => a.length === 3));
  },
  async manifest(read) { return new WorldManifest(JSON.parse(await read('worlds.json'))); },
};
