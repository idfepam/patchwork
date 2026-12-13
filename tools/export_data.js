// Writes what the Godot game needs from the prototype's rules (game.js):
//   godot/data/rules.json   every table and number (parts, kingdoms, habitats, events, lands...)
//   godot/data/rivals.json  the offline rival library: about 16 saved-style builds per night
//   godot/tests/golden.json reference results the Godot port must reproduce exactly
// Run: node tools/export_data.js
const fs = require('fs');
const path = require('path');
const G = require('../game.js');

const out = (file, data) => {
  const to = path.join(__dirname, '..', 'godot', file);
  fs.writeFileSync(to, JSON.stringify(data));
  console.log(`${file}: ${(fs.statSync(to).size / 1024).toFixed(0)} KB`);
};

// ---------- rules.json ----------
// Constants that game.js keeps private are repeated here; test.js pins the behaviour they give.
const rules = {
  sockets: G.SOCKETS, outer: G.OUTER, limbs: G.LIMBS, stages: G.STAGES, res: G.RES,
  base: { hp: 100, atk: 10, crit: 5, cap: 6 },
  spill_dmg: G.SPILL_DMG, limb_hp: G.LIMB_HP, rend: 0.2, regrow: G.REGROW, bladder: 2, shell: 0.7,
  grow_at: G.GROW_AT, level_at: G.LEVEL_AT, level_mult: [1, 1, 1.5, 2],
  hide: 25, deep: 3, yolk: 2, favour: 3, moves: G.MOVES, surprise: G.SURPRISE,
  dt: 0.05, fatigue_at: 25, max_time: 60, rival_sets: 4,
  layers4: G.LAYERS4, narrow: G.NARROW, shortcut: G.SHORTCUT,
  kingdoms: G.KINGDOMS, quirks: G.QUIRKS, habitats: G.HABITATS, events: G.EVENTS,
  parts: G.PARTS.map(({ id, home, name, kind, stats, rules, pas, arch }) => ({ id, home, name, kind, stats, rules, ...(pas ? { pas } : {}), arch: arch || [] })),
  archetypes: G.ARCHETYPES, strain_at: G.STRAIN_AT, strain_power: G.STRAIN_POWER, bleed_max: G.BLEED_MAX,
  ladder: G.LADDERS.draft,
  wild: { young: { hp: 0.7, aim: 'random', tries: 1 }, grown: { hp: 1, aim: 'auto', tries: 3 }, elder: { hp: 0.85, aim: 'auto', tries: 10 } },
  lands: G.LANDS,
  draw: [
    { prey: 3, pack2: 1.5, carcass: 1.5, rest: 1 },
    { grown: 3, pack2: 2.5, carcass: 1.5, rest: 1.5, rival: 0.5 },
    { pack3: 2.5, carcass: 1.5, elder: 1, rival: 1, grown: 1 },
  ],
  most: { rest: 2, rival: 2, elder: 2 },
};
out('data/rules.json', rules);

// ---------- rivals.json ----------
// Stand-ins for other players' saved creatures. For each night: builds from the same pool the
// prototype's ladder draws from (150 arranged builds, ranked by win rate), the 16 nearest to
// that night's strength. The game picks one per night from the run's seed.
const plain = (c) => ({ sel: c.sel, opts: { stage: c.stage, apex: c.apex, genes: c.opts.genes, levels: c.opts.levels, quirk: c.quirk } });
{
  const rnd = G.mulberry32(G.hashSeed('library', 1)), pools = {}, PER = 16;
  const nights = G.LADDERS.draft.map(([k, q, stage, growth = 0]) => {
    const key = [k, stage, G.levelOf(growth)].join('/');
    if (!pools[key]) {
      pools[key] = Array.from({ length: 150 }, () => G.arrangedBuild(rnd, k, stage, growth));
      for (const c of pools[key]) c.wr = G.winRate(c, 40, 99, k);
      pools[key].sort((a, b) => a.wr - b.wr);
    }
    const pool = pools[key], mid = Math.floor(q * (pool.length - 1));
    const lo = Math.max(0, Math.min(pool.length - PER, mid - PER / 2));
    return pool.slice(lo, lo + PER).map((c) => ({ ...plain(c), wr: c.wr }));
  });
  out('data/rivals.json', { version: 1, nights });
}

// ---------- golden.json ----------
const sig = (events) => G.hashSeed(events.map((e) => [e.type, e.who ?? '', e.dmg ?? '', e.socket ?? e.at ?? '', Math.round(e.t * 100)].join(',')).join(';'));
const flowOf = (c) => Object.fromEntries(G.RES_IDS.map((r) => [r, { status: c.flow[r].status, makes: c.flow[r].makes, eats: c.flow[r].eats, links: c.flow[r].links.length }]));
const shape = (c) => ({ ...plain(c), aim: c.aim, habitat: c.habitat, weather: c.weather, wild: c.wild || null, stats: c.stats, cap: c.cap, limb: c.limb, worth: c.worth, flow: flowOf(c), spill: c.spill, rules: c.rules.length, strain: c.strain, chargeRoom: c.chargeRoom });
const HABS = [null, ...G.HABITATS.map((h) => h.id)], WEATHER = [null, 'storm', 'bloodmoon', 'bloom'];
const golden = { rng: [], hash: [], builds: [], fights: [], wild: [], maps: [], hunts: [], offers: [] };

for (const seed of [1, 2, 77, 123456789, 4294967295]) { const r = G.mulberry32(seed); golden.rng.push({ seed, out: Array.from({ length: 6 }, () => Math.floor(r() * 4294967296)) }); }
for (const keys of [['a', 1], [42, 'fight', 3], [4294967295, 'map', 10], ['daily', '2026-12-12'], [7, 'hunt', 2, 'p21']]) golden.hash.push({ keys, h: G.hashSeed(...keys) });
golden.seedtext = [0, 1, 123456789, 4294967295].map((n) => [n, G.seedText(n)]);

// Arranged builds at every stage, with habitat and weather laid over them.
{
  const rnd = G.mulberry32(501);
  for (let i = 0; i < 80; i++) {
    const stage = i % 4, k = [3, 5, 6, 6][stage] - (i % 3 === 0 ? 1 : 0), growth = [0, 1, 2, 5][stage];
    const seed = 9000 + i;
    let c = G.arrangedBuild(G.mulberry32(seed), k, stage, growth);
    const habitat = HABS[Math.floor(rnd() * HABS.length)], weather = WEATHER[Math.floor(rnd() * WEATHER.length)];
    const aim = ['auto', 'random', 'head', 'front', 'tail'][Math.floor(rnd() * 5)];
    c = G.rebuild(c, { habitat, weather, aim });
    golden.builds.push({ seed, k, stage, growth, over: { habitat, weather, aim }, c: shape(c) });
  }
}
// Fights between those builds, some entered wounded.
{
  const rnd = G.mulberry32(777), n = golden.builds.length;
  const mk = (b) => G.build(b.c.sel, { ...b.c.opts, habitat: b.c.habitat, weather: b.c.weather, aim: b.c.aim });
  for (let i = 0; i < 240; i++) {
    const ia = Math.floor(rnd() * n), stage = golden.builds[ia].stage;
    const same = golden.builds.map((b, j) => j).filter((j) => golden.builds[j].stage === stage || rnd() < 0.1);
    const ib = same[Math.floor(rnd() * same.length)], seed = Math.floor(rnd() * 4294967296);
    const a = mk(golden.builds[ia]), b = G.rebuild(mk(golden.builds[ib]), { habitat: a.habitat, weather: a.weather });
    let start = null;
    if (i % 4 === 0) {
      const limb = {};
      for (const s of G.OUTER) if (a.limb[s] && rnd() < 0.4) limb[s] = rnd() < 0.6 ? 0 : Math.floor(rnd() * a.limb[s]);
      start = [{ hp: i % 8 === 0 ? Math.floor(a.stats.hp * (0.3 + rnd() * 0.7)) : null, limb }];
      if (start[0].hp === null) delete start[0].hp;
    }
    const r = G.simulate(a, b, seed, true, start || undefined);
    golden.fights.push({ a: ia, b: ib, seed, start, winner: r.winner, time: r.time, hp: r.hp, limb: r.limb, severed: r.severed, grew: r.grew, spilled: r.spilled, out: r.out,
      fed: r.fed, n: r.events.length, sig: sig(r.events), head: i < 6 ? r.events.slice(0, 60).map((e) => [e.type, e.who ?? '', e.dmg ?? '', e.socket ?? e.at ?? '', Math.round(e.t * 100)].join(',')) : undefined });
  }
}
// Wild creatures, maps and a hunt on each map.
{
  const rnd = G.mulberry32(31337);
  const kinds = ['young', 'grown', 'elder'];
  for (let i = 0; i < 60; i++) {
    const stage = i % 4, kind = kinds[i % 3], habitat = HABS[Math.floor(rnd() * HABS.length)], weather = WEATHER[Math.floor(rnd() * WEATHER.length)];
    const args = { kind, stage, k: 1 + Math.floor(rnd() * 4), habitat, growth: Math.floor(rnd() * 5), must: rnd() < 0.3 ? G.OUTER[Math.floor(rnd() * 5)] : null, weather };
    const seed = 4000 + i;
    golden.wild.push({ seed, args, c: shape(G.wildBuild(G.mulberry32(seed), args)) });
  }
  const events = [null, ...G.EVENTS.map((e) => e.id)];
  for (let i = 0; i < 48; i++) {
    const stage = i % 4, habitat = stage ? HABS[1 + (i % (HABS.length - 1))] : null, event = events[i % events.length];
    const spec = G.LADDERS.draft[[0, 3, 6, 9][stage]];
    const args = { stage, habitat, growth: spec[3] || 0, parts: spec[0], event };
    const seed = 70000 + i;
    const land = G.habitatMap(G.stream(seed, 'map', 1 + (i % 10)), args);
    const places = land.places.map((p) => ({ id: p.id, kind: p.kind, col: p.col, x: p.x, y: p.y, links: p.links, surprise: p.surprise || null, parts: p.parts || null, pack: p.pack ? p.pack.map(shape) : null }));
    const entry = { seed, day: 1 + (i % 10), args, den: land.den, places };
    // One hunt on this map by an arranged build of the same stage.
    const me = G.rebuild(G.arrangedBuild(G.mulberry32(seed + 5), spec[0], stage, spec[3] || 0), { habitat, weather: (G.EVENT_BY_ID[event] || {}).make ? event : null });
    const place = land.places.filter((p) => p.pack).sort((a, b) => b.pack.length - a.pack.length)[0];
    const from = i % 3 === 0 && Object.keys(me.limb).length ? { [Object.keys(me.limb)[0]]: 0 } : {};
    const h = G.hunt(me, place.pack, G.hashSeed(seed, 'hunt', 1, place.id), from, true);
    entry.hunt = { me: shape(me), place: place.id, from, won: h.won, cut: h.cut, wounded: h.wounded, fights: h.fights.map((r) => ({ winner: r.winner, time: r.time, hp: r.hp, n: r.events.length, sig: sig(r.events) })) };
    golden.maps.push(entry);
  }
}
// Offers and draws.
for (const seed of [5, 99, 2026, 31415926]) {
  golden.offers.push({
    seed,
    eggs: G.eggOffer(G.stream(seed, 'eggs'), 3),
    habitats: G.habitatOffer(G.stream(seed, 'habitat', 1), 2, 'reef'),
    events: Array.from({ length: 10 }, (_, d) => G.dayEvent(G.stream(seed, 'event', d + 1))),
    draft: G.draftOffer({ wolf_head: true, bear_body: true }, G.stream(seed, 'trader', 3), G.PARTS.length, 'swamp').map((p) => p.id),
    shuffle: G.shuffle(G.SOCKET_IDS, G.stream(seed, 'x')),
    winrate: G.winRate(G.arrangedBuild(G.mulberry32(seed), 4, 1, 1), 12, 99, 4),
  });
}
// Hybrids, genes and levels, built directly.
golden.special = [
  [{ head: 'wolf_head', core: 'bear_body', front: 'tiger_claws+mantis_blades', hind: 'frog_legs', tail: 'scorpion_tail', back: 'puffball' }, { stage: 3, apex: 'front', genes: ['bloodroot', 'eel_tail', 'turtle_shell', 'venom_sacs', 'lizard_tail'], levels: { wolf_head: 3, 'tiger_claws+mantis_blades': 2, bloodroot: 2, frog_legs: 2 }, quirk: 'genome', habitat: 'over' }],
  [{ head: 'cobra_head', core: 'toad_body', front: 'morel_club', back: 'venom_sacs+puffball', hind: 'gorilla_arms' }, { stage: 1, genes: ['fungal_trunk', 'elephant_legs'], levels: { morel_club: 2, toad_body: 3 }, quirk: 'deep', habitat: 'tar', weather: 'bloom' }],
  [{ head: 'angler_head', core: 'dynamo_core', front: 'shrimp_claw', hind: 'piston_legs', tail: 'eel_tail', back: 'tesla_spines' }, { stage: 2, genes: ['root_legs', 'jelly_tendrils'], levels: { eel_tail: 3, shrimp_claw: 3 }, quirk: 'yolk', habitat: 'reef', weather: 'storm', aim: 'back' }],
  [{ head: 'lamprey_mouth', core: 'fungal_trunk', front: 'elephant_legs', hind: 'spider_legs', tail: 'croc_tail', back: 'turtle_shell' }, { stage: 3, apex: 'tail', genes: ['eagle_wings', 'flytrap_head'], levels: { croc_tail: 2, elephant_legs: 3, eagle_wings: 3 }, quirk: 'hide', habitat: 'bone' }],
  // One focused creature per archetype, so every keyword, passive and strain bonus is fought.
  [{ head: 'wolf_head', core: 'bear_body', front: 'mantis_blades', back: 'bloodroot', hind: 'tiger_claws', tail: 'eel_tail' }, { stage: 2 }],
  [{ head: 'cobra_head', core: 'fungal_trunk', front: 'morel_club', back: 'venom_sacs', hind: 'spider_legs', tail: 'scorpion_tail' }, { stage: 2 }],
  [{ head: 'angler_head', core: 'dynamo_core', front: 'shrimp_claw', back: 'jelly_tendrils', hind: 'piston_legs', tail: 'eel_tail' }, { stage: 2 }],
  [{ head: 'angler_head', core: 'toad_body', front: 'frog_legs', back: 'turtle_shell', hind: 'elephant_legs', tail: 'croc_tail' }, { stage: 2 }],
  [{ head: 'flytrap_head', core: 'fungal_trunk', front: 'frog_legs', back: 'venom_sacs', hind: 'root_legs', tail: 'lizard_tail' }, { stage: 2 }],
  [{ head: 'lamprey_mouth', core: 'toad_body', front: 'tiger_claws', back: 'eagle_wings', hind: 'mantis_blades', tail: 'eel_tail' }, { stage: 2, genes: ['spider_legs', 'piston_legs'] }],
].map(([sel, opts]) => ({ sel, opts, c: shape(G.build(sel, opts)) }));
golden.special_fights = [];
const NS = golden.special.length;
for (let i = 0; i < NS; i++) for (let j = 0; j < NS; j++) {
  if (i === j) continue;
  const a = G.build(...golden.special.slice(i, i + 1).map((s) => [s.sel, s.opts])[0]), b0 = golden.special[j];
  const b = G.build(b0.sel, { ...b0.opts, habitat: a.habitat, weather: a.weather });
  const seed = 600 + i * 10 + j, r = G.simulate(a, b, seed, true);
  golden.special_fights.push({ a: i, b: j, seed, winner: r.winner, time: r.time, hp: r.hp, limb: r.limb, severed: r.severed, grew: r.grew, spilled: r.spilled, out: r.out, fed: r.fed, n: r.events.length, sig: sig(r.events) });
}
out('tests/golden.json', golden);
