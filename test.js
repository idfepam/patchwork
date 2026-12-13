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
  const land = G.habitatMap(G.stream(seed, 'map', 2), { stage: 1, habitat: 'reef', growth: 1, parts: 4 });
  const trail = land.places.map((p) => [p.id, p.kind, p.links, p.x, p.y, p.parts || (p.pack || []).map((c) => c.sel)]);
  const pack = land.places.filter((p) => p.pack).sort((a, b) => b.pack.length - a.pack.length)[0];
  const hunted = G.hunt(ladder[3], pack.pack, G.hashSeed(seed, 'hunt', 2, pack.id), {}, false);
  const text = JSON.stringify([ladder.map((c) => [c.sel, c.quirk, c.apex]), eggs, offer, fight.winner, fight.time, fight.events.length,
    trail, hunted.won, hunted.cut, hunted.wounded]);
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
    spent: {}, growth: { wolf_head: 2 }, genes: [], wounds: ['wolf_head'], at: 'p00', moves: 3, visited: ['p00'], results: [true, false], remains: [], phase: 'draft' });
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
  // The first shape of a run save: no version field, the day's sites, no wounds or hunt.
  const { wounds, at, moves, visited, results, ...v1 } = run(5);
  const old = G.readSave(JSON.stringify({ ...v1, forages: 2, nurseLeft: 0, sites: [{ type: 'feast' }, { type: 'remains', used: true }] }), 'run');
  check('a version 1 run save is brought up to date', !old.error && old.data.version === G.SAVE_VERSION && old.data.food === 5 && Array.isArray(old.data.wounds) && old.data.at === 'den' && old.data.moves === G.MOVES && old.data.results.length === 2 && old.data.remainsUsed === true && !('sites' in old.data) && !('depth' in old.data));
  // The shape before the map: a trail of three depths, and a run that stayed on a rival until it won.
  const v3 = G.readSave(JSON.stringify({ ...v1, version: 3, wounds: ['wolf_head'], depth: 2, prey: 1, huntOver: true, dayMode: 'hunt', pending: 'hunt' }), 'run');
  check('a run saved before the map starts its day again at the den', !v3.error && v3.data.version === G.SAVE_VERSION && v3.data.at === 'den' && v3.data.moves === G.MOVES && v3.data.visited.length === 0 &&
    v3.data.huntOver === false && v3.data.dayMode === 'menu' && v3.data.pending === false && v3.data.wounds[0] === 'wolf_head' && v3.data.results.join() === 'true,true' && !('prey' in v3.data));
  const prof = G.readSave(JSON.stringify({ run: 8, ghosts: [{ rank: 0, sel: { core: 'bear_body' } }] }), 'profile');
  check('saved builds from before versions still load', !prof.error && prof.data.ghosts.length === 1 && prof.data.run === 8);
  const bad = [{ ...run(1), sel: { core: 'dragon_body' } }, { ...run(1), rank: 99 }, { ...run(1), food: -3 }, { ...run(1), genes: 'x' }, { ...run(1), wounds: ['nope'] }, { ...run(1), moves: 9 }, { ...run(1), at: 3 }, { ...run(1), results: 'x' }, 'null', '[1,2]'];
  check('broken saves are rejected by validation', bad.every((d) => !!G.readSave(typeof d === 'string' ? d : JSON.stringify({ ...d, version: G.SAVE_VERSION }), 'run').error));
  const full = { getItem: () => null, setItem() { throw new Error('quota exceeded'); }, removeItem() {} };
  check('a failed write reports why', G.saveSlot(full, 'run', run(1)) === 'quota exceeded');
  check('a hybrid part survives a save', !G.readSave(JSON.stringify({ ...run(1), version: G.SAVE_VERSION, owned: { 'wolf_head+cobra_head': true, bear_body: true }, sel: { core: 'bear_body', head: 'wolf_head+cobra_head' } }), 'run').error);
  G.clearSlot(s, 'run');
  check('ending a run deletes its save and its backup', G.loadSlot(s, 'run', 'run').data === null && Object.keys(s.m).length === 0);
}

// --- where parts may grow ---
{
  const P = G.PART_BY_ID, table = { head: ['head'], core: ['core'], tail: ['tail'], back: ['back'], front: ['front', 'hind'], hind: ['front', 'hind'] };
  check('each part fits only where it grows, limbs on either pair of legs', G.PARTS.every((p) => JSON.stringify(G.SOCKET_IDS.filter((s) => G.fits(p, s)).sort()) === JSON.stringify([...table[p.home]].sort())));
  const odd = G.build({ core: 'bear_body', head: 'elephant_legs', hind: 'tiger_claws', tail: 'wolf_head' }, { stage: 3 });
  check('a part in a socket it does not fit is not built', !odd.at.head && !odd.at.tail && odd.at.hind.id === 'tiger_claws');
  let natural = true, count = 0;
  for (let seed = 1; seed <= 6; seed++) for (const c of G.makeLadder(G.LADDERS.draft, seed)) {
    for (const [socket, id] of Object.entries(c.sel)) { count++; if (!G.fits(P[id], socket) || !c.at[socket]) natural = false; }
  }
  const r = G.mulberry32(4);
  for (let i = 0; i < 400; i++) for (const [socket, id] of Object.entries(G.randomSel(r, 1 + (i % 6), G.STAGES[i % 4].sockets))) { count++; if (!G.fits(P[id], socket)) natural = false; }
  check('every rival and every random build keeps its parts where they grow', natural, `${count} parts`);
  let bodied = true;
  for (let seed = 1; seed <= 6; seed++) for (const c of G.makeLadder(G.LADDERS.draft, seed)) if (!c.at.core) bodied = false;
  check('every rival has a body', bodied);
  const fix = G.naturalSel({ head: 'frog_legs', core: 'bear_body', front: 'tiger_claws', tail: 'wolf_head', back: 'lizard_tail' });
  check('an old layout is rearranged, not thrown away', JSON.stringify(fix.sel) === JSON.stringify({ core: 'bear_body', front: 'tiger_claws', hind: 'frog_legs', head: 'wolf_head', tail: 'lizard_tail' }) && !fix.dropped.length);
  const shut = G.naturalSel({ head: 'lizard_tail', core: 'bear_body', front: 'tiger_claws' }, G.STAGES[0].sockets);
  check('a part with no open socket of its own comes off', JSON.stringify(shut.dropped) === '["lizard_tail"]' && !shut.sel.head && shut.sel.front === 'tiger_claws');
  const run2 = { version: 2, seed: 7, day: 3, fights: 2, rank: 2, lives: 3, stage: 1, food: 4, sel: { core: 'bear_body', head: 'tiger_claws', front: 'wolf_head', back: 'lizard_tail' }, base: { core: 'bear_body', head: 'tiger_claws' },
    apex: null, owned: { bear_body: true, tiger_claws: true, wolf_head: true, lizard_tail: true }, spent: {}, growth: {}, genes: [], wounds: [], depth: 0, remains: [], phase: 'draft' };
  const up = G.readSave(JSON.stringify(run2), 'run');
  check('a version 2 run is refitted: parts move to where they grow, the rest go to the reserve', !up.error && up.data.version === G.SAVE_VERSION && up.data.at === 'den' && up.data.sel.head === 'wolf_head' && up.data.sel.front === 'tiger_claws' && !up.data.sel.back
    && JSON.stringify(up.data.refit) === '["lizard_tail"]' && up.data.owned.lizard_tail && JSON.stringify(up.data.base) === JSON.stringify(up.data.sel));
  const prof = G.readSave(JSON.stringify({ version: 1, run: 9, ghosts: [{ rank: 0, sel: { head: 'lizard_tail', core: 'bear_body', front: 'tiger_claws' }, apex: null }, { rank: 9, sel: { core: 'toad_body', tail: 'wolf_head', head: 'eel_tail' }, apex: 'tail' }] }), 'profile');
  check('saved builds are refitted and keep their apex part', !prof.error && JSON.stringify(prof.data.ghosts[0].sel) === JSON.stringify({ core: 'bear_body', front: 'tiger_claws' })
    && prof.data.ghosts[1].sel.head === 'wolf_head' && prof.data.ghosts[1].sel.tail === 'eel_tail' && prof.data.ghosts[1].apex === 'head');
}

// --- the day's map: built from the seed, every place within reach, more places than moves ---
{
  const mapOf = (seed, day, o) => G.habitatMap(G.stream(seed, 'map', day), o);
  const shape = (m) => JSON.stringify([m.den, m.places.map((p) => [p.id, p.kind, p.links, p.x, p.y, p.parts || (p.pack || []).map((c) => [c.sel, c.wild, c.stats.hp])])]);
  const o = { stage: 2, habitat: 'swamp', growth: 2, parts: 5 };
  const before = shape(mapOf(5, 3, o));
  for (let i = 0; i < 40; i++) G.stream(5, 'hunt', 1, i)();
  check('a day\'s map follows from the seed alone', before === shape(mapOf(5, 3, o)) && before !== shape(mapOf(5, 4, o)));
  const bad = [], distinct = new Set(), sizes = new Set();
  let maps = 0;
  for (let seed = 1; seed <= 200; seed++) for (const stage of [0, 1, 2, 3]) {
    const habitat = stage ? G.HABITATS[(seed + stage) % G.HABITATS.length].id : null, open = G.STAGES[stage].sockets;
    const m = mapOf(seed, 1, { stage, habitat, growth: stage, parts: Math.min(6, 2 + stage * 2) }), by = Object.fromEntries(m.places.map((p) => [p.id, p]));
    const fail = (why) => bad.push(`${seed}/${stage}/${habitat}: ${why}`);
    maps++; distinct.add(shape(m)); sizes.add(m.places.length);
    // Steps from the den to each place.
    const dist = Object.fromEntries(m.den.map((id) => [id, 1]));
    for (let q = [...m.den]; q.length;) { const id = q.shift(); for (const l of by[id].links) if (!(l in dist)) { dist[l] = dist[id] + 1; q.push(l); } }
    if (m.places.some((p) => !(dist[p.id] <= G.MOVES))) fail('a place further from the den than a day\'s moves');
    if (m.places.length <= G.MOVES + 2) fail('few enough places to see nearly all of them in one day');
    if (m.places.some((p) => p.links.some((l) => !by[l] || !by[l].links.includes(p.id) || l === p.id))) fail('a path that does not lead both ways');
    if (m.places.some((p) => !(p.x > 0.15 && p.x < 0.95 && p.y > 0.05 && p.y < 0.95))) fail('a place drawn off the map');
    if (!m.places.some((p) => p.kind === 'rival') || !m.places.some((p) => p.kind === 'elder')) fail('no rival or no elder');
    for (const p of m.places) {
      if ((p.kind === 'rest') !== (!p.pack && !p.parts) || (p.kind === 'carcass') !== !!p.parts) fail(`${p.kind} holds the wrong thing`);
      for (const c of p.pack || []) {
        if (!Object.entries(c.sel).every(([socket, id]) => G.fits(G.PART_BY_ID[id], socket) && open.includes(socket))) fail('a creature with a part out of place');
        if (c.wild && !Object.entries(c.sel).every(([socket, id]) => G.PART_BY_ID[id].home === socket)) fail('a wild creature with a part off its own socket');
        if (!c.sel.core || Object.keys(c.sel).length < 2) fail('a creature with no body or nothing to cut');
        if ((p.kind === 'rival') !== !c.wild) fail('wild and rival mixed up');
      }
      if (p.parts && (p.parts.length < 2 || !p.parts.every((id) => open.some((sk) => G.fits(G.PART_BY_ID[id], sk))))) fail('a carcass with a part you could not wear');
    }
    // The lone young next to the den carry two kinds of part between them, so a body can be completed.
    const young = m.den.map((id) => by[id]).filter((p) => p.kind === 'prey').map((p) => Object.keys(p.pack[0].sel).filter((x) => x !== 'core'));
    if (young.length < 2 || new Set(young.flat()).size < 2) fail('the prey by the den all carry the same kind of part');
  }
  check('every map passes: every place within a day\'s moves, paths both ways, creatures whole, more places than a day can cover', bad.length === 0, `${maps} maps, ${distinct.size} distinct, ${[...sizes].sort().join(' or ')} places, ${bad.length} rejected${bad.length ? ': ' + bad.slice(0, 3).join('; ') : ''}`);
  check('nearly every seed gives its own map', distinct.size >= maps * 0.99, `${distinct.size} of ${maps}`);
  // The mix of places changes from day to day; the habitat only leans it.
  const mixes = new Set(), surprised = { wanderer: 0, golden: 0 };
  let carcasses = [0, 0], over = 0, days = 0;
  for (let day = 1; day <= 300; day++) for (const habitat of ['reef', 'tar']) {
    const m = mapOf(77, day, { stage: 2, habitat, growth: 2, parts: 5 });
    days++;
    if (habitat === 'reef') mixes.add(m.places.map((p) => p.kind).sort().join());
    carcasses[habitat === 'tar' ? 1 : 0] += m.places.filter((p) => p.kind === 'carcass').length;
    for (const p of m.places) if (p.surprise) surprised[p.surprise]++;
    const n = (k) => m.places.filter((p) => p.kind === k).length;
    if (n('rest') > 2 || n('rival') > 2 || n('elder') > 3) over++;
    if (m.places.some((p) => p.surprise === 'wanderer' && (p.kind !== 'elder' || p.band > 1))) over++;
  }
  check('the mix of places changes from day to day', mixes.size >= 20, `${mixes.size} different mixes in 300 Storm Reef days`);
  check('the habitat leans the mix', carcasses[1] > carcasses[0] * 1.2, `carcasses: Tar Pits ${carcasses[1]}, Storm Reef ${carcasses[0]}`);
  check('no map has too many shelters, rivals or elders', over === 0);
  const rate = (surprised.wanderer + surprised.golden) / days;
  check('surprises are rare but real', rate > 0.15 && rate < 0.5 && surprised.wanderer && surprised.golden, `${(rate * 100).toFixed(0)} surprises per 100 maps (${surprised.wanderer} wandering elders, ${surprised.golden} golden carcasses)`);
  const packs = (event) => [...Array(200)].reduce((a, _, i) => a + mapOf(5, i + 1, { stage: 2, habitat: 'reef', growth: 2, parts: 5, event }).places.filter((p) => p.kind === 'pack').length, 0);
  check('a migration brings more packs', packs('migration') > packs('calm') * 1.5, `${packs('migration')} packs against ${packs('calm')} on calm days`);
}

// --- the day's event ---
{
  const ev = (seed, day) => G.dayEvent(G.stream(seed, 'event', day));
  const seen = {};
  for (let day = 1; day <= 1100; day++) seen[ev(3, day)] = (seen[ev(3, day)] || 0) + 1;
  check('the day\'s event follows from the seed', ev(9, 4) === ev(9, 4) && G.EVENTS.every((e) => seen[e.id] > 30), JSON.stringify(seen));
  check('a calm day is the most common', G.EVENTS.every((e) => e.id === 'calm' || seen.calm > seen[e.id]));
  const angler = (weather) => G.build({ core: 'bear_body', head: 'angler_head' }, { stage: 0, weather }).at.head.rules[0].make[1];
  const storm = G.build({ core: 'bear_body', head: 'angler_head' }, { stage: 0, weather: 'storm', habitat: 'reef' });
  check('a storm makes Charge makers make 1 more, on top of the habitat', angler(null) === 1 && angler('storm') === 2 && angler('bloodmoon') === 1 && storm.at.head.rules[0].make[1] === 3 && G.rebuild(storm, {}).at.head.rules[0].make[1] === 3);
  const stormMap = G.habitatMap(G.stream(4, 'map', 1), { stage: 1, habitat: null, growth: 1, parts: 4, event: 'storm' });
  check('the weather holds for the wild creatures too', stormMap.places.filter((p) => p.pack).every((p) => p.pack.every((c) => c.opts.weather === 'storm')));
}

// --- hunts: wounds that carry over, packs with no rest ---
{
  // The first pack of n creatures on a migration day's map of this seed.
  const packOf = (seed, n, stage, growth) => {
    for (let day = 1; ; day++) {
      const p = G.habitatMap(G.stream(seed, 'map', day), { stage, habitat: 'hunt', growth, parts: 4, event: 'migration' }).places.find((x) => x.pack && x.pack.length === n);
      if (p) return p.pack;
    }
  };
  const r = G.mulberry32(8), me = G.arrangedBuild(r, 5, 1, 1), three = packOf(9, 3, 1, 1);
  const a = G.hunt(me, three, 77, {}, true), b = G.hunt(me, three, 77, {}, true);
  check('a hunt replays exactly from its seed', JSON.stringify(a) === JSON.stringify(b));
  check('what you cut off comes from the creature you cut it from', a.cut.every((ids, k) => ids.every((id) => Object.values(three[k].sel).includes(id))));
  // No rest in a pack: the second fight starts with the health the first one left.
  let carried = true, packs = 0;
  for (let seed = 1; seed <= 40; seed++) {
    const h = G.hunt(me, packOf(seed, 2, 1, 0), seed, {}, true);
    if (h.fights.length < 2) continue;
    packs++;
    const first = h.fights[1].events[0];
    if (first.hp[0] > Math.max(1, h.fights[0].hp[0]) + 1e-9) carried = false;
    for (const s of h.fights[0].out[0]) if (first.limb[0][s] !== 0) carried = false;
  }
  check('health and cut-off parts carry over inside a pack', carried && packs > 10, `${packs} packs reached their second creature`);
  // A wound: the part starts the fight cut off and does no work. A Cold-blood part grows back.
  const whole = G.build({ core: 'bear_body', head: 'wolf_head', front: 'tiger_claws' }, { stage: 0 });
  const foe = G.build({ core: 'toad_body', head: 'cobra_head' }, { stage: 0 });
  const hurt = G.simulate(whole, foe, 3, true, [{ limb: { head: 0 } }]);
  check('a wounded part starts the fight cut off and stays off', hurt.events[0].limb[0].head === 0 && hurt.out[0].includes('head') && !hurt.events.some((e) => e.type === 'regrow' && e.who === 0));
  const cold = G.build({ core: 'bear_body', head: 'cobra_head', front: 'tiger_claws' }, { stage: 0 });
  const back = G.simulate(cold, G.build({ core: 'bear_body' }, { stage: 0 }), 3, true, [{ limb: { head: 0 } }]);
  const regrew = back.events.find((e) => e.type === 'regrow' && e.who === 0);
  check('a wounded Cold-blood part grows back after 4 seconds', !!regrew && Math.abs(regrew.t - G.REGROW) < 0.06 && !back.out[0].includes('head'), regrew ? regrew.t.toFixed(2) + 's' : 'never');
  const plain = G.simulate(whole, foe, 3, true), same = G.simulate(whole, foe, 3, true, [{}]);
  check('a fight with no wounds is unchanged', plain.winner === same.winner && plain.time === same.time && plain.events.length === same.events.length);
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
