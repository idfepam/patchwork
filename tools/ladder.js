// Calibrates how strong each night's rival is (the q in LADDERS.draft in game.js).
// Run: node tools/ladder.js   — prints the q values to copy into game.js.
//
// A newcomer is a creature of that night's size and stage made the way a sensible beginner
// would: random parts, the best-fed of four layouts (arrangedBuild). For every night it finds the
// rival strength whose group of 16 library rivals (as tools/export_data.js picks them) the
// newcomer beats about as often as TARGET says. Players who build strains do better than this.
const G = require('../game.js');

const TARGET = [70, 62, 55, 50, 46, 42, 38, 34, 30, 27]; // newcomer win %, night 1 to 10
const PER = 16, NEWCOMERS = 60;

const rnd = G.mulberry32(G.hashSeed('library', 1)), pools = {};
const out = [];
G.LADDERS.draft.forEach(([k, q, stage, growth = 0], night) => {
  const key = [k, stage, G.levelOf(growth)].join('/');
  if (!pools[key]) {
    pools[key] = Array.from({ length: 150 }, () => G.arrangedBuild(rnd, k, stage, growth));
    for (const c of pools[key]) c.wr = G.winRate(c, 40, 99, k);
    pools[key].sort((a, b) => a.wr - b.wr);
  }
  const pool = pools[key];
  const me = Array.from({ length: NEWCOMERS }, (_, i) => G.arrangedBuild(G.mulberry32(5000 + night * 100 + i), k, stage, growth));
  const groupAt = (qq) => {
    const mid = Math.floor(qq * (pool.length - 1));
    const lo = Math.max(0, Math.min(pool.length - PER, mid - PER / 2));
    return pool.slice(lo, lo + PER);
  };
  const rate = (group) => {
    let w = 0, n = 0;
    me.forEach((m, i) => group.forEach((r, j) => {
      const res = G.simulate(m, r, i * 31 + j + 1, false);
      w += res.winner === 0 ? 1 : res.winner === -1 ? 0.5 : 0;
      n++;
    }));
    return (100 * w) / n;
  };
  let best = null;
  for (let s = 0; s <= 20; s++) {
    const qq = s / 20, v = rate(groupAt(qq)), d = Math.abs(v - TARGET[night]);
    if (!best || d < best.d) best = { q: qq, v, d };
  }
  out.push(best.q);
  console.log(`night ${night + 1}: q ${q} -> ${best.q}, newcomers win ${best.v.toFixed(0)}% (target ${TARGET[night]}%)`);
});
console.log('\nq values:', JSON.stringify(out));
