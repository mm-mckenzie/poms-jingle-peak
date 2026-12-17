// A small page-level box for text the canvas can't take by itself: pasting a level code (browsers don't let a page
// read the clipboard on its own), and typing a level's name on a touch screen (which needs a real text field to
// bring up the on-screen keyboard). Styled like the game's panels.
const FONT = '"Avenir Next", Avenir, Nunito, "Arial Rounded MT Bold", system-ui, sans-serif';
let open = null;

function css(el, s) { Object.assign(el.style, s); return el; }
function button(text, color) {
  const b = document.createElement('button'); b.type = 'button'; b.textContent = text;
  css(b, { font: `900 20px ${FONT}`, color: '#fff', background: color, border: '4px solid #1B1A33', borderRadius: '26px', padding: '10px 26px', cursor: 'pointer', margin: '0 8px', minWidth: '140px', touchAction: 'manipulation' });
  return b;
}

/** Shows the box and resolves with the text (trimmed), or null when cancelled. `input`: the game's InputManager (keys go to the box meanwhile). */
export function askText({ title, note = '', value = '', placeholder = '', multiline = false, ok = 'OK', maxLength = 100000, input = null }) {
  if (open) open.cancel();
  return new Promise(resolve => {
    const back = css(document.createElement('div'), { position: 'fixed', inset: '0', background: 'rgba(14,16,40,0.6)', display: 'flex', alignItems: 'center', justifyContent: 'center', zIndex: '20', touchAction: 'auto' });
    const card = css(document.createElement('div'), { background: '#24306B', border: '5px solid #F2C14E', borderRadius: '24px', padding: '22px 26px', width: 'min(640px, 88vw)', boxSizing: 'border-box', textAlign: 'center', fontFamily: FONT, color: '#fff', boxShadow: '0 8px 0 #1B1A33' });
    const h = css(document.createElement('div'), { font: `900 26px ${FONT}`, color: '#F2C14E', marginBottom: '8px' }); h.textContent = title;
    card.appendChild(h);
    if (note) { const n = css(document.createElement('div'), { font: `800 17px ${FONT}`, marginBottom: '12px', opacity: '0.9' }); n.textContent = note; card.appendChild(n); }
    const field = document.createElement(multiline ? 'textarea' : 'input');
    if (!multiline) { field.type = 'text'; field.enterKeyHint = 'done'; }
    field.value = value; field.placeholder = placeholder; field.maxLength = maxLength;
    field.autocomplete = 'off'; field.spellcheck = false; field.setAttribute('autocapitalize', multiline ? 'off' : 'words'); field.setAttribute('autocorrect', 'off');
    css(field, { width: '100%', boxSizing: 'border-box', font: `800 20px ${FONT}`, padding: '10px 12px', borderRadius: '12px', border: '3px solid #1B1A33', resize: 'none', userSelect: 'text', webkitUserSelect: 'text' });
    if (multiline) field.rows = 4;
    card.appendChild(field);
    const row = css(document.createElement('div'), { marginTop: '16px' });
    const yes = button(ok, '#2E7D4F'), no = button('Cancel', '#3A4A8C');
    row.append(yes, no); card.appendChild(row); back.appendChild(card); document.body.appendChild(back);
    if (input) input.typingTarget = field;
    const close = v => { back.remove(); if (input) { input.typingTarget = null; input.keys.clear(); } open = null; resolve(v); };
    yes.onclick = () => close(field.value.trim());
    no.onclick = () => close(null);
    field.addEventListener('keydown', e => {
      if (e.key === 'Enter' && !multiline) { e.preventDefault(); close(field.value.trim()); }
      if (e.key === 'Escape') { e.preventDefault(); close(null); }
      e.stopPropagation();
    });
    back.addEventListener('pointerdown', e => { if (e.target === back) close(null); });
    open = { cancel: () => close(null) };
    setTimeout(() => { field.focus(); if (!multiline) field.select(); }, 30);
  });
}
export const overlayOpen = () => open != null;
