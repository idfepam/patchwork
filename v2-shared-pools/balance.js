// Balance report: node balance.js
// Fights every possible build against a fixed sample of random builds, then the top builds against each other.
const G = require('./game.js');

const bySlot = G.SLOTS.map((s) => G.PARTS.filter((p) => p.slot === s.id));
const all = [];
(function walk(i, sel) {
  if (i === G.SLOTS.length) { all.push(G.build(sel)); return; }
  for (const p of bySlot[i]) walk(i + 1, { ...sel, [G.SLOTS[i].id]: p.id });
})(0, {});

const score = (a, b, seed) => {
  const w = G.simulate(a, b, seed, false).winner;
  return w === 0 ? 1 : w === -1 ? 0.5 : 0;
};
const names = (c) => c.parts.map((p) => p.name.split(' ')[0]).join(' / ');
const flows = (c) => G.RES_IDS.map((r) => c.flow[r].status).filter((s) => s !== 'none').join(', ');
const pct = (x) => (x * 100).toFixed(0).padStart(3) + '%';
const avg = (list) => list.reduce((s, c) => s + c.wr, 0) / (list.length || 1);

const rnd = G.mulberry32(42);
const field = Array.from({ length: 150 }, () => all[Math.floor(rnd() * all.length)]);
let totalTime = 0, fights = 0;
for (const c of all) {
  let w = 0;
  field.forEach((o, i) => {
    const r = G.simulate(c, o, i + 1, false);
    w += r.winner === 0 ? 1 : r.winner === -1 ? 0.5 : 0;
    totalTime += r.time; fights++;
  });
  c.wr = w / field.length;
}
all.sort((a, b) => b.wr - a.wr);

console.log(`${all.length} builds, average fight ${(totalTime / fights).toFixed(1)}s`);
console.log(`win rate vs random builds: best ${pct(all[0].wr)}, median ${pct(all[all.length >> 1].wr)}, worst ${pct(all[all.length - 1].wr)}`);

console.log('\nTop 10 vs random builds');
for (const c of all.slice(0, 10)) console.log(pct(c.wr), names(c), '|', flows(c));

// The meta: top 5% of builds fighting each other. A healthy game has no build that beats all of them.
const top = all.slice(0, Math.floor(all.length * 0.05));
for (const c of top) {
  let w = 0;
  top.forEach((o, i) => { if (o !== c) w += (score(c, o, i + 1) + score(c, o, i + 5001)) / 2; });
  c.meta = w / (top.length - 1);
}
top.sort((a, b) => b.meta - a.meta);
console.log(`\nTop 10 inside the meta (top ${top.length} builds vs each other)`);
for (const c of top.slice(0, 10)) console.log(pct(c.meta), names(c), '|', flows(c));

console.log('\nPart: average win rate | share of meta builds using it (25% or 14% would be even)');
for (const p of G.PARTS) {
  const using = all.filter((c) => c.parts.includes(p));
  const share = top.filter((c) => c.parts.includes(p)).length / top.length;
  console.log(p.name.padEnd(20), pct(avg(using)), pct(share));
}

// Does feeding matter? A chain is a resource the build both makes and eats.
console.log('\nWorking chains: average win rate | share of meta builds');
for (let n = 0; n <= 3; n++) {
  const using = all.filter((c) => c.chains === n);
  console.log(`${n} chains`.padEnd(20), pct(avg(using)), pct(top.filter((c) => c.chains === n).length / top.length), `(${using.length} builds)`);
}
console.log('\nFlow problem: average win rate | share of meta builds');
for (const status of ['spill', 'starved']) {
  const using = all.filter((c) => G.RES_IDS.some((r) => c.flow[r].status === status));
  console.log(`any ${status}`.padEnd(20), pct(avg(using)), pct(top.filter((c) => using.includes(c)).length / top.length), `(${using.length} builds)`);
}
