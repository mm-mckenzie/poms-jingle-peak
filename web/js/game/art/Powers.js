// The power-up colours and words, from Sources/Game/Scenes/Prompt.swift (shared by art and screens).
import { Palette } from './Palette.js';
export const PowerText = {
  color: p => ({ gustScarf: Palette.ice, rocketSled: Palette.gold, stickyMittens: Palette.mint, jingleBoots: Palette.berry })[p],
  help: p => ({ gustScarf: 'Jump again in mid-air, then hold Jump to glide', rocketSled: 'It drives itself! Just jump the gaps', stickyMittens: 'Hold toward a wall to cling, then Jump to spring off', jingleBoots: 'Press Down in mid-air to stomp through frozen blocks' })[p],
  ends: p => ({ gustScarf: 'Scarf ends here', rocketSled: 'Sled stops here', stickyMittens: 'Mittens end here', jingleBoots: 'Boots end here' })[p],
  over: p => ({ gustScarf: "The scarf's wind is used up", rocketSled: 'End of the sled ride', stickyMittens: 'The mittens have lost their stick', jingleBoots: 'The boots have lost their jingle' })[p],
};
