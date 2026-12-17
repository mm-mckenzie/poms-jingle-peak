// Every level's files in one JSON file (levels.json), so the browser reads them with a single request.
// Run directly to print it: node tools/web/levels-bundle.mjs > site/levels.json
import { readFileSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

export function levelsBundle(res = join(dirname(fileURLToPath(import.meta.url)), '..', '..', 'Resources')) {
  const worlds = JSON.parse(readFileSync(join(res, 'worlds.json'), 'utf8'));
  const read = p => existsSync(join(res, p)) ? readFileSync(join(res, p), 'utf8') : null;
  const levels = {};
  for (const w of worlds.worlds) for (const l of w.levels) levels[l.id] = { txt: read(`levels/${l.id}.txt`), json: read(`levels/${l.id}.json`), arrows: read(`levels/${l.id}.arrows.json`) };
  return JSON.stringify({ worlds, levels });
}
if (process.argv[1] === fileURLToPath(import.meta.url)) process.stdout.write(levelsBundle());
