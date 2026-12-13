// Collects the creature art into godot/data/art.json: one SVG fragment per part, drawn in the
// 260x180 creature frame, plus the four bodies with their cuffs. The game composes and
// rasterises them at run time (ui/creature_art.gd).
// Sources, newest wins: art/figma-export/redraw-2 (the remaining parts, in batches), art/figma-export/redraw-1 (parts drawn to the art brief),
// art/figma-export/cuff-bodies (bodies with cuffs), art/figma-export/parts (placeholders).
// Run: node tools/export_art.js
const fs = require('fs');
const path = require('path');
const G = require('../game.js');

const ART = path.join(__dirname, '..', 'art', 'figma-export');
const read = (...p) => { const f = path.join(ART, ...p); return fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : null; };
const inner = (svg) => svg.replace(/^[\s\S]*?<svg[^>]*>/, '').replace(/<\/svg>\s*$/, '').trim();
const noIds = (s) => s.replace(/ id="[^"]*"/g, '');
// '<g ...>X</g>' -> X (outermost group only)
const unwrap = (s) => { const m = s.match(/^<g[^>]*>([\s\S]*)<\/g>$/); return m ? m[1] : s; };

const parts = {};
for (const p of G.PARTS) {
  if (p.home === 'core') continue;
  const redrawn = read('redraw-2', p.id + '.svg') || read('redraw-1', p.id + '.svg'), old = read('parts', p.id + '.svg');
  const src = redrawn || old;
  if (!src) { console.warn('no art for', p.id); continue; }
  let body = unwrap(inner(src)), limb = false, pin = null;
  if (G.LIMBS.includes(p.home)) {
    // Limbs are drawn from the hip joint at (0, 0); the file pins them at one pair of legs.
    const m = body.match(/^<g transform="translate\(([-\d.]+) ([-\d.]+)\)">([\s\S]*)<\/g>$/);
    if (!m) throw new Error('limb not pinned as expected: ' + p.id);
    limb = true; pin = +m[2]; body = m[3];
  }
  parts[p.id] = { svg: noIds(body), limb, pin_y: pin, redrawn: !!redrawn };
}

const INK = { bear_body: '#3a2417', toad_body: '#2c3d14', dynamo_core: '#2b333d', fungal_trunk: '#5b4a2c',
  armadillo_body: '#3e3226', python_body: '#3b2d17', pitcher_body: '#2c4419',
  honey_badger_body: '#120f0d', salamander_body: '#0b0b0e', puffer_body: '#4a3713' };
const SKIN = { bear_body: '#8a5a3b', toad_body: '#6f8f3a', dynamo_core: '#7d8a99', fungal_trunk: '#d8c9a8',
  armadillo_body: '#a08a6e', python_body: '#b89a5a', pitcher_body: '#6a9a3a',
  honey_badger_body: '#2e2a28', salamander_body: '#1f1f24', puffer_body: '#d8b45a' };
const bodies = {};
for (const id of Object.keys(SKIN)) {
  if (!read('cuff-bodies', id + '_v2_with_cuffs.svg')) { console.warn('no art for body', id); continue; }
  const src = inner(read('cuff-bodies', id + '_v2_with_cuffs.svg'));
  const m = src.match(/^<g id="[^"]*">([\s\S]*?)<\/g><g id="cuffs">([\s\S]*)<\/g>$/);
  if (!m) throw new Error('body file not as expected: ' + id);
  const cuffs = {};
  for (const el of m[2].match(/<(path|circle|rect|ellipse)[^>]*\/>/g) || []) {
    const s = (el.match(/ id="(head|hind|front)-cuff/) || [])[1];
    if (!s) throw new Error('cuff piece without a socket: ' + el.slice(0, 60));
    cuffs[s] = (cuffs[s] || '') + noIds(el);
  }
  bodies[id] = { svg: noIds(m[1]), cuffs, skin: SKIN[id], ink: INK[id] };
}

const art = {
  frame: [260, 180], stand: [125, 162], size: [0.7, 0.85, 1, 1.08],
  // Where the placeholder parts are pinned, and the joint points of the art brief.
  at: { head: [180, 74], back: [125, 84], tail: [78, 92], hind: [94, 100], front: [160, 100], core: [125, 100] },
  joint: { head: [168, 82], front: [160, 98], hind: [94, 98], tail: [84, 93], back: [125, 88] },
  far: { shift: [-14, -3], tint: [0.62, 0.62, 0.64] },
  shade: 'M-40 118Q125 104 300 118V220H-40Z',
  blank: {
    skin: '#ded9cc', ink: '#8d8778',
    head: '<circle cx="6" r="16" fill="#ded9cc" stroke="#a9a290" stroke-dasharray="5 4"/>',
    body: '<ellipse cx="125" cy="97" rx="50" ry="24" fill="#ded9cc" stroke="#a9a290" stroke-dasharray="5 4"/>',
    limb: '<rect x="-6" y="0" width="12" height="60" rx="5" fill="#ded9cc" stroke="#a9a290" stroke-dasharray="5 4"/>',
  },
  parts, bodies,
};
const to = path.join(__dirname, '..', 'godot', 'data', 'art.json');
fs.writeFileSync(to, JSON.stringify(art));
console.log(`art.json: ${Object.keys(parts).length} parts (${Object.values(parts).filter((p) => p.redrawn).length} drawn to the brief), ${Object.keys(bodies).length} bodies, ${(fs.statSync(to).size / 1024).toFixed(0)} KB`);
