// Tunes the strain strengths (STRAIN_POWER in game.js) against the archetype checks.
// Run: node tools/tune.js   — prints the best values; copy them into game.js.
// It searches one value at a time (coordinate descent) on the quick version of the check
// (add --full to tune on the full-size one: slower, steadier).
if (!process.argv.includes('--full')) process.argv.push('--quick');
const G = require('../game.js');
const { evaluate } = require('./archetypes.js');

const KEYS = Object.keys(G.STRAIN_POWER);
const BOUNDS = { health: [0, 0.25] };
const bound = (k, v) => Math.min((BOUNDS[k] || [0, 4])[1], Math.max((BOUNDS[k] || [0, 4])[0], v));

function loss(r) {
  let l = 0;
  for (const a of Object.keys(r.avgs)) l += (r.avgs[a] - 0.5) ** 2 + 2 * Math.max(0, 0.38 - r.avgs[a]) ** 2 + 2 * Math.max(0, r.avgs[a] - 0.62) ** 2;
  for (const a of Object.keys(r.vsDamage)) l += 2 * Math.max(0, 0.6 - r.vsDamage[a]) ** 2;
  for (const a of Object.keys(r.counters)) if (!r.counters[a]) l += 0.05;
  l += 3 * Math.max(0, r.meta - 0.75) ** 2;
  l += 3 * Math.max(0, 0.6 - r.focus) ** 2;
  return l;
}
const run = () => { const r = evaluate(false); return { r, l: loss(r) }; };
const show = (r, l) => `loss ${l.toFixed(4)} | ${Object.entries(r.avgs).map(([a, v]) => `${a} ${(v * 100).toFixed(0)}`).join(' ')} | meta ${(r.meta * 100).toFixed(0)} focus ${(r.focus * 100).toFixed(0)}`;

let best = run();
console.log('start', JSON.stringify(G.STRAIN_POWER), show(best.r, best.l));
for (let round = 0; round < 4; round++) {
  let moved = false;
  for (const k of KEYS) {
    const was = G.STRAIN_POWER[k];
    const steps = k === 'health' ? [was + 0.04, was - 0.04] : [was * 1.5 + 0.1, was * 0.6];
    for (const v of steps) {
      G.STRAIN_POWER[k] = bound(k, Math.round(v * 100) / 100);
      const t = run();
      if (t.l < best.l - 1e-4) { best = t; moved = true; console.log(`  ${k} -> ${G.STRAIN_POWER[k]}`, show(t.r, t.l)); break; }
      G.STRAIN_POWER[k] = was;
    }
  }
  console.log(`round ${round + 1}`, JSON.stringify(G.STRAIN_POWER), show(best.r, best.l));
  if (!moved) break;
}
console.log('\nbest STRAIN_POWER:', JSON.stringify(G.STRAIN_POWER));
