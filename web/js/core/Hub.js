// Port of Sources/Core/Hub.swift: the community hub's list and the link that sends a level in. No network here.
import { MakerLevel } from './Maker.js';
import { repo } from './Update.js';

export const HubFeed = {
  index: `https://raw.githubusercontent.com/${repo}/main/hub/index.json`,
  maxLevels: 500, maxLink: 7500, maxNick: 24, maxBytes: 40_000_000,
  /** Every good entry, in order, at most maxLevels; null when the text isn't a list at all. */
  async decode(text) {
    if (typeof text !== 'string' || text.length > HubFeed.maxBytes) return null;
    let list; try { list = JSON.parse(text); } catch { return null; }
    if (!Array.isArray(list)) return null;
    const out = [], seen = new Set();
    for (const e of list) {
      if (out.length >= HubFeed.maxLevels) break;
      if (!e || typeof e !== 'object' || Array.isArray(e)) continue;
      const { id, name, maker, theme, code } = e;
      if (!Number.isInteger(id) || seen.has(id) || !MakerLevel.nameOK(name)) continue;
      if (typeof maker !== 'string' || [...maker].length < 1 || [...maker].length > HubFeed.maxNick || !/^[A-Za-z0-9 _.\-]+$/.test(maker)) continue;
      if (typeof theme !== 'string' || !MakerLevel.looks.includes(theme) || typeof code !== 'string') continue;
      try { await MakerLevel.from(code); } catch { continue; }
      seen.add(id);
      out.push({ id, name, maker, theme, code });
    }
    return out;
  },
  /** The page that opens a ready-made GitHub issue. `full` false: the code was too long and must be pasted by hand. */
  async shareLink(level) {
    const enc = s => encodeURIComponent(s).replace(/[!'()*]/g, c => '%' + c.charCodeAt(0).toString(16).toUpperCase());
    const base = `https://github.com/${repo}/issues/new?template=level.yml&title=` + enc('Level: ' + level.name);
    const full = base + '&code=' + enc(await level.shareCode());
    return full.length <= HubFeed.maxLink ? { url: full, full: true } : { url: base, full: false };
  },
};
