// Ported from Sources/Game/Scenes/TitleScene.swift.
import { P } from '../engine/geom.js';
import { Node } from '../engine/nodes.js';
import { Palette } from '../art/Palette.js';
import { UIArt, addMenuBackdrop } from '../art/UIArt.js';
import { PomNode } from '../art/PomArt.js';
import { GameScene } from './GameScene.js';
import { CornerButtons, WhatsNewCard } from './TitleParts.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
import { WhatsNew } from '../../core/WhatsNew.js';

export class TitleScene extends GameScene {
  constructor(router) {
    super(router);
    this.pom = new PomNode(); this.pomState = new Pom(new Vec2(640, 96)); this.t = 0;
  }
  didMove() {
    const size = this.size;
    this.backgroundColor = Palette.nightSky;
    addMenuBackdrop(this, 'village');
    const logo = UIArt.label("Pom's Jingle Peak", { size: 96, color: Palette.scarfWhite });
    logo.position = P(size.width / 2, size.height * 0.72); logo.zPosition = 10; this.addChild(logo);
    const sub = UIArt.label('A Christmas Eve Adventure', { size: 34, color: Palette.gold });
    sub.position = P(size.width / 2, size.height * 0.60); sub.zPosition = 10; this.addChild(sub);
    const fx = new Node(); fx.zPosition = 20; this.addChild(fx);
    this.pom.effectsLayer = fx; this.pom.setScale(1.8); this.pom.zPosition = 20;
    this.addChild(this.pom);
    this.promptText = null; this.setPrompt();
    this.pomState.body.onGround = true;
    // Where the Mac has its Auto Update switch: the Mac version this page matches.
    const ver = UIArt.label(`Version ${WhatsNew.version}`, { size: 18 }); ver.alpha = 0.6; ver.position = P(85, 688); ver.zPosition = 30; this.addChild(ver);
    this.corner = new CornerButtons(this.router); this.addChild(this.corner);
    this.card = new WhatsNewCard(this.router); this.addChild(this.card);
    this.card.tick(false, false, null, 0);      // there from the very first picture
    this.router.audio?.playMusic('title');
  }
  /// "Press Enter or Ⓐ to start, or click" on a computer; "Tap to start" on a touch screen.
  setPrompt() {
    const text = globalThis.__pomTouch === true ? 'Tap to start' : 'Press Enter or Ⓐ to start, or click';
    if (this.promptText === text) return;
    this.prompt?.removeFromParent();
    this.prompt = UIArt.label(text, { size: 36 }); this.prompt.position = P(this.size.width / 2, 96); this.prompt.zPosition = 30;
    this.addChild(this.prompt); this.promptText = text;
  }
  tick(input, dt) {
    this.t += dt;
    this.setPrompt();
    this.pom.sync(this.pomState, [], dt);
    this.pom.position = P(1060, 150);
    // Pulse by size: fading an outlined label lets its dark outline show through the letters.
    this.prompt.setScale(1 + 0.04 * Math.sin(this.t * 3));
    const ri = this.router.input;
    if (this.card.tick(ri.confirmPressed || ri.letterAPressed || input.jumpPressed, input.pausePressed, this.click, dt)) return;
    if (this.corner.tick(this.click)) return;
    if (this.anyConfirm(input)) {
      this.router.audio?.play('menuSelect');
      this.router.goMap();
    }
  }
}
