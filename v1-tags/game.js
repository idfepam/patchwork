// Parts, synergies and combat simulation. No DOM: runs in the browser and in Node (see balance.js).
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

  const TAGS = {
    predator: 'Predator',
    venom: 'Venom',
    armored: 'Armored',
    heavy: 'Heavy',
    swift: 'Swift',
    aquatic: 'Aquatic',
    spiky: 'Spiky',
    flying: 'Flying',
    electric: 'Electric',
  };

  const BASE = { hp: 100, atk: 10, crit: 5 };

  const P = (id, slot, name, tags, stats) => ({ id, slot, name, tags, stats });
  const PARTS = [
    P('wolf_head', 'head', 'Wolf Head', ['predator'], { atk: 5, crit: 15 }),
    P('cobra_head', 'head', 'Cobra Head', ['venom'], { atk: 2, poison: 2 }),
    P('rhino_head', 'head', 'Rhino Head', ['heavy', 'armored'], { hp: 25, armor: 2, charge: 25 }),
    P('shark_head', 'head', 'Shark Head', ['aquatic', 'predator'], { atk: 4, frenzy: 40 }),

    P('bear_body', 'body', 'Bear Body', ['heavy'], { hp: 60, regen: 2 }),
    P('turtle_body', 'body', 'Turtle Shell', ['armored', 'aquatic'], { hp: 30, armor: 3 }),
    P('cheetah_body', 'body', 'Cheetah Body', ['swift', 'predator'], { hp: 20, spd: 20 }),
    P('porcupine_body', 'body', 'Porcupine Body', ['spiky'], { hp: 35, thorns: 3 }),

    P('tiger_claws', 'front', 'Tiger Claws', ['predator'], { atk: 6, crit: 10 }),
    P('crab_claws', 'front', 'Crab Claws', ['armored', 'aquatic'], { atk: 3, armor: 2, stunEvery: 4 }),
    P('mantis_blades', 'front', 'Mantis Blades', ['swift'], { atk: 5, spd: 25 }),
    P('gorilla_arms', 'front', 'Gorilla Arms', ['heavy'], { atk: 10, spd: -10 }),

    P('kangaroo_legs', 'hind', 'Kangaroo Legs', ['swift'], { spd: 10, kickEvery: 4 }),
    P('elephant_legs', 'hind', 'Elephant Legs', ['heavy'], { hp: 50, armor: 2, spd: -10 }),
    P('frog_legs', 'hind', 'Frog Legs', ['aquatic', 'swift'], { dodge: 12, spd: 5 }),
    P('spider_legs', 'hind', 'Spider Legs', ['venom'], { spd: 10, poison: 1 }),

    P('scorpion_tail', 'tail', 'Scorpion Tail', ['venom'], { atk: 2, poison: 2 }),
    P('eel_tail', 'tail', 'Eel Tail', ['aquatic', 'electric'], { shock: 3 }),
    P('croc_tail', 'tail', 'Crocodile Tail', ['armored', 'heavy'], { hp: 35, armor: 2 }),
    P('lizard_tail', 'tail', 'Lizard Tail', ['swift'], { regen: 2, secondWind: 25 }),

    P('eagle_wings', 'extra', 'Eagle Wings', ['flying', 'predator'], { dodge: 20, spd: 10 }),
    P('bat_wings', 'extra', 'Bat Wings', ['flying'], { dodge: 10, lifesteal: 30 }),
    P('beetle_shell', 'extra', 'Beetle Shell', ['armored'], { hp: 15, armor: 4 }),
    P('hedgehog_spines', 'extra', 'Hedgehog Spines', ['spiky'], { hp: 15, thorns: 3 }),
    P('electric_organ', 'extra', 'Electric Organ', ['electric'], { shock: 4 }),
    P('toad_skin', 'extra', 'Toad Skin', ['venom', 'aquatic'], { hp: 10, toxicSkin: 1 }),
  ];
  const PART_BY_ID = Object.fromEntries(PARTS.map((p) => [p.id, p]));

  // Bonus for 2 or 3+ parts sharing a tag. The 3-part tier replaces the 2-part one.
  const TAG_SYNERGIES = {
    predator: { 2: ['Pack Hunter', { crit: 15 }], 3: ['Apex Predator', { crit: 20, critMult: 0.5 }] },
    venom: { 2: ['Potent Venom', { poisonMult: 0.3 }], 3: ['Neurotoxin', { poisonMult: 0.4, slow: 15 }] },
    armored: { 2: ['Plated', { armor: 2 }], 3: ['Fortress', { armor: 3, thorns: 2 }] },
    heavy: { 2: ['Bulk', { hp: 40 }], 3: ['Colossus', { hp: 80, stunImmune: 1 }] },
    swift: { 2: ['Quick', { spd: 15 }], 3: ['Blur', { spd: 25, dodge: 10 }] },
    aquatic: { 2: ['Slippery', { regen: 2, dodge: 5 }], 3: ['Deep One', { regen: 4, dodge: 10 }] },
    spiky: { 2: ['Bristling', { thornsMult: 1 }] },
    electric: { 2: ['Overcharge', { shockMult: 0.5 }] },
  };

  // Cross-tag rules. Conflicts are applied inside build().
  const SPECIAL = [
    {
      id: 'conductive', kind: 'bonus', name: 'Conductive',
      when: (c) => c.electric >= 1 && c.aquatic >= 2,
      mod: { shockMult: 1 },
      text: 'Electric with 2 Aquatic: shock damage doubled',
    },
    {
      id: 'grounded', kind: 'conflict', name: 'Grounded',
      when: (c) => c.flying >= 1 && (c.heavy >= 2 || c.armored >= 2),
      text: 'Flying with 2 Heavy or 2 Armored: too heavy to fly, wings give no dodge or speed',
    },
    {
      id: 'lumbering', kind: 'conflict', name: 'Lumbering',
      when: (c) => c.swift >= 1 && c.heavy >= 2,
      text: 'Swift with 2 Heavy: Swift parts give no speed and the Swift bonus is off',
    },
  ];

  const ord = (n) => n + (n === 2 ? 'nd' : n === 3 ? 'rd' : 'th');
  const sign = (v) => (v > 0 ? '+' + v : '' + v);
  const STAT_TEXT = {
    hp: (v) => `${sign(v)} health`,
    atk: (v) => `${sign(v)} attack`,
    spd: (v) => `${sign(v)}% attack speed`,
    armor: (v) => `${sign(v)} armor`,
    dodge: (v) => `${sign(v)}% dodge`,
    crit: (v) => `${sign(v)}% crit chance`,
    critMult: (v) => `crits deal ${2 + v}x damage`,
    poison: (v) => `hits apply ${v} poison`,
    poisonMult: (v) => `poison deals ${sign(v * 100)}% damage`,
    slow: (v) => `poisoned enemies attack ${v}% slower`,
    thorns: (v) => `attackers take ${v} damage`,
    thornsMult: (v) => `thorns damage x${1 + v}`,
    shock: (v) => `hits deal +${v} shock that ignores armor`,
    shockMult: (v) => `shock damage ${sign(v * 100)}%`,
    regen: (v) => `heals ${v} per second`,
    lifesteal: (v) => `heals for ${v}% of damage dealt`,
    charge: (v) => `first hit deals +${v} damage`,
    frenzy: (v) => `+${v}% attack speed while the enemy is below half health`,
    stunEvery: (v) => `every ${ord(v)} hit stuns`,
    kickEvery: (v) => `every ${ord(v)} hit deals double damage`,
    secondWind: (v) => `survives one killing blow with ${v} health`,
    toxicSkin: (v) => `attackers get ${v} poison`,
    stunImmune: () => `cannot be stunned`,
  };
  const describe = (stats) => Object.entries(stats).map(([k, v]) => STAT_TEXT[k](v)).join(', ');

  // sel: { head: partId, body: partId, ... }. Empty slots are allowed.
  function build(sel) {
    const parts = SLOTS.map((s) => PART_BY_ID[sel[s.id]]).filter(Boolean);
    const counts = Object.fromEntries(Object.keys(TAGS).map((t) => [t, 0]));
    for (const p of parts) for (const t of p.tags) counts[t]++;

    const special = SPECIAL.filter((r) => r.when(counts));
    const has = (id) => special.some((r) => r.id === id);
    const grounded = has('grounded');
    const lumbering = has('lumbering');

    const s = {
      hp: BASE.hp, atk: BASE.atk, crit: BASE.crit, spd: 0, armor: 0, dodge: 0, critMult: 0,
      poison: 0, poisonMult: 0, slow: 0, thorns: 0, thornsMult: 0, shock: 0, shockMult: 0,
      regen: 0, lifesteal: 0, charge: 0, frenzy: 0, stunEvery: 0, kickEvery: 0,
      secondWind: 0, toxicSkin: 0, stunImmune: 0,
    };
    const add = (stats) => { for (const k in stats) s[k] += stats[k]; };

    for (const p of parts) {
      const stats = { ...p.stats };
      if (grounded && p.tags.includes('flying')) { delete stats.dodge; delete stats.spd; }
      if (lumbering && p.tags.includes('swift')) delete stats.spd;
      add(stats);
    }

    const synergies = [];
    for (const tag in TAG_SYNERGIES) {
      if (tag === 'swift' && lumbering) continue;
      const tiers = TAG_SYNERGIES[tag];
      const tier = counts[tag] >= 3 && tiers[3] ? 3 : counts[tag] >= 2 ? 2 : 0;
      if (!tier) continue;
      const [name, mod] = tiers[tier];
      add(mod);
      synergies.push({ kind: 'bonus', name, text: `${tier} ${TAGS[tag]}: ${describe(mod)}` });
    }
    for (const r of special) {
      if (r.mod) add(r.mod);
      synergies.push({ kind: r.kind, name: r.name, text: r.text });
    }

    const stats = {
      ...s,
      spd: Math.max(0.4, 1 + s.spd / 100), // attacks per second
      dodge: Math.min(60, s.dodge),
      crit: Math.min(100, s.crit),
      critMult: 2 + s.critMult,
      poisonMult: 1 + s.poisonMult,
      thorns: Math.round(s.thorns * (1 + s.thornsMult)),
      shock: Math.round(s.shock * (1 + s.shockMult)),
    };
    return { sel: { ...sel }, parts, counts, synergies, stats };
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
  const STUN_TIME = 0.6;
  const FATIGUE_AT = 25; // seconds; after this both fighters take growing damage so fights end
  const MAX_TIME = 60;

  // Returns { winner: 0 | 1 | -1, time, events }. events is filled only when record is true.
  function simulate(ca, cb, seed, record) {
    const rnd = mulberry32(seed || 1);
    const mk = (c) => ({
      s: c.stats, hp: c.stats.hp, max: c.stats.hp, progress: 0, stun: 0,
      poison: 0, poisonMult: 1, landed: 0, charged: false, windUsed: false,
    });
    const f = [mk(ca), mk(cb)];
    const events = [];
    let t = 0;
    const log = (e) => {
      if (!record) return;
      e.t = t;
      e.hp = [Math.max(0, f[0].hp), Math.max(0, f[1].hp)];
      e.poison = [f[0].poison, f[1].poison];
      events.push(e);
    };

    const hurt = (i, dmg) => {
      const x = f[i];
      x.hp -= dmg;
      if (x.hp <= 0 && x.s.secondWind && !x.windUsed) {
        x.windUsed = true;
        x.hp = x.s.secondWind;
        log({ type: 'wind', who: i });
      }
    };
    const heal = (i, amount) => { f[i].hp = Math.min(f[i].max, f[i].hp + amount); };

    const attack = (i) => {
      const a = f[i], d = f[1 - i];
      if (rnd() * 100 < d.s.dodge) { log({ type: 'miss', who: i }); return; }
      a.landed++;
      let dmg = a.s.atk;
      if (!a.charged && a.s.charge) { dmg += a.s.charge; a.charged = true; }
      const kick = a.s.kickEvery > 0 && a.landed % a.s.kickEvery === 0;
      if (kick) dmg *= 2;
      const crit = rnd() * 100 < a.s.crit;
      if (crit) dmg *= a.s.critMult;
      // Armor is flat, so it punishes many small hits, but a hit always does a quarter of its damage.
      dmg = Math.round(Math.max(dmg * 0.25, dmg - d.s.armor)) + a.s.shock;
      hurt(1 - i, dmg);
      if (a.s.poison) { d.poison += a.s.poison; d.poisonMult = a.s.poisonMult; }
      if (a.s.lifesteal) heal(i, (dmg * a.s.lifesteal) / 100);
      const stun = a.s.stunEvery > 0 && a.landed % a.s.stunEvery === 0 && !d.s.stunImmune;
      if (stun) d.stun = STUN_TIME;
      log({ type: 'hit', who: i, dmg, crit, kick, stun });
      if (d.s.thorns) { hurt(i, d.s.thorns); log({ type: 'thorns', who: i, dmg: d.s.thorns }); }
      if (d.s.toxicSkin) { a.poison += d.s.toxicSkin; a.poisonMult = d.s.poisonMult; }
    };

    const dead = () => f[0].hp <= 0 || f[1].hp <= 0;
    let nextSecond = 1;
    while (t < MAX_TIME && !dead()) {
      t += DT;
      const ready = [];
      for (let i = 0; i < 2; i++) {
        const a = f[i], d = f[1 - i];
        if (a.stun > 0) { a.stun -= DT; continue; }
        let spd = a.s.spd;
        if (a.s.frenzy && d.hp < d.max / 2) spd *= 1 + a.s.frenzy / 100;
        if (d.s.slow && a.poison > 0) spd *= 1 - d.s.slow / 100;
        a.progress += DT * spd;
        if (a.progress >= 1) { a.progress -= 1; ready.push(i); }
      }
      if (ready.length === 2 && rnd() < 0.5) ready.reverse();
      for (const i of ready) if (!dead()) attack(i);

      if (t >= nextSecond - 1e-9 && !dead()) {
        nextSecond++;
        for (let i = 0; i < 2; i++) {
          const x = f[i];
          if (x.poison > 0) {
            const dmg = Math.round(x.poison * x.poisonMult);
            hurt(i, dmg);
            x.poison--; // poison wears off one stack per second
            log({ type: 'poison', who: i, dmg });
          }
          if (x.hp > 0 && x.s.regen) heal(i, x.s.regen);
          if (t >= FATIGUE_AT) {
            const dmg = Math.round((t - FATIGUE_AT + 1) * 2);
            hurt(i, dmg);
            log({ type: 'fatigue', who: i, dmg });
          }
        }
      }
    }

    const r0 = f[0].hp / f[0].max, r1 = f[1].hp / f[1].max;
    const winner = r0 === r1 ? -1 : r0 > r1 ? 0 : 1;
    log({ type: 'end', winner });
    return { winner, time: t, events };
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

  function shuffle(list, rnd) {
    const a = list.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(rnd() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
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

  return { SLOTS, TAGS, PARTS, PART_BY_ID, SPECIAL, TAG_SYNERGIES, describe, build, simulate, randomSel, winRate, mulberry32, LADDERS, makeLadder, draftOffer };
});
