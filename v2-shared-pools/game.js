// Parts, feeding rules and combat simulation. No DOM: runs in the browser and in Node (see balance.js).
//
// The idea under test: every part is alive. Parts make and eat three resources (Blood, Toxin,
// Charge) held in the creature's pools. An eater with nothing to eat does nothing; a resource
// nothing eats fills its pool, spills over and hurts its owner.
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.Game = api;
})(typeof self !== 'undefined' ? self : this, function () {
  const SLOTS = [
    { id: 'head', name: 'Head' },
    { id: 'body', name: 'Body' },
    { id: 'front', name: 'Front limbs' },
    { id: 'hind', name: 'Hind limbs' },
    { id: 'tail', name: 'Tail' },
    { id: 'extra', name: 'Extra' },
  ];

  const RES = { blood: 'Blood', toxin: 'Toxin', charge: 'Charge' };
  const RES_IDS = Object.keys(RES);
  const BASE = { hp: 100, atk: 10, crit: 5, cap: 6 };
  const SPILL_DMG = 3; // damage to the owner per point of resource that does not fit in its pool

  // A rule fires on a trigger: 'sec' (every second), 'attack' (when this creature attacks),
  // 'hit' (when its attack lands) or 'hurt' (when it is attacked). With `eat` it fires only if
  // the pool can pay. Effects: make, inject, drain, dmg, pierce, stun, heal, haste, guard, reflect.
  const make = (res, n, on) => ({ on: on || 'sec', make: [res, n] });
  const eat = (res, n, on, effects) => ({ on, eat: [res, n], ...effects });

  const P = (id, slot, name, kind, stats, ...rules) => ({ id, slot, name, kind, stats, rules });
  const PARTS = [
    P('wolf_head', 'head', 'Wolf Head', 'Beast', { atk: 4, crit: 10 }, eat('blood', 1, 'attack', { dmg: 6 })),
    P('cobra_head', 'head', 'Cobra Head', 'Beast', { atk: 3 }, eat('toxin', 1, 'attack', { inject: ['toxin', 3] })),
    P('angler_head', 'head', 'Anglerfish Head', 'Sea', { hp: 10, atk: 2 }, make('charge', 1)),
    P('lamprey_mouth', 'head', 'Lamprey Mouth', 'Sea', {}, { on: 'hit', make: ['blood', 1], drain: ['blood', 1] }),

    P('bear_body', 'body', 'Bear Body', 'Beast', { hp: 40 }, make('blood', 1)),
    P('toad_body', 'body', 'Toad Body', 'Beast', { hp: 45 }, make('toxin', 1)),
    P('dynamo_core', 'body', 'Dynamo Core', 'Machine', { hp: 50 }, eat('blood', 1, 'sec', { make: ['charge', 3] })),
    P('fungal_trunk', 'body', 'Fungal Trunk', 'Fungus', { hp: 40 }, eat('toxin', 1, 'sec', { heal: 5 })),

    P('tiger_claws', 'front', 'Tiger Claws', 'Beast', { atk: 5, crit: 10 }, make('blood', 1, 'hit')),
    P('shrimp_claw', 'front', 'Pistol Shrimp Claw', 'Sea', { atk: 3 }, eat('charge', 2, 'attack', { pierce: 5, stun: 0.4 })),
    P('mantis_blades', 'front', 'Mantis Blades', 'Insect', { atk: 4, spd: 10 }, eat('blood', 1, 'sec', { haste: 45 })),
    P('gorilla_arms', 'front', 'Gorilla Arms', 'Beast', { atk: 8, spd: -10 }, eat('blood', 2, 'attack', { dmg: 16 })),

    P('frog_legs', 'hind', 'Frog Legs', 'Beast', { dodge: 5 }, eat('blood', 2, 'hurt', { guard: 50 })),
    P('elephant_legs', 'hind', 'Elephant Legs', 'Beast', { hp: 45, armor: 2, spd: -10, cap: 3 }),
    P('spider_legs', 'hind', 'Spider Legs', 'Insect', { spd: 15 }, make('toxin', 1, 'hit')),
    P('piston_legs', 'hind', 'Piston Legs', 'Machine', { spd: 5 }, eat('charge', 1, 'sec', { haste: 45 })),

    P('scorpion_tail', 'tail', 'Scorpion Tail', 'Insect', { atk: 2 }, eat('toxin', 2, 'attack', { pierce: 9 })),
    P('eel_tail', 'tail', 'Eel Tail', 'Sea', { hp: 15 }, make('charge', 2)),
    P('croc_tail', 'tail', 'Crocodile Tail', 'Beast', { hp: 25, armor: 2 }, eat('blood', 1, 'hurt', { reflect: 5 })),
    P('lizard_tail', 'tail', 'Lizard Tail', 'Beast', { hp: 10 }, eat('blood', 1, 'sec', { heal: 9 })),

    P('eagle_wings', 'extra', 'Eagle Wings', 'Beast', { dodge: 15, spd: 10 }),
    P('venom_sacs', 'extra', 'Venom Sacs', 'Beast', { hp: 15 }, make('toxin', 2)),
    P('bloodroot', 'extra', 'Bloodroot Vines', 'Plant', { hp: 10 }, make('blood', 1)),
    P('tesla_spines', 'extra', 'Tesla Spines', 'Machine', {}, eat('charge', 1, 'hurt', { reflect: 7 })),
    P('puffball', 'extra', 'Puffball Spores', 'Fungus', { hp: 15 }, eat('toxin', 1, 'sec', { inject: ['toxin', 3] })),
    P('turtle_shell', 'extra', 'Turtle Shell', 'Beast', { hp: 15, armor: 3, cap: 2 }),
    P('jelly_tendrils', 'extra', 'Jellyfish Tendrils', 'Sea', { atk: 3 }, eat('charge', 1, 'attack', { inject: ['charge', 3] })),
  ];
  const PART_BY_ID = Object.fromEntries(PARTS.map((p) => [p.id, p]));

  const sign = (v) => (v > 0 ? '+' + v : '' + v);
  const STAT_TEXT = {
    hp: (v) => `${sign(v)} health`,
    atk: (v) => `${sign(v)} attack`,
    spd: (v) => `${sign(v)}% attack speed`,
    armor: (v) => `${sign(v)} armor`,
    dodge: (v) => `${sign(v)}% dodge`,
    crit: (v) => `${sign(v)}% crit chance`,
    cap: (v) => `pools hold ${sign(v)}`,
  };
  const describe = (stats) => Object.entries(stats).map(([k, v]) => STAT_TEXT[k](v)).join(', ');

  const WHEN = { sec: 'every second', attack: 'per attack', hit: 'when it hits', hurt: 'when attacked' };
  function ruleText(r) {
    const fx = [];
    if (r.make) fx.push(`makes ${r.make[1]} ${RES[r.make[0]]}`);
    if (r.drain) fx.push(`drains ${r.drain[1]} ${RES[r.drain[0]]} from the enemy`);
    if (r.inject) fx.push(`puts ${r.inject[1]} ${RES[r.inject[0]]} into the enemy`);
    if (r.dmg) fx.push(`+${r.dmg} damage`);
    if (r.pierce) fx.push(`+${r.pierce} damage that ignores armor`);
    if (r.stun) fx.push(`stuns for ${r.stun}s`);
    if (r.heal) fx.push(`heals ${r.heal}`);
    if (r.haste) fx.push(`+${r.haste}% attack speed`);
    if (r.guard) fx.push(`the hit does ${r.guard}% less damage`);
    if (r.reflect) fx.push(`attacker takes ${r.reflect} damage`);
    const text = fx.join(', ');
    if (r.eat) return `Eats ${r.eat[1]} ${RES[r.eat[0]]} ${WHEN[r.on]}: ${text}`;
    return text[0].toUpperCase() + text.slice(1) + ' ' + WHEN[r.on];
  }

  // Build-time estimate of each resource: how much the creature makes and eats per second.
  // status: none | spill (made, never eaten) | starved (eaten, never made) | surplus | short | balanced
  function metabolism(c) {
    const per = { sec: 1, attack: c.stats.spd, hit: c.stats.spd, hurt: 1 };
    const flow = {};
    for (const res of RES_IDS) flow[res] = { makes: 0, eats: 0, makers: [], eaters: [] };
    for (const r of c.rules) {
      if (r.eat) { flow[r.eat[0]].eats += r.eat[1] * per[r.on]; flow[r.eat[0]].eaters.push(r.part.name); }
      if (r.make) { flow[r.make[0]].makes += r.make[1] * per[r.on]; flow[r.make[0]].makers.push(r.part.name); }
    }
    for (const res of RES_IDS) {
      const f = flow[res];
      f.status = !f.makes && !f.eats ? 'none' : !f.eats ? 'spill' : !f.makes ? 'starved'
        : f.makes > f.eats * 1.2 ? 'surplus' : f.makes < f.eats * 0.8 ? 'short' : 'balanced';
    }
    return flow;
  }
  const isChain = (f) => f.status === 'balanced' || f.status === 'short' || f.status === 'surplus';

  // sel: { head: partId, body: partId, ... }. Empty slots are allowed.
  function build(sel) {
    const parts = SLOTS.map((s) => PART_BY_ID[sel[s.id]]).filter(Boolean);
    const s = { hp: BASE.hp, atk: BASE.atk, crit: BASE.crit, cap: BASE.cap, spd: 0, armor: 0, dodge: 0 };
    for (const p of parts) for (const k in p.stats) s[k] += p.stats[k];
    const stats = {
      ...s,
      spd: Math.max(0.4, 1 + s.spd / 100), // attacks per second
      dodge: Math.min(60, s.dodge),
      crit: Math.min(100, s.crit),
    };
    // Rules run in body order (head first), so a part nearer the head eats first.
    const rules = parts.flatMap((p) => p.rules.map((r) => ({ ...r, part: p })));
    const by = { sec: [], attack: [], hit: [], hurt: [] };
    for (const r of rules) by[r.on].push(r);
    const c = { sel: { ...sel }, parts, stats, rules, by };
    c.flow = metabolism(c);
    c.chains = RES_IDS.filter((res) => isChain(c.flow[res])).length;
    return c;
  }

  function mulberry32(a) {
    return function () {
      a = (a + 0x6d2b79f5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }

  const DT = 0.05;
  const FATIGUE_AT = 25; // seconds; after this both fighters take growing damage so fights end
  const MAX_TIME = 60;

  // Returns { winner: 0 | 1 | -1, time, events, fed, spilled }. events and fed are filled only when record is true.
  function simulate(ca, cb, seed, record) {
    const rnd = mulberry32(seed || 1);
    const mk = (c) => ({
      s: c.stats, by: c.by, hp: c.stats.hp, max: c.stats.hp, progress: 0, stun: 0, haste: 0,
      pool: { blood: 0, toxin: 0, charge: 0 },
    });
    const f = [mk(ca), mk(cb)];
    const events = [];
    let t = 0;
    const log = (e) => {
      if (!record) return;
      e.t = t;
      e.hp = [Math.max(0, f[0].hp), Math.max(0, f[1].hp)];
      e.pool = [{ ...f[0].pool }, { ...f[1].pool }];
      events.push(e);
    };

    const hurt = (i, dmg) => { f[i].hp -= dmg; };
    const heal = (i, amount) => { f[i].hp = Math.min(f[i].max, f[i].hp + amount); };
    const addRes = (i, res, n) => {
      const x = f[i];
      x.pool[res] += n;
      const over = x.pool[res] - x.s.cap;
      if (over > 0) {
        x.pool[res] = x.s.cap;
        hurt(i, over * SPILL_DMG);
        spilled[i] += over * SPILL_DMG;
        log({ type: 'spill', who: i, res, dmg: over * SPILL_DMG });
      }
    };
    const fed = [new Map(), new Map()]; // per fighter: eating rule -> [times fed, times it tried]
    const spilled = [0, 0];
    const pay = (i, r) => {
      if (!r.eat) return true;
      const [res, n] = r.eat;
      const ok = f[i].pool[res] >= n;
      if (ok) f[i].pool[res] -= n;
      if (record) {
        const count = fed[i].get(r) || [0, 0];
        count[1]++;
        if (ok) count[0]++;
        fed[i].set(r, count);
      }
      return ok;
    };
    // Effects that work the same on every trigger.
    const apply = (i, r) => {
      if (r.make) addRes(i, r.make[0], r.make[1]);
      if (r.inject) addRes(1 - i, r.inject[0], r.inject[1]);
      if (r.drain) {
        const [res, n] = r.drain;
        const got = Math.min(n, f[1 - i].pool[res]);
        f[1 - i].pool[res] -= got;
        if (got) addRes(i, res, got);
      }
      if (r.heal) heal(i, r.heal);
      if (r.haste) f[i].haste += r.haste;
    };

    const attack = (i) => {
      const a = f[i], d = f[1 - i];
      let bonus = 0, pierce = 0, stun = 0;
      const paid = [];
      for (const r of a.by.attack) {
        if (!pay(i, r)) continue;
        paid.push(r);
        bonus += r.dmg || 0;
        pierce += r.pierce || 0;
        stun = Math.max(stun, r.stun || 0);
      }
      if (rnd() * 100 < d.s.dodge) { log({ type: 'miss', who: i }); return; }

      let dmg = a.s.atk + bonus;
      const crit = rnd() * 100 < a.s.crit;
      if (crit) dmg *= 2;
      // Armor is flat, so it punishes many small hits, but a hit always does a quarter of its damage.
      dmg = Math.round(Math.max(dmg * 0.25, dmg - d.s.armor)) + pierce;
      for (const r of d.by.hurt) if (r.guard && pay(1 - i, r)) dmg = Math.round(dmg * (1 - r.guard / 100));
      hurt(1 - i, dmg);
      if (stun) d.stun = Math.max(d.stun, stun);
      log({ type: 'hit', who: i, dmg, crit, stun: stun > 0, fed: paid.length });
      for (const r of paid) apply(i, r);
      for (const r of a.by.hit) if (pay(i, r)) apply(i, r);
      for (const r of d.by.hurt) {
        if (!r.reflect || !pay(1 - i, r)) continue;
        hurt(i, r.reflect);
        log({ type: 'reflect', who: i, dmg: r.reflect });
      }
    };

    const dead = () => f[0].hp <= 0 || f[1].hp <= 0;
    let nextSecond = 1;
    while (t < MAX_TIME && !dead()) {
      t += DT;
      const ready = [];
      for (let i = 0; i < 2; i++) {
        const a = f[i];
        if (a.stun > 0) { a.stun -= DT; continue; }
        a.progress += DT * a.s.spd * (1 + a.haste / 100);
        if (a.progress >= 1) { a.progress -= 1; ready.push(i); }
      }
      if (ready.length === 2 && rnd() < 0.5) ready.reverse();
      for (const i of ready) if (!dead()) attack(i);

      if (t >= nextSecond - 1e-9 && !dead()) {
        nextSecond++;
        for (let i = 0; i < 2; i++) {
          f[i].haste = 0; // haste lasts until the next second, when it must be fed again
          // Eaters first, then makers: what is made this second is on offer to per-attack
          // eaters until the next second, and per-second eaters take what is left.
          for (const r of f[i].by.sec) if (r.eat && pay(i, r)) apply(i, r);
          for (const r of f[i].by.sec) if (!r.eat) apply(i, r);
          if (t >= FATIGUE_AT) {
            const dmg = Math.round((t - FATIGUE_AT + 1) * 2);
            hurt(i, dmg);
            log({ type: 'fatigue', who: i, dmg });
          }
        }
        log({ type: 'tick' });
      }
    }

    const r0 = f[0].hp / f[0].max, r1 = f[1].hp / f[1].max;
    const winner = r0 === r1 ? -1 : r0 > r1 ? 0 : 1;
    log({ type: 'end', winner });
    const fedList = fed.map((m) => [...m].map(([r, [times, tried]]) => ({ part: r.part.name, times, tried })));
    return { winner, time: t, events, fed: fedList, spilled };
  }

  function shuffle(list, rnd) {
    const a = list.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(rnd() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }

  // Random build. With k, only k random slots are filled (a partial creature).
  function randomSel(rnd, k) {
    let slots = SLOTS.map((s) => s.id);
    if (k && k < slots.length) slots = shuffle(slots, rnd).slice(0, k);
    const sel = {};
    for (const id of slots) {
      const options = PARTS.filter((p) => p.slot === id);
      sel[id] = options[Math.floor(rnd() * options.length)].id;
    }
    return sel;
  }

  // Share of fights won against `n` random builds with k parts each (all slots when k is omitted).
  function winRate(creature, n, seed, k) {
    const rnd = mulberry32(seed || 7);
    let wins = 0;
    for (let i = 0; i < n; i++) {
      const r = simulate(creature, build(randomSel(rnd, k)), 1000 + i, false);
      wins += r.winner === 0 ? 1 : r.winner === -1 ? 0.5 : 0;
    }
    return wins / n;
  }

  // One [part count, strength 0..1] pair per rival, weakest first. Strength is the rival's
  // position among 150 random builds of that size, ranked by win rate.
  const LADDERS = {
    free: [[6, 0.25], [6, 0.4], [6, 0.5], [6, 0.6], [6, 0.7], [6, 0.78], [6, 0.85], [6, 0.91], [6, 0.96], [6, 1]],
    draft: [[2, 0.3], [3, 0.4], [3, 0.7], [4, 0.6], [5, 0.5], [5, 0.8], [6, 0.6], [6, 0.8], [6, 0.9], [6, 0.97]],
  };
  function makeLadder(spec, seed) {
    const rnd = mulberry32(seed);
    const pools = {};
    return spec.map(([k, q]) => {
      if (!pools[k]) {
        pools[k] = Array.from({ length: 150 }, () => build(randomSel(rnd, k)));
        for (const c of pools[k]) c.wr = winRate(c, 40, 99, k);
        pools[k].sort((a, b) => a.wr - b.wr);
      }
      return pools[k][Math.floor(q * (pools[k].length - 1))];
    });
  }

  // Up to n parts the player does not own yet. owned: { partId: true }.
  const draftOffer = (owned, rnd, n) => shuffle(PARTS.filter((p) => !owned[p.id]), rnd).slice(0, n);

  return {
    SLOTS, RES, RES_IDS, PARTS, PART_BY_ID, SPILL_DMG, describe, ruleText, metabolism, build, simulate,
    randomSel, winRate, mulberry32, LADDERS, makeLadder, draftOffer,
  };
});
