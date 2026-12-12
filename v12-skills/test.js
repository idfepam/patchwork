// Checks that guard the rules the game relies on. Run: node test.js
// Exits 1 if anything fails.
const { execFileSync } = require('child_process');
const crypto = require('crypto');
const G = require('./game.js');
const Feel = require('./feel.js');

// Called by the cross-process check below: print a digest of what one seed produces.
const digest = (seed) => {
  const ladder = G.makeLadder(G.LADDERS.draft, G.hashSeed(seed, 'ladder'));
  const eggs = G.eggOffer(G.stream(seed, 'eggs'), 3);
  const offer = G.draftOffer({}, G.stream(seed, 'forage', 3, 1), 3, null).map((p) => p.id);
  const fight = G.simulate(ladder[0], ladder[1], G.hashSeed(seed, 'fight', 0), true);
  const text = JSON.stringify([ladder.map((c) => [c.sel, c.quirk, c.apex]), eggs, offer, fight.winner, fight.time, fight.events.length]);
  return crypto.createHash('sha1').update(text).digest('hex');
};
if (process.argv[2] === 'digest') { console.log(digest(+process.argv[3])); process.exit(0); }

let failed = 0;
const check = (name, ok, detail) => { console.log(`${ok ? 'ok  ' : 'FAIL'} ${name}${detail ? ' — ' + detail : ''}`); if (!ok) failed++; };

// --- the random generator is ours: these numbers must never change, or every shared seed breaks ---
{
  const r = G.mulberry32(1);
  const first = [r(), r(), r()].map((x) => Math.floor(x * 4294967296));
  check('generator gives its pinned first numbers', first.join() === '2693262067,11749833,2265367787', first.join());
  check('seed hash gives its pinned value', G.hashSeed('a', 1) === 2535666527 && G.dailySeed(new Date('2026-12-11T10:00:00Z')) === 2874573860);
  check('seed text round-trips', [0, 1, 123456789, 4294967295].every((n) => G.parseSeed(G.seedText(n)) === n) && G.parseSeed('zzzzzzzz') === null && G.parseSeed('') === null);
}

// --- shuffle: 4 items, 24,000 shuffles, each of the 24 orders near 1,000 ---
{
  const r = G.mulberry32(77), counts = {};
  for (let i = 0; i < 24000; i++) { const k = G.shuffle([0, 1, 2, 3], r).join(''); counts[k] = (counts[k] || 0) + 1; }
  const chi = Object.values(counts).reduce((s, n) => s + (n - 1000) ** 2 / 1000, 0);
  check('shuffle is unbiased', Object.keys(counts).length === 24 && chi < 41.6, `chi-square ${chi.toFixed(1)} (bias above 41.6)`);
}

// --- same seed, same fight; same seed, same run, also in another process ---
{
  const r = G.mulberry32(5);
  let same = 0;
  for (let i = 0; i < 60; i++) {
    const a = G.arrangedBuild(r, 6), b = G.arrangedBuild(r, 6);
    const x = G.simulate(a, b, 1000 + i, true), y = G.simulate(a, b, 1000 + i, true);
    if (JSON.stringify(x) === JSON.stringify(y)) same++;
  }
  check('a fight replays exactly from its seed', same === 60, `${same} of 60`);
  const here = digest(4242), there = execFileSync(process.execPath, [__filename, 'digest', '4242']).toString().trim();
  check('a seed gives the same run in a new process', here === there, here.slice(0, 12));
  const distinct = new Set([1, 2, 3, 4, 5, 6].map((n) => G.eggOffer(G.stream(n, 'eggs'), 3).map((e) => e.body + e.quirk).join()));
  check('different seeds give different eggs', distinct.size >= 5, `${distinct.size} of 6 distinct`);
  // What you do on one day cannot change another day: each purpose has its own stream.
  const day3 = () => G.shuffle([1, 2, 3, 4, 5, 6, 7], G.stream(99, 'sites', 3)).join('');
  const before = day3();
  for (let i = 0; i < 50; i++) G.stream(99, 'forage', 1, i)();
  check('extra forages on day 1 do not change day 3', before === day3());
}

// --- saves: round trip, crash half-way, newer version, bad data ---
{
  const mem = () => { const m = {}; return { m, getItem: (k) => (k in m ? m[k] : null), setItem(k, v) { m[k] = String(v); }, removeItem(k) { delete m[k]; } }; };
  const run = (food) => ({ seed: 7, rank: 2, lives: 3, stage: 1, food, day: 3, fights: 2, sel: { core: 'bear_body', head: 'wolf_head' }, owned: { bear_body: true, wolf_head: true },
    spent: {}, growth: { wolf_head: 2 }, genes: [], sites: [{ type: 'feast' }], remains: [], phase: 'draft' });
  const s = mem();
  check('a run saves', G.saveSlot(s, 'run', run(7)) === null && G.saveSlot(s, 'run', run(4)) === null);
  const a = G.loadSlot(s, 'run', 'run');
  check('a run loads back as it was', a.from === 'main' && a.data.food === 4 && a.data.version === G.SAVE_VERSION && a.data.sel.head === 'wolf_head' && Number.isInteger(a.data.version));
  s.m.run = '{"version": 1, "see'; // a write that was cut off
  const b = G.loadSlot(s, 'run', 'run');
  check('a cut-off save falls back to the one before', b.from === 'backup' && b.data.food === 7);
  s.m.run = JSON.stringify({ ...run(9), version: G.SAVE_VERSION + 1 });
  const c = G.loadSlot(s, 'run', 'run');
  check('a save from a newer version is refused, not half-loaded', c.data === null && /newer version/.test(c.error));
  const old = { ...run(5) }; // no version field at all: the first shape
  check('a save with no version counts as version 1', G.readSave(JSON.stringify(old), 'run').data.version === 1);
  const bad = [{ ...run(1), sel: { core: 'dragon_body' } }, { ...run(1), rank: 99 }, { ...run(1), food: -3 }, { ...run(1), genes: 'x' }, 'null', '[1,2]'];
  check('broken saves are rejected by validation', bad.every((d) => !!G.readSave(typeof d === 'string' ? d : JSON.stringify(d), 'run').error));
  const full = { getItem: () => null, setItem() { throw new Error('quota exceeded'); }, removeItem() {} };
  check('a failed write reports why', G.saveSlot(full, 'run', run(1)) === 'quota exceeded');
  check('a hybrid part survives a save', !G.readSave(JSON.stringify({ ...run(1), owned: { 'wolf_head+cobra_head': true, bear_body: true }, sel: { core: 'bear_body', head: 'wolf_head+cobra_head' } }), 'run').error);
  G.clearSlot(s, 'run');
  check('ending a run deletes its save and its backup', G.loadSlot(s, 'run', 'run').data === null && Object.keys(s.m).length === 0);
}

// --- feel: freezes end, shake dies away, flashes stay under three a second ---
{
  const f = Feel.create();
  f.hitStop(10, 0.12);
  f.hitStop(10.03, 0.12); // a second big hit 30 ms later
  check('time runs slow during a freeze', f.scale(10.05) === Feel.SLOW);
  check('two overlapping freezes end, within the cap', f.scale(10 + Feel.MAX_STOP + 0.001) === 1);
  for (let i = 0; i < 40; i++) f.hitStop(20 + i * 0.01, 0.12); // a burst can never lock the fight
  check('a burst of hits cannot hold the freeze', f.scale(20 + Feel.MAX_STOP + 0.001) === 1);
  f.addTrauma(0, 1); f.addTrauma(0, 1);
  check('trauma adds up but stops at 1', f.trauma[0] === 1);
  let t = 0, max = 0;
  while (!f.resting() && t < 5) { const o = f.step(1 / 60, 1); max = Math.max(max, Math.abs(o[0].x)); t += 1 / 60; }
  check('shake is back at rest within 1/decay seconds', t <= 1 / Feel.DECAY + 0.02 && f.step(1 / 60, 1)[0].x === 0, `${t.toFixed(2)}s, peak ${max.toFixed(1)}px`);
  f.addTrauma(1, 1);
  check('shake strength 0 moves nothing', f.step(1 / 60, 0)[1].x === 0);
  let flashes = 0;
  for (let i = 0; i < 100; i++) if (f.mayFlash(30 + i * 0.01)) flashes++; // 100 requests in one second
  check('no more than three flashes in a second', flashes === Feel.FLASHES_PER_SECOND, String(flashes));
}

console.log(failed ? `\n${failed} check(s) failed` : '\nall checks passed');
process.exit(failed ? 1 : 0);
