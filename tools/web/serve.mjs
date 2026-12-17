// Serves web/ (with Resources/ beside it, as the Pages workflow lays it out) at http://127.0.0.1:8123, for development.
import { createServer } from 'node:http';
import { readFile, stat } from 'node:fs/promises';
import { join, normalize, extname, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { levelsBundle } from './levels-bundle.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..', '..');
const web = join(root, 'web'), res = join(root, 'Resources');
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8', '.json': 'application/json; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8', '.png': 'image/png', '.svg': 'image/svg+xml', '.webmanifest': 'application/manifest+json', '.ico': 'image/x-icon', '.gz': 'application/gzip' };
const port = +(process.env.PORT ?? 8123);
createServer(async (req, out) => {
  try {
    let path = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    if (path.endsWith('/')) path += 'index.html';
    if (path === '/version.json') { out.writeHead(200, { 'Content-Type': types['.json'], 'Cache-Control': 'no-cache' }); out.end('{"js":"js"}\n'); return; }
    if (path === '/levels.json') { out.writeHead(200, { 'Content-Type': types['.json'], 'Cache-Control': 'no-cache' }); out.end(levelsBundle(res)); return; }
    const rel = normalize(path).replace(/^(\.\.[/\\])+/, '');
    const file = rel.startsWith('/Resources/') ? join(res, rel.slice('/Resources/'.length)) : join(web, rel);
    if (!file.startsWith(web) && !file.startsWith(res)) throw new Error('outside');
    if (!(await stat(file)).isFile()) throw new Error('not a file');
    out.writeHead(200, { 'Content-Type': types[extname(file)] ?? 'application/octet-stream', 'Cache-Control': 'no-cache' });
    out.end(await readFile(file));
  } catch { out.writeHead(404, { 'Content-Type': 'text/plain' }); out.end('not found'); }
}).listen(port, '127.0.0.1', () => console.log(`Serving the browser version at http://127.0.0.1:${port}/`));
