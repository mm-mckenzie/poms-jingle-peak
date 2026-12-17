// The browser's stand-in for AppDelegate + main.swift: reads the levels, makes the canvas, starts the loop.
import { GameView } from './platform/view.js';
import { SceneRouter, loadResources } from './SceneRouter.js';
import { Scenes } from './scenes/registry.js';
import { attach as attachTouch } from './platform/touch.js';
import './scenes/all.js';
import { devOptions } from './platform/devOptions.js';

async function start() {
  const canvas = document.getElementById('game');
  const view = new GameView(canvas);
  let res;
  try { res = await loadResources(); }
  catch (e) { document.getElementById('loading').textContent = 'The levels could not be loaded. Check your connection and reload the page.'; console.error(e); return; }
  const router = new SceneRouter(view, res, devOptions(location.search, location.hostname));
  globalThis.__pom = { router, view, Scenes };
  attachTouch(router, view);
  router.start();
  document.getElementById('loading')?.remove();
  const frames = router.options.frames;
  // A fixed number of frames (automated checks) runs on fixed 1/60 s steps, like the Mac's --frames renders.
  let fixed = 0;
  const loop = now => {
    view.frame(frames ? (fixed++ * 1000) / 60 : now);
    if (frames && router.framesRendered >= frames) { globalThis.__pomDone = true; return; }
    requestAnimationFrame(loop);
  };
  requestAnimationFrame(loop);
}
start();
