// Archetype check: do focused builds beat plain damage, does no archetype dominate, and does
// every archetype have a counter? Run: node tools/archetypes.js [--quick]
//
// Players (each makes several adult creatures, all parts at level 1, no genes, no quirk):
//   random   a random set of parts, the best-fed of four arrangements (how rivals are made today)
//   damage   the parts with the most raw damage in every socket, ignoring feeding and synergy
//   best     the strongest creature an optimiser finds from all parts (the open meta)
//   <arch>   the strongest creature an optimiser finds from the archetype's own parts, plus
//            plain parts only where the archetype has nothing for a socket
// The optimiser samples layouts and keeps the one that wins most against a field of random builds.
const G = require('../game.js');

const QUICK = process.argv.includes('--quick');
const STAGE = 2; // adult: all six sockets, no apex
const BUILDS = QUICK ? 4 : 8; // creatures per player
const TRIES = QUICK ? 50 : 120; // layouts the optimiser tries per creature
const FIELD = QUICK ? 24 : 40; // random builds the optimiser scores against
const SEEDS = QUICK ? 2 : 3; // fights per pairing in the final tables
const ARCHES = ['bleed', 'venom', 'storm', 'bulwark', 'endure', 'swarm'];

const open = G.STAGES[STAGE].sockets;
const rolesOf = (p) => (p.arch || []).map((a) => [a.replace(/[+*]$/, ''), a.slice(-1)]);
const inArch = (p, arch) => rolesOf(p).some(([a]) => a === arch);
const pct = (x) => (x * 100).toFixed(0).padStart(3) + '%';

const score = (a, b, seed) => {
  const w = G.simulate(a, b, seed, false).winner;
  return w === 0 ? 1 : w === -1 ? 0.5 : 0;
};
const make = (sel) => G.build(sel, { stage: STAGE });

const fieldRnd = G.mulberry32(4242);
const fieldSels = Array.from({ length: FIELD }, () => G.randomSel(fieldRnd, null, open));
let field = [];
const vsField = (c, salt) => field.reduce((s, o, i) => s + score(c, o, salt + i), 0) / field.length;

// A random layout from a pool of parts: one fitting part per socket where the pool has one.
function sample(rnd, pool) {
  const sel = {};
  const left = G.shuffle(pool, rnd);
  for (const id of G.shuffle(open, rnd)) {
    const i = left.findIndex((p) => G.fits(p, id));
    if (i >= 0) sel[id] = left.splice(i, 1)[0].id;
  }
  return sel;
}
// Parts with no archetype role at all would be plain filler; every part has one today, so
// filler is the strongest-health part of any kind that fits a socket the archetype leaves empty.
function fill(sel) {
  for (const id of open) {
    if (sel[id]) continue;
    const used = new Set(Object.values(sel));
    const p = G.PARTS.filter((q) => G.fits(q, id) && !used.has(q.id)).sort((a, b) => (b.stats.hp || 0) - (a.stats.hp || 0))[0];
    if (p) sel[id] = p.id;
  }
  return sel;
}
function optimise(rnd, pool, salt) {
  let best = null;
  for (let i = 0; i < TRIES; i++) {
    const sel = fill(sample(rnd, pool));
    for (const way of [sel, G.limbSwap(sel, open)]) {
      if (!way) continue;
      const c = make(way);
      c.wr = vsField(c, salt + i * 101);
      if (!best || c.wr > best.wr) best = c;
    }
  }
  return best;
}

const DMG = (p) => (p.stats.atk || 0) * 1 + (p.stats.crit || 0) * 0.3 + (p.stats.spd || 0) * 0.1
  + p.rules.reduce((n, r) => n + (r.dmg || 0) + (r.pierce || 0), 0);
function damageBuild(rnd) {
  const sel = {}, used = new Set();
  for (const id of G.shuffle(open, rnd)) {
    const pick = G.PARTS.filter((p) => G.fits(p, id) && !used.has(p.id))
      .map((p) => [DMG(p) + rnd() * 0.5, p]).sort((a, b) => b[0] - a[0])[0];
    if (pick) { sel[id] = pick[1].id; used.add(pick[1].id); }
  }
  return make(sel);
}

function evaluate(log) {
field = fieldSels.map(make);
const players = {};
const t0 = Date.now();
players.random = Array.from({ length: BUILDS }, (_, i) => G.arrangedBuild(G.mulberry32(10 + i), null, STAGE));
players.damage = Array.from({ length: BUILDS }, (_, i) => damageBuild(G.mulberry32(20 + i)));
players.best = Array.from({ length: BUILDS }, (_, i) => optimise(G.mulberry32(30 + i), G.PARTS, 7000 + i));
for (const a of ARCHES) {
  const pool = G.PARTS.filter((p) => inArch(p, a));
  players[a] = Array.from({ length: BUILDS }, (_, i) => optimise(G.mulberry32(40 + i * 7 + a.length), pool, 9000 + i));
}

const names = Object.keys(players);
const vs = (A, B) => {
  let s = 0, n = 0;
  A.forEach((a, i) => B.forEach((b, j) => {
    for (let k = 0; k < SEEDS; k++) { s += score(a, b, 31 * i + 7 * j + k + 1); n++; }
  }));
  return s / n;
};
const table = {};
for (const a of names) { table[a] = {}; for (const b of names) table[a][b] = a === b ? 0.5 : vs(players[a], players[b]); }

if (log) console.log(`Archetype check: ${BUILDS} creatures per player, ${TRIES} layouts tried, ${FIELD}-build field (${((Date.now() - t0) / 1000).toFixed(0)}s)\n`);
if (log) console.log('Win rate of the row against the column');
if (log) console.log(''.padEnd(9) + names.map((n) => n.slice(0, 6).padStart(7)).join(''));
if (log) for (const a of names) console.log(a.padEnd(9) + names.map((b) => (a === b ? '    -  ' : pct(table[a][b]).padStart(7))).join(''));

const label = (c) => G.SOCKET_IDS.filter((s) => c.at[s]).map((s) => c.at[s].name.split(' ')[0]).join(', ');
if (log) console.log('\nA typical creature per archetype');
const strainsOf = (c) => G.ARCH_IDS.filter((a) => c.strain[a].tier).map((a) => `${a} ${c.strain[a].size}`).join(', ');
if (log) for (const a of ['best', ...ARCHES]) console.log(`${a.padEnd(9)}${label(players[a][0])}  [${strainsOf(players[a][0])}]`);
if (log) console.log('\nThe open meta: every creature the optimiser found from all parts');
if (log) for (const c of players.best) console.log(`  ${label(c)}  [${strainsOf(c)}]`);

// The three rules.
let failed = 0;
const check = (name, ok, detail) => { if (log) console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${detail ? ' — ' + detail : ''}`); if (!ok) failed++; };
if (log) console.log('');
for (const a of ARCHES) check(`${a} beats the damage stacker`, table[a].damage > 0.5, pct(table[a].damage));
for (const a of ARCHES) {
  const avg = ARCHES.filter((b) => b !== a).reduce((s, b) => s + table[a][b], 0) / (ARCHES.length - 1);
  check(`${a} does not dominate the other archetypes`, avg <= 0.65, `${pct(avg)} on average`);
  check(`${a} is worth playing`, avg >= 0.35, `${pct(avg)} on average`);
}
for (const a of ARCHES) {
  const counters = ARCHES.filter((b) => b !== a && table[b][a] >= 0.55);
  check(`${a} has a counter`, counters.length > 0, counters.join(', ') || 'none');
}
const metaAvg = ARCHES.reduce((s, a) => s + table.best[a], 0) / ARCHES.length;
// The strongest creatures from all parts should be built around strains (focused or two-way
// hybrids), not piles of unrelated parts.
const withStrain = players.best.filter((c) => G.ARCH_IDS.some((a) => c.strain[a].tier > 0)).length / players.best.length;
check('piles of unrelated parts do not beat focused builds', withStrain >= 0.75 || metaAvg <= 0.55, `the optimiser's best creatures: ${pct(withStrain)} use a strain, and they win ${pct(metaAvg)} against single-archetype builds`);
const focusAvg = ARCHES.reduce((s, a) => s + table[a].random, 0) / ARCHES.length;
check('focused builds beat sensible random builds', focusAvg > 0.55, `${pct(focusAvg)} on average`);
if (log) console.log(failed ? `\n${failed} checks failed` : '\nall archetype checks passed');
const avgs = Object.fromEntries(ARCHES.map((a) => [a, ARCHES.filter((b) => b !== a).reduce((s, b) => s + table[a][b], 0) / (ARCHES.length - 1)]));
const counters = Object.fromEntries(ARCHES.map((a) => [a, ARCHES.filter((b) => b !== a && table[b][a] >= 0.55).length]));
return { failed, table, avgs, counters, withStrain, meta: metaAvg, focus: focusAvg, vsDamage: Object.fromEntries(ARCHES.map((a) => [a, table[a].damage])) };
}
module.exports = { evaluate };
if (require.main === module) process.exitCode = evaluate(true).failed ? 1 : 0;
