// Development and automated-check switches, from the address: ?scene=map, ?level=w1-1, ?frames=60 …
// Like the Mac's command-line switches, they work only on the development machine: on the published site a link
// can't open a locked level, skip the story or change a player's save.
const DEV_HOSTS = new Set(['localhost', '127.0.0.1', '[::1]', '::1']);

export function devOptions(search, hostname) {
  if (!DEV_HOSTS.has(hostname)) return {};
  const q = new URLSearchParams(search), o = {};
  if (q.get('level')) o.level = q.get('level');
  if (q.get('scene')) o.scene = q.get('scene');
  if (q.has('frames')) o.frames = +q.get('frames');
  if (q.has('no-lessons')) o.noLessons = true;
  if (q.has('defeat-boss')) o.defeatBoss = true;
  if (q.has('boss-hits')) o.bossHits = +q.get('boss-hits');
  if (q.has('start-at')) o.startAt = q.get('start-at').split(',').map(Number);
  if (q.has('show-updated')) o.showUpdated = true;
  if (q.has('no-fade')) o.noFade = true;
  if (q.has('keep-playing')) o.keepPlaying = true;   // checks: don't pause when the page loses focus
  if (q.has('hub-url')) o.hubURL = q.get('hub-url');
  if (q.has('click')) o.clicks = q.get('click').split(';').map(s => { const n = s.split(/[,@ ]/).map(Number); return { x: n[0], y: n[1], frame: n[2] }; });
  if (q.has('temp-save')) {     // a throwaway save, for checks (never the player's own)
    const m = new Map(); o.saveStorage = { getItem: k => m.get(k) ?? null, setItem: (k, v) => m.set(k, String(v)), removeItem: k => m.delete(k) };
  }
  return o;
}
