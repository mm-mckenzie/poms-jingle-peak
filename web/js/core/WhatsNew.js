// Port of Sources/Core/WhatsNew.swift. The browser shows the card once per version, the first time the page opens on it
// after the player has already played an earlier one.
import { Version } from './Update.js';
export const WhatsNew = {
  version: '1.3.1',
  name: '1.3.1',
  lines: [
    'Play in a browser too, even on a phone: mm-mckenzie.github.io/poms-jingle-peak',
    'In the browser, the game now fills the whole screen, whatever its shape',
    'In the browser, the ground no longer shows thin lines between its squares',
  ],
  /** `greeted` is the last version whose card was closed; a brand-new player ('') isn't greeted. */
  shouldGreet(greeted, current = WhatsNew.version) {
    const c = Version.parse(current), g = Version.parse(greeted);
    return !!c && !!g && g.lt(c);
  },
};
