// Port of Sources/Core/WhatsNew.swift. The browser shows the card once per version, the first time the page opens on it
// after the player has already played an earlier one.
import { Version } from './Update.js';
export const WhatsNew = {
  version: '1.3.0',
  name: '1.3: The Road North',
  lines: [
    'World 3, The Road North: 8 new levels, Jingle Boots, and a flight to the North Pole',
    'Free Santa, then find all 66 golden ornaments for his secret reward',
    'Snowman School is shorter: the basics, then one class for each world',
  ],
  /** `greeted` is the last version whose card was closed; a brand-new player ('') isn't greeted. */
  shouldGreet(greeted, current = WhatsNew.version) {
    const c = Version.parse(current), g = Version.parse(greeted);
    return !!c && !!g && g.lt(c);
  },
};
