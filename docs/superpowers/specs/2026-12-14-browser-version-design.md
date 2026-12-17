# Pom's Jingle Peak in the browser — design

## Intent

Anyone with a link can play the whole of Pom's Jingle Peak in a web browser: phones and tablets with touch controls,
computers with the keyboard, and game controllers. It should be as close to the Mac game as possible: same levels,
same physics, same look, same music, same story. The Mac game, its releases and its auto-update stay exactly as they
are; the browser version is a separate build living beside it in the same repository and published with GitHub Pages.

## Goals

- The whole game: title, Snowman School (4 lessons), Worlds 1–3, bosses, cutscenes, ending, credits, Santa's quest and
  Santa's List, the rewards (Maker World and the Admin Panel), Maker World (8 slots, editor, play, share, paste a code)
  and Community Levels.
- Plays the same as the Mac game: same fixed step (1/120 s), same tuning numbers, same rules, same level files.
  A level beaten on the Mac with a given sequence of inputs is beaten the same way in the browser.
- Looks and sounds the same: every picture drawn by the same shapes and colours, every song and sound made by the same
  synthesizer maths.
- Published at `https://mm-mckenzie.github.io/poms-jingle-peak/`, always the newest version.
- Works in current Safari (iOS/iPadOS/macOS), Chrome (Android/desktop), Edge and Firefox.

## Non-goals

- Sharing saves between the Mac and the browser, or between devices.
- Auto Update (a web page is always the latest).
- Changing anything in the Mac game, its build, tests or releases.
- New content. Features follow the Mac game as of 1.3.0.

## Anti-goals (would make it a failure even if it runs)

- Pom moving differently from the Mac game (a jump that works on the Mac failing in the browser, or the reverse).
- Touch controls that make the game unfair on a phone (the touch layout must not cover the play area that matters).
- Pulling in third-party code, fonts, music or art from the internet. Everything is the project's own.
- A slow first load on a phone (target: playable title screen in under 3 s on a mid-range phone over 4G).

## Constraints (carried over from the project)

- Original characters, art and music only. Nothing downloaded: no frameworks, no npm packages, no CDNs, no web fonts.
  Plain JavaScript (ES modules) + HTML + Canvas 2D + Web Audio. The JS tests run with the Node already on the Mac.
- The repository is public: the browser files, workflow and docs describe only what players can see.
- Commits use the noreply address; each GitHub release stays separate (the browser site is not a release).
- The user's real save is never touched; the browser keeps its own save.

## Approaches considered

1. **Swift compiled to WebAssembly for the rules, JavaScript for screen and sound.** One copy of the rules, so physics
   could never drift. Rejected: the toolchain is a large download (breaks "nothing downloaded") and visitors would load
   several megabytes before the title screen.
2. **Plain JavaScript rewrite of everything (chosen).** The rules (`Sources/Core`, ~3,800 lines), the drawing
   (`Sources/Game/Art` and views) and the synthesized audio (`Sources/Game/Audio`) are ported line by line. Canvas 2D
   has nearly the same drawing commands as Core Graphics, so the art carries over almost one for one. Small download;
   two copies of the rules, kept equal by recorded replays (below). Since 1.3 is the last major update, they will
   rarely change.
3. **JavaScript rules + pictures and songs exported from the Mac app.** Exact look with less drawing code, but the
   art drawn to fit its place (tiles that depend on their neighbours, bridges, belts, ropes of any length) can't be
   exported, and the page would be several megabytes of audio.

The user asked for "as similar as possible to the Mac game" and left the how to Claude; approach 2 was chosen.

## Design

### Layout in the repository

```
web/
  index.html            the page: a full-window canvas, the touch layer, nothing else
  manifest.webmanifest  name, icons, landscape; lets phones add it to the home screen
  icon-*.png            exported once from the Mac icon tool (tools/MakeIcon.swift), not downloaded
  js/core/…             the rules, one JS module per Swift file in Sources/Core (same names, same structure)
  js/game/…             scenes, art, audio, input, touch, router: one module per Swift file in Sources/Game
  test/…                Node tests: unit tests ported from Tests/, the replay checker, the audio checker
.github/workflows/pages.yml  publishes web/ plus Resources/levels and Resources/worlds.json to GitHub Pages
tools/web/serve.sh      local preview: copies the level data next to web/ and starts python3's http.server
tools/web/record.swift  (or a test filter) writes the golden replays from the Mac rules
```

The level files stay in `Resources/` (one source); the Pages workflow and the local preview copy them in. `web/`
never holds its own copy in git.

### The rules (js/core)

- A faithful port of `Sources/Core`: same names, same constants (`Tuning`), same order of operations, plain JS numbers
  (IEEE doubles, like Swift's `Double`). Integer maths that relies on Swift `Int` stays integer (`Math.trunc`, no
  floating drift). Random numbers use the same generator and seeds as the Swift code.
- Fixed step of 1/120 s, the same accumulator as the Mac game, so frame rate never changes the physics.
- Level loading reads the same JSON; tile map, actors, ropes, sections, lessons, the plane, bosses — everything.
- Saves: the same save data shape (`SaveData`), stored in `localStorage` under one key, with the same "old saves load"
  rules. Maker slots in a second key. If storage is unavailable (private browsing), the game still plays and says
  progress won't be kept.
- Maker codes: the same `PJP1:` format. Raw DEFLATE through the browser's built-in `CompressionStream('deflate-raw')`
  / `DecompressionStream`, so a code made in the browser opens on the Mac and the reverse. Same limits and refusals.
- Community hub: reads `hub/index.json` from raw.githubusercontent.com exactly like the Mac game (same checks, same
  "Can't reach the hub right now"). Share opens the same GitHub issue page in a new tab and copies the code with the
  clipboard API when allowed.

### Proving the rules match (the most important check)

- **Golden replays.** A Swift test tool runs the Mac rules on every level with the existing bots and scripted inputs
  (route bot, sled bot, Santa bot, floe bot, plus a short scripted input per level) and writes, every 30 steps, Pom's
  position, velocity, hearts, peppermints, ornaments and level state to `web/test/golden/<level>.json` (inputs + trace).
- The JS replay checker feeds the same inputs to the JS rules and compares every sample. Tolerance: positions within
  0.01 px; any difference fails with the first step and field that differ. These run in Node with `node web/test/run.js`.
- The ported unit tests (save, quest, maker, hub, tutorial plan, lessons…) run the same way.
- Re-recording goldens is only ever done from the Mac rules, never from the JS.

### Drawing (js/game/art)

- Each art file ports its Core Graphics drawing to Canvas 2D: paths, fills, strokes, gradients, the outline style,
  the palette. Textures are drawn once into offscreen canvases and cached, like the Mac `TextureCache`.
- The logical screen stays 1280×720 and is scaled to fit the window, letterboxed like the Mac's aspect fit.
  Device-pixel-ratio is honoured so text and edges stay sharp on phones; the drawing scale is capped on very large
  screens to keep phones fast.
- Scenes (title, map, level, cutscenes, results, ending, credits, Santa's List, Maker World map, editor, hub, Admin
  Panel, pause and settings) are rebuilt with a small scene-graph of our own that mirrors the SpriteKit nodes the Mac
  code uses (position, scale, alpha, z, children, simple actions such as fades and waits), so the ported scene code
  reads like the Swift.
- Text: `Avenir-Black`/`Avenir-Heavy` as on the Mac. Apple devices have Avenir, so they match exactly; elsewhere the
  font stack falls back to the closest built-in heavy sans (`"Avenir Next", "Segoe UI Black", Roboto, sans-serif` with
  weight 900). No web font is downloaded.
- **Visual check:** for a list of screens (title, each world map, one shot per level at fixed spots, each cutscene,
  Santa's List, editor, hub), the Mac app's `--screenshot` and the browser page (headless Chrome with a matching debug
  query string, e.g. `?scene=map&frames=60`) are captured side by side for review. Differences are looked at by eye;
  a rough pixel-difference score flags the ones to look at first.

### Sound (js/game/audio)

- The synthesizer and the songs are ported to make the same sample buffers, played through Web Audio. A Node check
  renders a few seconds of every song and sound in both and compares the samples (small tolerance).
- Browsers only start sound after a tap or key press: the title screen's "Press Enter or tap to start" doubles as that.
- Music and sound volumes are the same settings as on the Mac.

### Input and touch controls

- Keyboard: the same keys as the Mac (arrows/WASD, Space/Z jump, X/Shift roll, C whip, Esc/P pause, Enter confirm).
- Game controllers through the browser's Gamepad API, mapped like the Mac's controller buttons.
- Touch (shown only on touchscreens, hidden the moment a key or controller is used, shown again on the next touch):
  - **Floating stick** on the left 40% of the screen: the stick appears where the thumb lands, a drag of about one
    thumb-width gives full speed, up past a threshold is "up" (ropes, lights, alt-jump as on the Mac), down is
    "down" (drop through, stomp, alt-roll). It snaps back and disappears when the thumb lifts.
  - **Jump** (large), **Roll** and **Whip** on the right, as in the chosen mockup; Pause at the top centre.
  - Several touches at once (move + jump + roll) are supported; buttons are semi-transparent and placed in the lower
    corners so they don't cover where Pom usually is.
  - Menus, the map and the editor are played by tapping, like clicks on the Mac.
- A phone held upright shows "Turn your phone sideways to play" with Pom; tablets and computers play in any shape.
- The game pauses itself when the tab is hidden, like the Mac game does when it loses focus.

### Maker World on touch

- Tap to place, drag to paint tiles (one-finger), the palette's Eraser instead of right-click, two fingers drag the
  view, Undo button (⌘Z / Ctrl+Z on a keyboard). The Size panel, Share panel and limits are the same as on the Mac.
- "Paste a code" opens a text box to paste into (browsers don't let a page read the clipboard on its own).

### Differences from the Mac game (the only ones)

- No Auto Update switch (the page is always current); the What's New card shows once per web version, using the same
  `WhatsNew` text.
- The Admin Panel exists only as Santa's reward.
- Progress is per browser and device; settings say clearing the site's data erases it.
- Fullscreen uses the browser's fullscreen (a settings toggle, where the browser allows it).

### Publishing

- `.github/workflows/pages.yml`: on a push to `main` that changes `web/`, `Resources/levels` or `Resources/worlds.json`,
  it runs the JS tests (Node is preinstalled on GitHub's runners), assembles `web/` + level data, and publishes with
  GitHub's own Pages actions. The repository's Pages setting is switched to "GitHub Actions" once (the release step).
- Version: the page shows the Mac version it matches ("1.3.0") in the title screen corner and uses it for the
  What's New card.
- The README/release notes get one line linking to the browser version.

## Calls made after the builder check (the user left the how to Claude)

1. **Version pinning.** The browser version matches 1.3.0. Every golden file records a hash of `Sources/Core` and of
   its level file. The Pages workflow recomputes both and refuses to publish on a mismatch, so a later Mac patch can't
   silently leave the site on old rules. Re-recording the goldens becomes a step of any future Mac release.
2. **Maths differences.** JS uses the same formulas. Golden samples must match within 0.01 px. If a mismatch is traced
   to a last-bit `sin`/`cos`/`atan2` difference between Darwin and V8, the fix is a JS maths helper that reproduces
   Darwin's result for the arguments used, never a looser tolerance.
3. **Replay coverage.** The recorder uses its own seeded random input streams from the start and every checkpoint
   (no Tests/ helpers needed), with longer, whip/stomp-heavy streams on boss levels. Golden runs don't need to beat a
   level: the Mac tests already prove every level can be beaten, and the goldens prove the rules are identical.
4. **Screenshot review.** Claude reviews the pairs while building. Before Pages is switched on, the user is shown the
   side-by-side pairs and asked to go ahead (switching Pages on is a publish step).
5. **Admin Panel naming.** In the browser files the screen is `AdminPanelScene`, opened only by Santa's reward;
   a check reads the published folder for any name it shouldn't carry.
6. README only gets the link; the published 1.3.0 release is not edited.

## Left to the builder

- Module boundaries inside `js/game` beyond "one per Swift file", the scene-graph details, and the exact touch sizes
  (tune on a phone-sized viewport in the built-in browser and in the iOS Simulator's Safari).
- How many scripted replays per level beyond the existing bots, as long as every level and every boss is covered.
- Performance tuning (texture caching, chunked tile drawing as on the Mac) to keep 60 fps on a mid-range phone.
