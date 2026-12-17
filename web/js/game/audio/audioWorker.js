// Renders sounds and songs away from the game loop (the Mac game does the same on a background queue).
import { renderSFX, SFXIds } from './SFX.js';
import { renderSong } from './Songs.js';

self.onmessage = ({ data }) => {
  if (data.kind === 'sfx') {
    for (const id of SFXIds) { const s = renderSFX(id); self.postMessage({ kind: 'sfx', id, samples: s }, [s.buffer]); }
  } else if (data.kind === 'song') {
    const s = renderSong(data.id);
    self.postMessage({ kind: 'song', id: data.id, samples: s }, s ? [s.buffer] : []);
  }
};
