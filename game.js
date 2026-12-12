// Parts, feeding rules and combat simulation. No DOM: runs in the browser and in Node (see balance.js).
//
// The idea under test: every part is alive, and where it sits matters. Parts make and eat three
// resources (Blood, Toxin, Charge). A maker keeps what it makes in its own socket. An eater can
// only take from its own socket and the sockets it touches. An eater with nothing in reach does
// nothing; a maker nobody eats from fills up, spills over and hurts its owner.
// Parts can be cut off in a fight: every hit also wounds one outer part of the enemy, and a part
// with no part health left is severed. It stops working, so whatever it fed starves and whatever
// fed it spills.
// A creature grows through four life stages. Each stage opens more sockets; at the last one,
// one part of the owner's choice becomes the apex part and its ability fires twice.
// A part that is not attached can be absorbed into the genome instead: it is gone as a part, but
// its ability keeps running from the core at half pace, where nothing can cut it off.
// Every part belongs to a kingdom, and each kingdom's tissue bends one of the rules above (see KINGDOMS).
// There is no shop and no currency. Parts are upgraded by use: a part that was well fed in a
// fight gains growth, and with enough growth it levels up.
(function (root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.Game = api;
})(typeof self !== 'undefined' ? self : this, function () {
  // The body: a core in the middle and five outer sockets in a ring around it. The core touches
  // every socket; each outer socket also touches its two ring neighbours. Listed in eating order.
  const SOCKETS = [
    { id: 'head', name: 'Head' },
    { id: 'core', name: 'Core' },
    { id: 'front', name: 'Front' },
    { id: 'back', name: 'Back' },
    { id: 'hind', name: 'Hind' },
    { id: 'tail', name: 'Tail' },
  ];
  const SOCKET_IDS = SOCKETS.map((s) => s.id);
  const OUTER = ['head', 'back', 'tail', 'hind', 'front']; // in ring order
  const TOUCH = { core: OUTER };
  OUTER.forEach((id, i) => { TOUCH[id] = ['core', OUTER[(i + 4) % 5], OUTER[(i + 1) % 5]]; });
  // A part grows only where that organ belongs: a body in the core, a head on the head, a tail
  // on the tail, a back part on the back. Limbs fit either pair of legs.
  const LIMBS = ['front', 'hind'];
  const fits = (part, socket) => part.home === socket || (LIMBS.includes(part.home) && LIMBS.includes(socket));

  // Life stages, youngest first. sockets: the ones that are open at that stage.
  const STAGES = [
    // genes: how many genes the genome holds at that stage.
    { id: 'hatchling', name: 'Hatchling', sockets: ['head', 'core', 'front'], genes: 1 },
    { id: 'juvenile', name: 'Juvenile', sockets: ['head', 'core', 'front', 'back', 'hind'], genes: 2 },
    { id: 'adult', name: 'Adult', sockets: SOCKET_IDS, genes: 3 },
    { id: 'apex', name: 'Apex', sockets: SOCKET_IDS, genes: 4, apex: true },
  ];
  const ADULT = 2;

  const RES = { blood: 'Blood', toxin: 'Toxin', charge: 'Charge' };
  const RES_IDS = Object.keys(RES);
  const BASE = { hp: 100, atk: 10, crit: 5, cap: 6 };
  const SPILL_DMG = 3; // damage to the owner per point of resource that does not fit in a socket
  const LIMB_HP = 60; // part health of an outer part, plus the health the part itself gives

  // Kingdoms. Each gives every one of its parts the same trait; there are no bonuses for collecting a set.
  const REND = 0.2; // extra wound to enemy parts per Beast part, as a share of the hit
  const REGROW = 4; // seconds until a severed Cold-blood part is back
  const BLADDER = 2; // a Sea part's socket holds this many times the usual amount
  const SHELL = 0.7; // share of a wound that gets through to a Bug part
  const KINGDOMS = [
    { id: 'Beast', trait: 'Rend', text: `your hits wound enemy parts ${REND * 100}% harder for each Beast part you have` },
    { id: 'Cold-blood', trait: 'Regrowth', text: `grows back ${REGROW} seconds after it is severed` },
    { id: 'Sea', trait: 'Bladder', text: 'its socket holds twice as much' },
    { id: 'Bug', trait: 'Shell', text: `wounds to it are cut to ${SHELL * 100}%` },
    { id: 'Machine', trait: 'Vents', text: 'its socket never spills: overflow is lost harmlessly' },
    { id: 'Fungus', trait: 'Mycelium', text: 'linked to every socket, not only its neighbours' },
    { id: 'Plant', trait: 'Seed', text: 'as a gene it runs at full pace' },
  ];
  // Kingdoms whose trait is switched off, for builds made while they are in here. Only balance.js uses it.
  const TRAITS_OFF = new Set();
  const isKind = (part, kind) => !!part && part.kinds.includes(kind) && !TRAITS_OFF.has(kind);

  // Growth. A part gains 1 growth after a fight in which it was fed (or, for a maker, had its
  // output eaten rather than spilled) at least GROW_AT of the time. A part with no ability
  // grows if it was not severed. LEVEL_AT: growth needed for level 2 and level 3.
  const GROW_AT = 0.6, LEVEL_AT = [2, 5], LEVEL_MULT = [1, 1, 1.5, 2];
  // quick: the Quick Growth quirk, one growth sooner.
  const levelOf = (growth, quick) => 1 + LEVEL_AT.filter((n) => growth >= n - (quick ? 1 : 0)).length;

  // Eggs. A run starts from an egg: a body and one innate quirk that lasts the whole run.
  const QUIRKS = [
    { id: 'hide', name: 'Thick Hide', text: 'its outer parts have 25 more part health' },
    { id: 'deep', name: 'Deep Sockets', text: 'every socket holds 3 more' },
    { id: 'yolk', name: 'Yolk', text: 'starts every fight with 2 Blood, 2 Toxin and 2 Charge in its core' },
    { id: 'genome', name: 'Wide Genome', text: 'its genome holds one more gene' },
    { id: 'supple', name: 'Supple', text: 'two grafts per fight instead of one' },
    { id: 'quick', name: 'Quick Growth', text: 'its parts level up one growth sooner' },
  ];
  const QUIRK_BY_ID = Object.fromEntries(QUIRKS.map((q) => [q.id, q]));
  const HIDE = 25, DEEP = 3, YOLK = 2;
  const geneSlots = (stage, quirk) => STAGES[stage].genes + (quirk === 'genome' ? 1 : 0);
  // n eggs to choose from, with different bodies and different quirks.
  function eggOffer(rnd, n) {
    const bodies = shuffle(PARTS.filter((p) => p.home === 'core'), rnd), quirks = shuffle(QUIRKS, rnd);
    return bodies.slice(0, n).map((body, i) => ({ body: body.id, quirk: quirks[i].id }));
  }

  // Habitats. From the Juvenile stage on a creature lives somewhere, and its fights happen there:
  // the habitat's rule holds for both fighters. Parts of its two kingdoms turn up more often in offers.
  const HABITATS = [
    { id: 'swamp', name: 'Swamp', text: 'whatever makes Toxin makes 1 more', make: 'toxin', kinds: ['Cold-blood', 'Fungus'] },
    { id: 'hunt', name: 'Hunting Grounds', text: 'whatever makes Blood makes 1 more', make: 'blood', kinds: ['Beast', 'Plant'] },
    { id: 'reef', name: 'Storm Reef', text: 'whatever makes Charge makes 1 more', make: 'charge', kinds: ['Sea', 'Machine'] },
    { id: 'tar', name: 'Tar Pits', text: 'spills hurt twice as much', spill: 2, kinds: ['Machine', 'Bug'] },
    { id: 'bone', name: 'Boneyard', text: 'outer parts have 25 less part health', limb: -25, kinds: ['Beast', 'Cold-blood'] },
    { id: 'over', name: 'Overgrowth', text: 'every socket is linked to every other', linked: true, kinds: ['Plant', 'Bug'] },
  ];
  const HABITAT_BY_ID = Object.fromEntries(HABITATS.map((h) => [h.id, h]));
  const FAVOUR = 3; // how much likelier a part of the habitat's kingdoms is to be offered
  // n habitats to choose from, not the current one.
  const habitatOffer = (rnd, n, current) => shuffle(HABITATS.filter((h) => h.id !== current), rnd).slice(0, n).map((h) => h.id);
  // A part whose rules make res makes 1 more of it.
  function boosted(part, res) {
    if (!res || !part.rules.some((r) => r.make && r.make[0] === res)) return part;
    return { ...part, rules: part.rules.map((r) => (r.make && r.make[0] === res ? { ...r, make: [res, r.make[1] + 1] } : r)) };
  }
  // A part as it works in a habitat.
  const settled = (part, habitat) => boosted(part, habitat && HABITAT_BY_ID[habitat] && HABITAT_BY_ID[habitat].make);

  // The day's event: one a day for every player, drawn from the seed. calm is the most common.
  // make: whatever makes that resource makes 1 more today, in every fight (both creatures).
  // packs: packs are that many times as likely on the map. clear: every place's contents can be
  // seen. nurse: nursing costs that much food. trader: a trader at the den sells 1 of 3 parts for
  // that much food. carcass: how many parts a carcass lets you keep.
  const EVENTS = [
    { id: 'calm', name: 'A calm day', text: 'nothing out of the ordinary', weight: 3 },
    { id: 'storm', name: 'Storm', text: 'whatever makes Charge makes 1 more today, in every fight', make: 'charge', weight: 1 },
    { id: 'bloodmoon', name: 'Blood moon', text: 'whatever makes Blood makes 1 more today, in every fight', make: 'blood', weight: 1 },
    { id: 'bloom', name: 'Toxic bloom', text: 'whatever makes Toxin makes 1 more today, in every fight', make: 'toxin', weight: 1 },
    { id: 'migration', name: 'Migration', text: 'packs are on the move: many more of them on the map', packs: 4, weight: 1 },
    { id: 'clear', name: 'Clear skies', text: 'you can see what every place holds', clear: true, weight: 1 },
    { id: 'moult', name: 'Moulting season', text: 'nursing costs 1 food today', nurse: 1, weight: 1 },
    { id: 'trader', name: 'Wandering trader', text: 'a trader at your den sells one of three parts for 2 food', trader: 2, weight: 1 },
    { id: 'plenty', name: 'Plenty', text: 'you keep 2 parts from every carcass today', carcass: 2, weight: 1 },
  ];
  const EVENT_BY_ID = Object.fromEntries(EVENTS.map((e) => [e.id, e]));
  // Weighted pick: table is { key: weight }. Keys in a fixed order, so the same rnd gives the same key.
  function weighted(rnd, table) {
    const keys = Object.keys(table).filter((k) => table[k] > 0), total = keys.reduce((a, k) => a + table[k], 0);
    let roll = rnd() * total;
    for (const k of keys) { roll -= table[k]; if (roll < 0) return k; }
    return keys[keys.length - 1];
  }
  const dayEvent = (rnd) => weighted(rnd, Object.fromEntries(EVENTS.map((e) => [e.id, e.weight])));
  // A part at a level: what it makes, what its ability does and its positive stat bonuses are
  // multiplied (x1.5 at level 2, x2 at level 3). What it eats stays the same.
  function grown(part, level) {
    if (!(level > 1)) return part;
    const m = LEVEL_MULT[Math.min(3, level)], up = (v) => Math.round(v * m);
    return {
      ...part,
      level: Math.min(3, level),
      stats: Object.fromEntries(Object.entries(part.stats).map(([k, v]) => [k, v > 0 ? up(v) : v])),
      rules: part.rules.map((r) => {
        const o = { ...r };
        for (const k of ['make', 'inject', 'drain']) if (r[k]) o[k] = [r[k][0], up(r[k][1])];
        for (const k of ['dmg', 'pierce', 'heal', 'haste', 'reflect']) if (r[k]) o[k] = up(r[k]);
        if (r.guard) o.guard = Math.min(80, up(r.guard));
        if (r.stun) o.stun = Math.round(r.stun * m * 10) / 10;
        return o;
      }),
    };
  }

  // A rule fires on a trigger: 'sec' (every second), 'attack' (when this creature attacks),
  // 'hit' (when its attack lands) or 'hurt' (when it is attacked). With `eat` it fires only if
  // the sockets in reach can pay. Effects: make, inject, drain, dmg, pierce, stun, heal, haste, guard, reflect.
  const make = (res, n, on) => ({ on: on || 'sec', make: [res, n] });
  const eat = (res, n, on, effects) => ({ on, eat: [res, n], ...effects });

  // home: the socket the part naturally belongs to (used for grouping, drawing and default placement).
  const P = (id, home, name, kind, stats, ...rules) => ({ id, home, name, kind, kinds: [kind], stats, rules });
  const PARTS = [
    P('wolf_head', 'head', 'Wolf Head', 'Beast', { atk: 2, crit: 5 }, eat('blood', 1, 'attack', { dmg: 8 })),
    P('cobra_head', 'head', 'Cobra Head', 'Cold-blood', { atk: 3 }, eat('toxin', 1, 'attack', { inject: ['toxin', 3] })),
    P('angler_head', 'head', 'Anglerfish Head', 'Sea', { hp: 25, atk: 2 }, make('charge', 1)),
    P('lamprey_mouth', 'head', 'Lamprey Mouth', 'Sea', {}, { on: 'hit', make: ['blood', 1], drain: ['blood', 1] }),
    P('flytrap_head', 'head', 'Flytrap Head', 'Plant', { hp: 10, atk: 3 }, eat('toxin', 1, 'attack', { heal: 5 })),

    P('bear_body', 'core', 'Bear Body', 'Beast', { hp: 40 }, make('blood', 1)),
    P('toad_body', 'core', 'Toad Body', 'Cold-blood', { hp: 55 }, make('toxin', 1)),
    P('dynamo_core', 'core', 'Dynamo Core', 'Machine', { hp: 50 }, eat('blood', 1, 'sec', { make: ['charge', 3] })),
    P('fungal_trunk', 'core', 'Fungal Trunk', 'Fungus', { hp: 40 }, eat('toxin', 1, 'sec', { heal: 5 })),

    P('tiger_claws', 'front', 'Tiger Claws', 'Beast', { atk: 3, crit: 5 }, make('blood', 1, 'hit')),
    P('shrimp_claw', 'front', 'Pistol Shrimp Claw', 'Sea', { atk: 1 }, eat('charge', 2, 'attack', { pierce: 6, stun: 0.4 })),
    P('mantis_blades', 'front', 'Mantis Blades', 'Bug', { atk: 2, spd: 5 }, eat('blood', 1, 'sec', { haste: 45 })),
    P('gorilla_arms', 'front', 'Gorilla Arms', 'Beast', { atk: 3, spd: -10 }, eat('blood', 2, 'attack', { dmg: 18 })),
    P('morel_club', 'front', 'Morel Club', 'Fungus', { atk: 3 }, eat('toxin', 1, 'attack', { dmg: 7 })),

    P('frog_legs', 'hind', 'Frog Legs', 'Cold-blood', { hp: 15, dodge: 5 }, eat('blood', 1, 'hurt', { guard: 40 })),
    P('elephant_legs', 'hind', 'Elephant Legs', 'Beast', { hp: 45, armor: 2, spd: -10, cap: 3 }),
    P('spider_legs', 'hind', 'Spider Legs', 'Bug', { spd: 15 }, make('toxin', 1, 'hit')),
    P('piston_legs', 'hind', 'Piston Legs', 'Machine', { hp: 15, spd: 5 }, eat('charge', 1, 'sec', { haste: 45 })),
    P('root_legs', 'hind', 'Root Legs', 'Plant', { hp: 30, spd: -5 }, eat('charge', 1, 'sec', { heal: 6 })),

    P('scorpion_tail', 'tail', 'Scorpion Tail', 'Bug', { atk: 2 }, eat('toxin', 2, 'attack', { pierce: 9 })),
    P('eel_tail', 'tail', 'Eel Tail', 'Sea', { hp: 30 }, make('charge', 2)),
    P('croc_tail', 'tail', 'Crocodile Tail', 'Cold-blood', { hp: 25, armor: 2 }, eat('blood', 1, 'hurt', { reflect: 5 })),
    P('lizard_tail', 'tail', 'Lizard Tail', 'Cold-blood', { hp: 20 }, eat('blood', 1, 'sec', { heal: 9 })),

    P('eagle_wings', 'back', 'Eagle Wings', 'Beast', { dodge: 15, spd: 10 }),
    P('venom_sacs', 'back', 'Venom Sacs', 'Cold-blood', { hp: 30 }, make('toxin', 2)),
    P('bloodroot', 'back', 'Bloodroot Vines', 'Plant', { hp: 25 }, make('blood', 1)),
    P('tesla_spines', 'back', 'Tesla Spines', 'Machine', { hp: 15 }, eat('charge', 1, 'hurt', { reflect: 8 })),
    P('puffball', 'back', 'Puffball Spores', 'Fungus', { hp: 15 }, eat('toxin', 1, 'sec', { inject: ['toxin', 3] })),
    P('turtle_shell', 'back', 'Turtle Shell', 'Cold-blood', { hp: 15, armor: 3, cap: 2 }),
    P('jelly_tendrils', 'back', 'Jellyfish Tendrils', 'Sea', { atk: 3 }, eat('charge', 1, 'attack', { inject: ['charge', 3] })),
  ];
  // Splicing: two parts fused into one hybrid. It keeps the first part's body (its stats, where
  // it fits, how it looks) and the second part's ability, and has both kingdoms' traits.
  // A hybrid's id is 'bodyId+abilityId'. Hybrids cannot be spliced again, and the part that
  // gives the ability must have one.
  const canSplice = (a, b) => !!a && !!b && a !== b && !a.hybrid && !b.hybrid && b.rules.length > 0;
  const shortName = (part) => part.name.split(' ').slice(0, -1).join(' ') || part.name;
  const splice = (a, b) => ({
    id: a.id + '+' + b.id, hybrid: [a.id, b.id], look: a.id, home: a.home,
    name: `${shortName(b)}-${a.name}`, kind: a.kind, kinds: [...new Set([a.kind, b.kind])],
    stats: a.stats, rules: b.rules,
  });
  const BASE_BY_ID = Object.fromEntries(PARTS.map((p) => [p.id, p]));
  const hybrids = {};
  // Looks up plain parts and, by their id, hybrids (made on first use).
  const PART_BY_ID = new Proxy(BASE_BY_ID, {
    get(base, id) {
      if (typeof id !== 'string' || !id.includes('+')) return base[id];
      if (!hybrids[id]) {
        const [a, b] = id.split('+').map((x) => base[x]);
        if (canSplice(a, b)) hybrids[id] = splice(a, b);
      }
      return hybrids[id];
    },
  });

  const sign = (v) => (v > 0 ? '+' + v : '' + v);
  const STAT_TEXT = {
    hp: (v) => `${sign(v)} health`,
    atk: (v) => `${sign(v)} attack`,
    spd: (v) => `${sign(v)}% attack speed`,
    armor: (v) => `${sign(v)} armor`,
    dodge: (v) => `${sign(v)}% dodge`,
    crit: (v) => `${sign(v)}% crit chance`,
    cap: (v) => `every socket holds ${sign(v)}`,
  };
  const describe = (stats) => Object.entries(stats).map(([k, v]) => STAT_TEXT[k](v)).join(', ');

  const WHEN = { sec: 'every second', attack: 'per attack', hit: 'when it hits', hurt: 'when attacked' };
  // For gene rules, which fire every second time.
  const WHEN_SLOW = { sec: 'every 2 seconds', attack: 'every 2nd attack', hit: 'every 2nd hit', hurt: 'every 2nd time attacked' };
  function ruleText(r) {
    const fx = [];
    if (r.make) fx.push(`makes ${r.make[1]} ${RES[r.make[0]]}`);
    if (r.drain) fx.push(`drains ${r.drain[1]} ${RES[r.drain[0]]} from the enemy`);
    if (r.inject) fx.push(`puts ${r.inject[1]} ${RES[r.inject[0]]} into the enemy's core`);
    if (r.dmg) fx.push(`+${r.dmg} damage`);
    if (r.pierce) fx.push(`+${r.pierce} damage that ignores armor`);
    if (r.stun) fx.push(`stuns for ${r.stun}s`);
    if (r.heal) fx.push(`heals ${r.heal}`);
    if (r.haste) fx.push(`+${r.haste}% attack speed`);
    if (r.guard) fx.push(`the hit does ${r.guard}% less damage`);
    if (r.reflect) fx.push(`attacker takes ${r.reflect} damage`);
    const text = fx.join(', '), when = (r.every ? WHEN_SLOW : WHEN)[r.on];
    if (r.eat) return `Eats ${r.eat[1]} ${RES[r.eat[0]]} ${when}: ${text}`;
    return text[0].toUpperCase() + text.slice(1) + ' ' + when;
  }

  // Build-time picture of each resource: who makes it, who eats it, and which of them touch.
  // status: none | spill (made, never eaten) | starved (eaten, never made) | apart (made and
  // eaten, but no maker touches an eater) | surplus | short | balanced
  function metabolism(c) {
    const per = { sec: 1, attack: c.stats.spd, hit: c.stats.spd, hurt: 1 };
    const flow = {};
    for (const res of RES_IDS) {
      const makers = c.rules.filter((r) => r.make && r.make[0] === res);
      const eaters = c.rules.filter((r) => r.eat && r.eat[0] === res);
      const links = [];
      for (const m of makers) for (const e of eaters) if (e !== m && e.near.includes(m.at)) links.push({ from: m, to: e });
      const fed = new Set(links.map((l) => l.to)), used = new Set(links.map((l) => l.from));
      const f = {
        makes: makers.reduce((s, r) => s + (r.make[1] * per[r.on]) / (r.every || 1), 0),
        eats: eaters.reduce((s, r) => s + (r.eat[1] * per[r.on]) / (r.every || 1), 0),
        links,
        orphans: makers.filter((m) => !used.has(m)), // makers no eater can reach
        hungry: eaters.filter((e) => !fed.has(e)), // eaters with no maker in reach
      };
      f.status = !makers.length && !eaters.length ? 'none' : !eaters.length ? 'spill' : !makers.length ? 'starved'
        : !links.length ? 'apart'
        : f.makes > f.eats * 1.2 ? 'surplus' : f.makes < f.eats * 0.8 ? 'short' : 'balanced';
      flow[res] = f;
    }
    return flow;
  }

  function statsOf(parts) {
    const s = { hp: BASE.hp, atk: BASE.atk, crit: BASE.crit, cap: BASE.cap, spd: 0, armor: 0, dodge: 0 };
    for (const p of parts) for (const k in p.stats) s[k] += p.stats[k];
    return {
      ...s,
      spd: Math.max(0.4, 1 + s.spd / 100), // attacks per second
      dodge: Math.min(60, s.dodge),
      crit: Math.min(100, s.crit),
    };
  }

  // Of the given outer sockets, the one whose part takes part in the most feeds (first in ring order on a tie).
  const mostLinked = (c, sockets) => (sockets.length ? sockets.reduce((best, s) => (c.worth[s] > c.worth[best] ? s : best)) : null);
  // Where an attacker with no aim of its own strikes this creature first.
  const autoAim = (c) => mostLinked(c, OUTER.filter((s) => c.limb[s] > 0));

  // The apex form of a part: its ability fires twice, so it makes double and tries to eat double.
  // Its stat bonuses stay as they are, so a part with no ability gains nothing.
  const apexForm = (part) => ({ ...part, apex: true, rules: [...part.rules, ...part.rules] });

  // What is left of a part absorbed into the genome: its ability, firing every second time, and
  // none of its stats. A part with no ability passes on half its stat bonuses instead.
  // Plant genes (Seed) keep the full pace.
  const geneForm = (part) => ({
    id: part.id,
    gene: true,
    kind: part.kind,
    kinds: part.kinds,
    name: part.name + ' gene',
    home: 'core',
    stats: part.rules.length ? {} : Object.fromEntries(Object.entries(part.stats).map(([k, v]) => [k, Math.round(v / 2)])),
    rules: part.rules.map((r) => (isKind(part, 'Plant') ? { ...r } : { ...r, every: 2 })),
  });

  // sel: { socketId: partId }. Empty sockets are allowed; parts that do not fit, or that sit in
  // a socket the stage has not opened yet, are ignored. opts:
  //   stage: index into STAGES (default: adult, all sockets and no apex part)
  //   apex:  the socket whose part is the apex part (apex stage only)
  //   genes: ids of absorbed parts, as many as the stage's genome holds. Their rules run from the core.
  //   levels: { partId: level } for parts above level 1 (attached or absorbed)
  //   quirk: the id of its egg's quirk
  //   habitat: the id of the habitat the fight happens in (give both fighters the same one)
  //   aim:   the enemy socket this creature strikes at: an outer socket id, 'auto' (the enemy's
  //          most linked part) or 'random' (a different part every hit)
  function build(sel, opts) {
    const { aim = 'auto', stage = ADULT, apex = null, genes: geneIds = [], levels = {}, quirk = null, habitat = null, weather = null } = opts || {};
    const hab = HABITAT_BY_ID[habitat] || {};
    const form = (part) => boosted(settled(grown(part, levels[part.id]), habitat), (EVENT_BY_ID[weather] || {}).make);
    const at = {};
    for (const id of STAGES[stage].sockets) {
      const part = PART_BY_ID[sel[id]];
      if (part && fits(part, id)) at[id] = form(part);
    }
    const apexAt = STAGES[stage].apex && at[apex] ? apex : null;
    if (apexAt) at[apexAt] = apexForm(at[apexAt]);
    const attached = new Set(Object.values(at).map((p) => p.id));
    const genes = [...new Set(geneIds)].filter((id) => PART_BY_ID[id] && !attached.has(id))
      .slice(0, geneSlots(stage, quirk)).map((id) => geneForm(form(PART_BY_ID[id])));
    const parts = [...SOCKET_IDS.map((id) => at[id]).filter(Boolean), ...genes];
    const stats = statsOf(parts);
    const capBonus = quirk === 'deep' ? DEEP : 0;
    stats.cap += capBonus;
    // The kingdoms whose traits each socket's part has (a hybrid can have two; none if the socket
    // is empty or the trait is switched off).
    const kin = Object.fromEntries(SOCKET_IDS.map((id) => [id, at[id] ? at[id].kinds.filter((k) => !TRAITS_OFF.has(k)) : []]));
    const fungus = (id) => kin[id].includes('Fungus');
    // Which sockets each socket is linked to. Mycelium: a Fungus part is linked to every socket.
    const touch = Object.fromEntries(SOCKET_IDS.map((id) => [id, [...TOUCH[id],
      ...SOCKET_IDS.filter((s) => s !== id && !TOUCH[id].includes(s) && (hab.linked || fungus(id) || fungus(s)))]]));
    // Rules run in socket order (head first), gene rules right after the core's own.
    // near: the sockets a rule can eat from, own socket first.
    const rulesAt = (part, id) => part.rules.map((r) => ({ ...r, part, at: id, near: [id, ...touch[id]] }));
    const rules = SOCKET_IDS.flatMap((id) => [
      ...(at[id] ? rulesAt(at[id], id) : []),
      ...(id === 'core' ? genes.flatMap((g) => rulesAt(g, 'core')) : []),
    ]);
    const by = { sec: [], attack: [], hit: [], hurt: [] };
    for (const r of rules) by[r.on].push(r);
    const cleanSel = Object.fromEntries(SOCKET_IDS.filter((id) => at[id]).map((id) => [id, at[id].id]));
    const c = { sel: cleanSel, at, parts, genes, stats, rules, by, aim, stage, apex: apexAt, kin, touch, quirk, habitat, weather, capBonus };
    // Everything needed to build it again somewhere else (see rebuild).
    c.opts = { aim, stage, apex: apexAt, genes: genes.map((g) => g.id), levels, quirk, habitat, weather };
    c.spill = SPILL_DMG * (hab.spill || 1); // damage per point that does not fit
    // How much each socket holds. Bladder: a Sea part's socket holds more.
    c.cap = Object.fromEntries(SOCKET_IDS.map((id) => [id, stats.cap * (kin[id].includes('Sea') ? BLADDER : 1)]));
    c.flow = metabolism(c);
    c.chains = RES_IDS.filter((res) => c.flow[res].links.length).length;
    // Part health of each attached outer part. The core cannot be severed.
    const limbBonus = (quirk === 'hide' ? HIDE : 0) + (hab.limb || 0);
    c.limb = Object.fromEntries(OUTER.filter((id) => at[id]).map((id) => [id, LIMB_HP + limbBonus + (at[id].stats.hp || 0)]));
    // How many feeds each outer socket takes part in, as maker or eater.
    c.worth = Object.fromEntries(OUTER.map((id) => [id, RES_IDS.reduce((n, res) =>
      n + c.flow[res].links.filter((l) => l.from.at === id || l.to.at === id).length, 0)]));
    return c;
  }
  // The same creature with some options changed, for example in another habitat.
  const rebuild = (c, over) => build(c.sel, { ...c.opts, ...over });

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
  const emptyStore = () => Object.fromEntries(SOCKET_IDS.map((id) => [id, { blood: 0, toxin: 0, charge: 0 }]));

  // Returns { winner: 0 | 1 | -1, time, events, fed, spilled, severed, hp, limb, out }. events and fed are filled only when record is true.
  // start: the state a fighter enters in, per side: { hp, limb: { socket: part health } }. A part
  // at 0 starts cut off (a wound from a hunt). hp, limb: what each side is left with. out: the
  // sockets of each side that are cut off at the end and will not grow back by themselves.
  function simulate(ca, cb, seed, record, start) {
    const rnd = mulberry32(seed || 1);
    const mk = (c) => ({
      c, s: c.stats, by: { sec: c.by.sec, attack: c.by.attack, hit: c.by.hit, hurt: c.by.hurt }, parts: c.parts,
      gone: new Set(), regrow: [], // severed sockets, and Cold-blood parts on their way back
      limb: { ...c.limb }, hp: c.stats.hp, max: c.stats.hp, progress: 0, stun: 0, haste: 0,
      store: { ...emptyStore(), ...(c.quirk === 'yolk' ? { core: { blood: YOLK, toxin: YOLK, charge: YOLK } } : {}) },
    });
    const f = [mk(ca), mk(cb)];
    const events = [];
    let t = 0;
    const snapshot = (x) => Object.fromEntries(SOCKET_IDS.map((id) => [id, { ...x.store[id] }]));
    const log = (e) => {
      if (!record) return;
      e.t = t;
      e.hp = [Math.max(0, f[0].hp), Math.max(0, f[1].hp)];
      e.store = [snapshot(f[0]), snapshot(f[1])];
      e.limb = [{ ...f[0].limb }, { ...f[1].limb }];
      events.push(e);
    };

    const hurt = (i, dmg) => { f[i].hp -= dmg; };
    const heal = (i, amount) => { f[i].hp = Math.min(f[i].max, f[i].hp + amount); };
    const spilled = [0, 0];
    // The kingdom trait of the part in a socket, while it is still attached.
    const NONE = [];
    const kin = (x, socket, kind) => (x.gone.has(socket) ? NONE : x.c.kin[socket]).includes(kind);
    const addRes = (i, socket, res, n) => {
      const x = f[i], st = x.store[socket];
      const cap = x.s.cap * (kin(x, socket, 'Sea') ? BLADDER : 1);
      st[res] += n;
      const over = st[res] - cap;
      if (over <= 0) return 0;
      st[res] = cap;
      if (kin(x, socket, 'Machine')) return over; // Vents: overflow is lost harmlessly
      hurt(i, over * x.c.spill);
      spilled[i] += over * x.c.spill;
      log({ type: 'spill', who: i, socket, res, dmg: over * x.c.spill });
      return over;
    };
    // Per fighter: how much each making rule made, and how much was eaten out of each socket.
    // Together they decide whether a maker grows.
    const output = [new Map(), new Map()];
    const eaten = [emptyStore(), emptyStore()];
    const made = (i, r, n) => { if (record) output[i].set(r, (output[i].get(r) || 0) + n); };
    // Gene rules fire every second time their trigger comes up.
    const turns = [new Map(), new Map()];
    const due = (i, r) => {
      if (!r.every) return true;
      const n = (turns[i].get(r) || 0) + 1;
      turns[i].set(r, n);
      return n % r.every === 0;
    };
    const fed = [new Map(), new Map()]; // per fighter: eating rule -> [times fed, times it tried]
    const pay = (i, r) => {
      if (!r.eat) return true;
      const [res, n] = r.eat, st = f[i].store;
      let have = 0;
      for (const s of r.near) have += st[s][res];
      const ok = have >= n;
      if (ok) {
        let need = n;
        for (const s of r.near) {
          const take = Math.min(need, st[s][res]);
          st[s][res] -= take;
          if (record) eaten[i][s][res] += take;
          need -= take;
          if (!need) break;
        }
      }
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
      if (r.make) { made(i, r, r.make[1]); addRes(i, r.at, r.make[0], r.make[1]); }
      if (r.inject) addRes(1 - i, 'core', r.inject[0], r.inject[1]);
      if (r.drain) {
        const [res, n] = r.drain, theirs = f[1 - i].store;
        const from = SOCKET_IDS.reduce((best, id) => (theirs[id][res] > theirs[best][res] ? id : best), 'core');
        const got = Math.min(n, theirs[from][res]);
        theirs[from][res] -= got;
        if (got) addRes(i, r.at, res, got);
      }
      if (r.heal) heal(i, r.heal);
      if (r.haste) f[i].haste += r.haste;
    };

    // The outer socket a hit from fighter i lands on: its aim while that part is still attached,
    // otherwise the enemy's most linked remaining part. null once nothing is left to cut off.
    const target = (i) => {
      const a = f[i], d = f[1 - i];
      const left = OUTER.filter((s) => d.limb[s] > 0);
      if (a.c.aim === 'random') return left.length ? left[Math.floor(rnd() * left.length)] : null;
      return left.includes(a.c.aim) ? a.c.aim : mostLinked(d.c, left);
    };
    const severed = [[], []];
    // After a part is lost or grows back: what still works, and the stats that go with it (health stays).
    const refresh = (x) => {
      const lost = new Set([...x.gone].map((s) => x.c.at[s]));
      x.parts = x.c.parts.filter((p) => !lost.has(p));
      x.s = { ...statsOf(x.parts), hp: x.max };
      x.s.cap += x.c.capBonus;
      for (const k in x.by) x.by[k] = x.c.by[k].filter((r) => !x.gone.has(r.at));
    };
    const wound = (i, socket, dmg) => {
      const x = f[i];
      if (kin(x, socket, 'Bug')) dmg = Math.ceil(dmg * SHELL); // Shell
      x.limb[socket] -= dmg;
      if (x.limb[socket] > 0) return;
      // Severed: the part stops working, drops what it held and takes its bonuses with it.
      const regrows = kin(x, socket, 'Cold-blood');
      x.limb[socket] = 0;
      x.gone.add(socket);
      refresh(x);
      x.store[socket] = { blood: 0, toxin: 0, charge: 0 };
      severed[i].push(socket);
      if (regrows) x.regrow.push({ socket, at: t + REGROW });
      log({ type: 'sever', who: i, socket, part: x.c.at[socket].name, regrows });
    };
    // Regrowth: a severed Cold-blood part is back, at full part health, once its time is up.
    const regrow = (i) => {
      const x = f[i];
      for (const g of x.regrow.filter((g) => t >= g.at - 1e-9)) {
        x.regrow = x.regrow.filter((o) => o !== g);
        x.gone.delete(g.socket);
        x.limb[g.socket] = x.c.limb[g.socket];
        refresh(x);
        log({ type: 'regrow', who: i, socket: g.socket, part: x.c.at[g.socket].name });
      }
    };

    const attack = (i) => {
      const a = f[i], d = f[1 - i];
      let bonus = 0, pierce = 0, stun = 0;
      const paid = [];
      for (const r of a.by.attack) {
        if (!due(i, r) || !pay(i, r)) continue;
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
      for (const r of d.by.hurt) if (r.guard && due(1 - i, r) && pay(1 - i, r)) dmg = Math.round(dmg * (1 - r.guard / 100));
      hurt(1 - i, dmg);
      if (stun) d.stun = Math.max(d.stun, stun);
      const at = target(i);
      log({ type: 'hit', who: i, dmg, crit, stun: stun > 0, fed: paid.length, at });
      // Rend: every Beast part the attacker still has makes the wound worse.
      if (at) wound(1 - i, at, Math.round(dmg * (1 + REND * SOCKET_IDS.filter((s) => kin(a, s, 'Beast')).length)));
      for (const r of paid) apply(i, r);
      for (const r of a.by.hit) if (due(i, r) && pay(i, r)) apply(i, r);
      for (const r of d.by.hurt) {
        if (!r.reflect || !due(1 - i, r) || !pay(1 - i, r)) continue;
        hurt(i, r.reflect);
        log({ type: 'reflect', who: i, dmg: r.reflect });
      }
    };

    (start || []).forEach((st, i) => {
      if (!st) return;
      const x = f[i];
      if (st.hp != null) x.hp = Math.min(x.max, Math.max(1, st.hp));
      for (const s of OUTER) {
        if (!(x.c.limb[s] > 0) || !st.limb || st.limb[s] == null) continue;
        x.limb[s] = Math.min(x.c.limb[s], Math.max(0, st.limb[s]));
        if (x.limb[s] > 0) continue;
        x.gone.add(s);
        if (x.c.kin[s].includes('Cold-blood')) x.regrow.push({ socket: s, at: REGROW });
      }
      if (x.gone.size) refresh(x);
    });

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
          regrow(i);
          f[i].haste = 0; // haste lasts until the next second, when it must be fed again
          // Eaters first, then makers: what is made this second is on offer to per-attack
          // eaters until the next second, and per-second eaters take what is left.
          for (const r of f[i].by.sec) if (r.eat && due(i, r) && pay(i, r)) apply(i, r);
          for (const r of f[i].by.sec) if (!r.eat && due(i, r)) apply(i, r);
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
    // Per part, not per rule: an apex part has each of its rules twice.
    const fedList = fed.map((m) => {
      const byPart = new Map();
      for (const [r, [times, tried]] of m) {
        const x = byPart.get(r.part) || { part: r.part.name, times: 0, tried: 0 };
        x.times += times;
        x.tried += tried;
        byPart.set(r.part, x);
      }
      return [...byPart.values()];
    });
    // Which attached parts grow from this fight, as sockets (see GROW_AT). Needs record.
    const grew = [0, 1].map((i) => (!record ? [] : SOCKET_IDS.filter((s) => {
      const part = f[i].c.at[s];
      if (!part) return false;
      const rules = f[i].c.rules.filter((r) => r.part === part);
      if (!rules.length) return !severed[i].includes(s);
      const eats = rules.filter((r) => r.eat);
      if (eats.length) {
        const [times, tried] = eats.reduce((a, r) => { const x = fed[i].get(r); return x ? [a[0] + x[0], a[1] + x[1]] : a; }, [0, 0]);
        return tried > 0 && times / tried >= GROW_AT;
      }
      // A maker: what was eaten out of its socket, as a share of what it made there.
      const out = rules.reduce((a, r) => a + (output[i].get(r) || 0), 0);
      const used = [...new Set(rules.map((r) => r.make[0]))].reduce((a, res) => a + eaten[i][s][res], 0);
      return out > 0 && Math.min(out, used) / out >= GROW_AT;
    })));
    const out = f.map((x) => [...x.gone].filter((s) => !x.regrow.some((g) => g.socket === s)));
    return { winner, time: t, events, fed: fedList, spilled, severed, grew, hp: f.map((x) => x.hp), limb: f.map((x) => ({ ...x.limb })), out };
  }

  function shuffle(list, rnd) {
    const a = list.slice();
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(rnd() * (i + 1));
      [a[i], a[j]] = [a[j], a[i]];
    }
    return a;
  }

  // Random build: a random part that fits in each of the given open sockets (default: all).
  // With k, only k of them are filled.
  function randomSel(rnd, k, open) {
    let sockets = open || SOCKET_IDS;
    if (k && k < sockets.length) {
      // Every creature has a body; the other sockets are filled at random.
      const rest = shuffle(sockets.filter((id) => id !== 'core'), rnd);
      sockets = sockets.includes('core') ? ['core', ...rest.slice(0, k - 1)] : rest.slice(0, k);
    }
    const pool = shuffle(PARTS, rnd), sel = {};
    for (const id of sockets) {
      const i = pool.findIndex((p) => fits(p, id));
      if (i >= 0) sel[id] = pool.splice(i, 1)[0].id;
    }
    return sel;
  }
  // The same parts with the limbs the other way round, where both pairs of legs are open.
  const limbSwap = (sel, open) => {
    if (!LIMBS.every((id) => open.includes(id)) || !LIMBS.some((id) => sel[id])) return null;
    const { front, hind, ...rest } = sel;
    return { ...rest, ...(front ? { hind: front } : {}), ...(hind ? { front: hind } : {}) };
  };
  // A layout brought in line with where parts may grow. A part in a socket it does not fit moves
  // to one it does (its own first), if that is open and free; otherwise it comes off.
  // Returns { sel, moved: { from socket: to socket }, dropped: [part ids] }.
  function naturalSel(sel, open) {
    const ok = open || SOCKET_IDS, out = {}, moved = {}, dropped = [];
    const list = Object.entries(sel || {}).filter(([, id]) => PART_BY_ID[id]);
    for (const [socket, id] of list) if (fits(PART_BY_ID[id], socket)) out[socket] = id;
    for (const [socket, id] of list) {
      if (out[socket] === id) continue;
      const p = PART_BY_ID[id];
      const to = [p.home, ...SOCKET_IDS].find((t) => fits(p, t) && ok.includes(t) && !out[t]);
      if (to) { out[to] = id; moved[socket] = to; } else dropped.push(id);
    }
    return { sel: out, moved, dropped };
  }

  // How well a layout feeds itself: eaters with a maker in reach plus makers with an eater in reach.
  const layoutScore = (c) => RES_IDS.reduce((n, res) => {
    const f = c.flow[res];
    return n + new Set(f.links.map((l) => l.to)).size + new Set(f.links.map((l) => l.from)).size;
  }, 0);
  // n random gene ids, from parts the build does not use.
  const randomGenes = (rnd, sel, n) => {
    const used = new Set(Object.values(sel));
    return shuffle(PARTS.filter((p) => !used.has(p.id)), rnd).slice(0, n).map((p) => p.id);
  };
  // Rivals carry one gene fewer than their stage's genome holds.
  const rivalGenes = (stage) => STAGES[stage].genes - 1;

  // A rival's build at a life stage, by someone who understands feeding: a few random sets of
  // parts, each with its limbs either way round, and the best-connected one is kept; then a few
  // sets of genes likewise. An apex rival makes its most linked part the apex part.
  // growth: how much growth its working parts have had (parts that feed or are fed, and parts with no ability).
  const RIVAL_SETS = 4;
  function arrangedBuild(rnd, k, stage = ADULT, growth = 0) {
    const open = STAGES[stage].sockets, ring = OUTER.filter((id) => open.includes(id));
    // Every rival hatched from an egg of its own.
    const quirk = QUIRKS[Math.floor(rnd() * QUIRKS.length)].id, slots = geneSlots(stage, quirk) - 1;
    let best = null;
    for (let i = 0; i < RIVAL_SETS; i++) {
      const sel = randomSel(rnd, k, open);
      for (const way of [sel, limbSwap(sel, open)]) {
        const c = way && build(way, { stage, quirk });
        if (c && (!best || layoutScore(c) > layoutScore(best))) best = c;
      }
    }
    const outer = ring.filter((id) => best.sel[id]);
    const apex = STAGES[stage].apex ? mostLinked(best, outer) || 'core' : null;
    let genes = [];
    for (let i = 0; i < 8 && slots; i++) {
      const c = build(best.sel, { stage, quirk, genes: randomGenes(rnd, best.sel, slots) });
      if (!i || layoutScore(c) > layoutScore(best)) { best = c; genes = c.genes.map((g) => g.id); }
    }
    const c = build(best.sel, { stage, apex, genes, quirk });
    const level = levelOf(growth, quirk === 'quick');
    if (level === 1) return c;
    const linked = new Set(RES_IDS.flatMap((res) => c.flow[res].links.flatMap((l) => [l.from.part.id, l.to.part.id])));
    const levels = {};
    // Not every part grows in every fight, so about two in three of them have kept up.
    for (const p of Object.values(c.at)) if ((!p.rules.length || linked.has(p.id)) && rnd() < 0.67) levels[p.id] = level;
    return build(best.sel, { stage, apex, genes, levels, quirk });
  }

  // Share of fights won against `n` random builds of the creature's own life stage, with k
  // parts each (every open socket when k is omitted). Opponents carry random genes, and at the
  // apex stage a random apex part. The fights happen in the creature's habitat.
  function winRate(creature, n, seed, k) {
    const rnd = mulberry32(seed || 7);
    const stage = creature.stage, open = STAGES[stage].sockets;
    let wins = 0;
    for (let i = 0; i < n; i++) {
      const sel = randomSel(rnd, k, open), used = Object.keys(sel);
      const foe = build(sel, { stage, apex: used[Math.floor(rnd() * used.length)], genes: randomGenes(rnd, sel, rivalGenes(stage)), habitat: creature.habitat });
      const r = simulate(creature, foe, 1000 + i, false);
      wins += r.winner === 0 ? 1 : r.winner === -1 ? 0.5 : 0;
    }
    return wins / n;
  }

  // One [part count, strength 0..1, life stage, growth] entry per rival, weakest first. Strength is the
  // rival's position among 150 sensibly arranged random builds of that size and stage, ranked by win rate.
  // growth: how much its working parts have grown.
  const LADDERS = {
    free: [0.25, 0.4, 0.5, 0.6, 0.7, 0.78, 0.85, 0.91, 0.96, 1].map((q) => [6, q, 3]),
    draft: [[2, 0.2, 0, 0], [3, 0.45, 0, 0], [3, 0.85, 1, 0], [4, 0.8, 1, 1], [5, 0.75, 1, 1], [5, 0.8, 2, 2], [6, 0.65, 2, 2], [6, 0.8, 2, 3], [6, 0.85, 3, 4], [6, 0.92, 3, 5]],
  };
  function makeLadder(spec, seed) {
    const rnd = mulberry32(seed);
    const pools = {};
    return spec.map(([k, q, stage, growth = 0]) => {
      const key = [k, stage, levelOf(growth)].join('/');
      if (!pools[key]) {
        pools[key] = Array.from({ length: 150 }, () => arrangedBuild(rnd, k, stage, growth));
        for (const c of pools[key]) c.wr = winRate(c, 40, 99, k);
        pools[key].sort((a, b) => a.wr - b.wr);
      }
      return pools[key][Math.floor(q * (pools[key].length - 1))];
    });
  }

  // Up to n parts the player does not own yet. owned: { partId: true }.
  // In a habitat, parts of its two kingdoms are FAVOUR times as likely to turn up.
  function draftOffer(owned, rnd, n, habitat) {
    const kinds = habitat && HABITAT_BY_ID[habitat] ? HABITAT_BY_ID[habitat].kinds : [];
    return PARTS.filter((p) => !owned[p.id])
      .map((p) => [rnd() ** (1 / (kinds.includes(p.kind) ? FAVOUR : 1)), p])
      .sort((a, b) => b[0] - a[0]).slice(0, n).map((x) => x[1]);
  }

  // ---------- the wild ----------
  // Wild creatures are hunted for their parts: you keep what you cut off. They bite wherever they
  // can reach (random aim) and are put together by chance, not by design. An elder is different:
  // full-grown, well arranged, and it goes for your most useful part like a rival does.
  const MOVES = 4; // steps on the day's map, the same for every player on every day
  // The three kinds of wild creature. young: small, weak for its size, bites wherever it can
  // reach. grown: your own size, goes for your most useful part. elder: full-grown and well
  // arranged, with an apex part at the last stage.
  const WILD = {
    young: { hp: 0.7, aim: 'random', tries: 1 },
    grown: { hp: 1, aim: 'auto', tries: 3 },
    elder: { hp: 0.85, aim: 'auto', tries: 10 },
  };
  // Wild creatures are natural: every part sits in its own socket (a head on the head, legs
  // on the legs). Only creatures that were put together by someone carry parts out of place.
  // must: an outer socket it is sure to carry a part in.
  function wildBuild(rnd, { kind, stage, k, habitat = null, growth = 0, must = null, weather = null }) {
    const w = WILD[kind];
    const kinds = habitat && HABITAT_BY_ID[habitat] ? HABITAT_BY_ID[habitat].kinds : [];
    const some = (list) => list.map((p) => [rnd() ** (1 / (kinds.includes(p.kind) ? FAVOUR : 1)), p])
      .sort((a, b) => b[0] - a[0]).map((x) => x[1]);
    const ring = OUTER.filter((id) => STAGES[stage].sockets.includes(id));
    const level = levelOf(growth);
    let best = null;
    for (let i = 0; i < w.tries; i++) {
      const sel = { core: some(PARTS.filter((p) => p.home === 'core'))[0].id };
      if (ring.includes(must)) sel[must] = some(PARTS.filter((p) => p.home === must))[0].id;
      for (const p of some(PARTS.filter((p) => ring.includes(p.home)))) {
        if (Object.keys(sel).length > Math.min(k, ring.length)) break;
        if (!sel[p.home]) sel[p.home] = p.id;
      }
      const levels = level > 1 ? Object.fromEntries(Object.values(sel).map((id) => [id, level])) : {};
      const c = build(sel, { stage, habitat, levels, aim: w.aim, weather });
      if (!best || layoutScore(c) > layoutScore(best)) best = c;
    }
    if (kind === 'elder' && STAGES[stage].apex) best = build(best.sel, { ...best.opts, apex: mostLinked(best, ring.filter((id) => best.sel[id])) || 'core' });
    best.stats = { ...best.stats, hp: Math.round(best.stats.hp * w.hp) };
    return Object.assign(best, { wild: kind });
  }
  // What can be found on a habitat's land. prey: a lone young one. grown: a lone grown one.
  // pack2: two young. pack3: two young and a grown one. elder, carcass (parts with no fight),
  // rest (a shelter: wounds heal), rival (a place another player's creature holds).
  // Every map has two lone young next to the den and an elder and a rival's ground far out; the
  // other places are drawn at random from what can be found at that distance (DRAW), weighted by
  // the habitat (favour). size: places at each distance. links: the chance of a path between two
  // places at the same distance.
  const LANDS = {
    nest:  { text: 'a small, gentle land', links: 0.3, size: [2, 3, 2], favour: { rest: 2, rival: 0 } },
    swamp: { text: 'small prey everywhere', links: 0.3, size: [3, 3, 3], favour: { prey: 4, grown: 2 } },
    hunt:  { text: 'packs, and ground held by rivals', links: 0.3, size: [3, 3, 3], favour: { pack2: 2.5, pack3: 2.5, rival: 3 } },
    reef:  { text: 'carcasses wash up near and far', links: 0.3, size: [3, 3, 3], favour: { carcass: 2.5 } },
    tar:   { text: 'the tar keeps what sinks in it: carcasses everywhere', links: 0.3, size: [3, 3, 3], favour: { carcass: 4 } },
    bone:  { text: 'elders, and carcasses to pick', links: 0.3, size: [3, 3, 3], favour: { elder: 4, carcass: 2 } },
    over:  { text: 'paths everywhere, and shelter to rest in', links: 0.85, size: [3, 3, 3], favour: { rest: 3 } },
  };
  const landOf = (habitat) => LANDS[habitat] || LANDS.nest;
  const DRAW = [
    { prey: 3, pack2: 1.5, carcass: 1.5, rest: 1 },                    // near
    { grown: 3, pack2: 2.5, carcass: 1.5, rest: 1.5, rival: 0.5 },     // further out
    { pack3: 2.5, carcass: 1.5, elder: 1, rival: 1, grown: 1 },        // far
  ];
  const MOST = { rest: 2, rival: 2, elder: 2 }; // at most this many on one map
  // Surprises: a drawn place is one this often. A wandering elder, near or further out (where
  // elders are never found), or a golden carcass: keep 2 parts, both already grown.
  const SURPRISE = 0.06;
  // The day's map: places at three distances from the den, joined by paths. Every step along a
  // path costs one move. Built from the seed, the day, the life stage, the habitat and the day's
  // event, never from what the player owns. growth: how grown the night's rival is. parts: how
  // many parts it has. Returns { den: [ids linked to the den], places: [{ id, kind, col, x, y,
  // links, surprise, pack | parts }] }. A fight place has a pack (one or more creatures, fought
  // in turn); a carcass has part ids.
  function habitatMap(rnd, { stage, habitat = null, growth = 0, parts = 6, event = null }) {
    const land = landOf(habitat), open = STAGES[stage].sockets, below = Math.max(0, stage - 1), ev = EVENT_BY_ID[event] || {};
    const weather = ev.make ? event : null;
    const young = (must) => wildBuild(rnd, { kind: 'young', stage: below, k: stage ? 2 : 1, habitat, growth: Math.max(0, growth - 1), must, weather });
    const grownOne = () => wildBuild(rnd, { kind: 'grown', stage, k: Math.min(open.length - 1, stage < 2 ? 2 : 3), habitat, growth, weather });
    // The lone young near the den carry different kinds of part, so a body can always be completed.
    const kinds = shuffle(OUTER.filter((id) => STAGES[below].sockets.includes(id)), rnd);
    let lone = 0;
    const fill = {
      prey: () => ({ pack: [young(kinds[lone++ % kinds.length])] }),
      grown: () => ({ pack: [grownOne()] }),
      pack2: () => ({ pack: [young(), young()] }),
      pack3: () => ({ pack: [young(), young(), grownOne()] }),
      elder: () => ({ pack: [wildBuild(rnd, { kind: 'elder', stage, k: open.length - 1, habitat, growth, weather })] }),
      // Another player's creature of the same night: a stand-in built the way rivals are.
      rival: () => { const c = arrangedBuild(rnd, parts, stage, growth); return { pack: [habitat || weather ? rebuild(c, { habitat, weather }) : c] }; },
      carcass: () => ({ parts: draftOffer({}, rnd, PARTS.length, habitat).filter((p) => open.some((id) => fits(p, id))).slice(0, 3).map((p) => p.id) }),
      rest: () => ({}),
    };
    // What each place is: the sure ones, then draws, each a surprise now and then.
    const count = {};
    const draw = (col) => {
      const table = {};
      for (const [k, w] of Object.entries(DRAW[col])) {
        const f = k in (land.favour || {}) ? land.favour[k] : 1, more = ev.packs && k.startsWith('pack') ? ev.packs : 1;
        table[k] = (count[k] || 0) >= (MOST[k] || 99) ? 0 : w * f * more;
      }
      const what = weighted(rnd, table);
      if (rnd() >= SURPRISE) return { what };
      return col < 2 && rnd() < 0.5 ? { what: 'elder', surprise: 'wanderer' } : { what: 'carcass', surprise: 'golden' };
    };
    const sure = land.size.map((n, col) => (col === 0 ? ['prey', 'prey'] : col === 2 ? ['elder', 'rival'] : []).map((what) => ({ what })));
    sure.flat().forEach((x) => (count[x.what] = (count[x.what] || 0) + 1)); // counted before anything is drawn
    const plan = land.size.map((n, col) => {
      const list = [...sure[col]];
      while (list.length < n) { const x = draw(col); count[x.what] = (count[x.what] || 0) + 1; list.push(x); }
      return shuffle(list, rnd);
    });
    const KIND = { prey: 'prey', grown: 'prey', pack2: 'pack', pack3: 'pack' };
    const cols = plan.map((list, col) => list.map(({ what, surprise }, row, all) => ({
      id: `p${col}${row}`, kind: KIND[what] || what, col, row,
      x: 0.28 + col * 0.285 + (rnd() - 0.5) * 0.06, y: (row + 1) / (all.length + 1) + (rnd() - 0.5) * 0.08,
      links: [], ...(surprise ? { surprise } : {}), ...fill[what](),
    })));
    const link = (a, b) => { if (!a.links.includes(b.id)) { a.links.push(b.id); b.links.push(a.id); } };
    const near = (row, from, to) => Math.round((to.length - 1) * (from.length > 1 ? row / (from.length - 1) : 0.5));
    for (let c = 0; c + 1 < cols.length; c++) {
      const from = cols[c], to = cols[c + 1];
      // Onward to the nearest place, sometimes to its neighbour too; nothing is left unreachable.
      for (const p of from) {
        const n = near(p.row, from, to);
        link(p, to[n]);
        const side = to[n + (rnd() < 0.5 ? 1 : -1)];
        if (side && rnd() < 0.5) link(p, side);
      }
      for (const q of to) if (!q.links.some((id) => id[1] === String(c))) link(from[near(q.row, to, from)], q);
    }
    for (const col of cols) for (let r = 0; r + 1 < col.length; r++) if (rnd() < land.links) link(col[r], col[r + 1]);
    return { den: cols[0].map((p) => p.id), places: cols.flat().map(({ row, ...p }) => p) };
  }
  // One hunt: your creature against each member of the pack in turn, with no rest between, so
  // health and part health carry over. from: your part health on the way in ({ socket: 0 } for a
  // wounded part). Returns the fights, whether you beat them all, the part ids you cut off in
  // each fight, and your sockets that end up cut off and will not grow back by themselves.
  function hunt(me, pack, seed, from, record) {
    const fights = [];
    let state = { limb: from || {} };
    for (let k = 0; k < pack.length; k++) {
      const res = simulate(me, pack[k], hashSeed(seed, k), record, [state]);
      fights.push(res);
      state = { hp: res.hp[0], limb: res.limb[0] };
      if (res.winner !== 0) break;
    }
    const last = fights[fights.length - 1];
    return {
      fights, won: fights.length === pack.length && last.winner === 0,
      cut: fights.map((r, k) => [...new Set(r.severed[1])].map((s) => pack[k].at[s].id)), wounded: last.out[0],
    };
  }

  // ---------- seeds ----------
  // One seed per run. Every purpose draws from its own stream derived from that seed, so an
  // extra forage on day 1 never changes the rivals, the sites of day 3 or the next fight.
  // The hash and the generator are our own arithmetic: the same seed gives the same run in any browser.
  function hashSeed(...keys) {
    let h = 0x811c9dc5;
    const text = keys.join('|');
    for (let i = 0; i < text.length; i++) { h ^= text.charCodeAt(i); h = Math.imul(h, 0x01000193); }
    h ^= h >>> 16; h = Math.imul(h, 0x85ebca6b); h ^= h >>> 13; h = Math.imul(h, 0xc2b2ae35); h ^= h >>> 16;
    return h >>> 0;
  }
  const stream = (seed, ...purpose) => mulberry32(hashSeed(seed, ...purpose));
  // The daily run: one seed per UTC day, the same for everyone.
  const dailySeed = (date = new Date()) => hashSeed('daily', date.toISOString().slice(0, 10));
  const seedText = (seed) => (seed >>> 0).toString(36).toUpperCase().padStart(7, '0');
  const parseSeed = (text) => { const n = parseInt(String(text).trim(), 36); return /^[0-9a-z]{1,7}$/i.test(String(text).trim()) && n <= 0xffffffff ? n >>> 0 : null; };

  // ---------- saves ----------
  // A save is plain data with an integer version. Loading refuses saves from a newer build,
  // migrates older ones one step at a time and validates before anything is applied.
  const SAVE_VERSION = 4;
  // kind -> version -> function taking that version's data to the next one. Keep every entry for
  // good. A kind with no entry for a version did not change shape in it.
  const MIGRATIONS = {
    run: {
      // 2: hunts replaced forage and the day's sites; wounds and the day's trail are new.
      1: (d) => {
        const { sites, forages, nurseLeft, ...rest } = d;
        const remainsUsed = Array.isArray(sites) && sites.some((x) => x && x.type === 'remains' && x.used);
        return { ...rest, wounds: [], depth: 0, huntOver: false, prey: null, remainsUsed, spoils: '' };
      },
      // 3: a part fits only where it grows. One that sat elsewhere moves there or goes to the reserve.
      2: (d) => {
        const open = (STAGES[d.stage] || STAGES[ADULT]).sockets, fix = naturalSel(d.sel, open);
        if (!Object.keys(fix.moved).length && !fix.dropped.length) return d;
        const apex = d.apex && d.sel && fix.sel[fix.moved[d.apex] || d.apex] === d.sel[d.apex] ? fix.moved[d.apex] || d.apex : null;
        // The new layout counts as grown in, so the change costs no graft.
        return { ...d, sel: fix.sel, apex, base: d.base ? { ...fix.sel } : d.base, refit: fix.dropped };
      },
      // 4: the day is a map travelled in moves, and every night moves the run on. A day that was
      // under way starts again at the den. Nights so far count as won (a run used to stay on a
      // rival until it was beaten).
      3: (d) => {
        const { depth, prey, ...rest } = d;
        return { ...rest, at: 'den', moves: MOVES, visited: [], goal: null, huntOver: false, results: Array.from({ length: d.rank || 0 }, () => true),
          dayMode: d.dayMode === 'hunt' ? 'menu' : d.dayMode, pending: d.pending === 'hunt' ? false : d.pending };
      },
    },
    profile: {
      2: (d) => ({ ...d, ghosts: (Array.isArray(d.ghosts) ? d.ghosts : []).map((g) => {
        if (!isObj(g) || !isObj(g.sel)) return g;
        const spec = LADDERS.draft[g.rank], fix = naturalSel(g.sel, STAGES[spec ? spec[2] : ADULT].sockets);
        const apex = g.apex && fix.sel[fix.moved[g.apex] || g.apex] === g.sel[g.apex] ? fix.moved[g.apex] || g.apex : null;
        return { ...g, sel: fix.sel, apex };
      }) }),
    },
  };
  const isObj = (x) => x && typeof x === 'object' && !Array.isArray(x);
  const knownIds = (ids) => ids.every((id) => typeof id === 'string' && !!PART_BY_ID[id]);
  // What a saved run must contain. Returns a reason when it does not.
  function invalidRun(d) {
    const int = (x, lo, hi) => Number.isInteger(x) && x >= lo && x <= hi;
    if (!isObj(d)) return 'not an object';
    if (!int(d.seed, 0, 0xffffffff)) return 'seed';
    if (!int(d.rank, 0, LADDERS.draft.length - 1)) return 'rank';
    if (!int(d.lives, 0, 9) || !int(d.stage, 0, STAGES.length - 1)) return 'lives or stage';
    if (!int(d.food, 0, 9999) || !int(d.day, 0, 999) || !int(d.fights, 0, 999)) return 'counters';
    for (const k of ['sel', 'owned', 'spent', 'growth']) if (!isObj(d[k])) return k;
    if (!Array.isArray(d.genes) || !Array.isArray(d.wounds) || !Array.isArray(d.remains)) return 'lists';
    if (!knownIds([...Object.values(d.sel), ...Object.keys(d.owned), ...d.genes, ...d.remains, ...d.wounds])) return 'unknown part';
    if (!int(d.moves, 0, MOVES) || typeof d.at !== 'string' || !Array.isArray(d.visited) || !Array.isArray(d.results)) return 'the day\'s map';
    if (Object.keys(d.sel).some((s) => !SOCKET_IDS.includes(s))) return 'unknown socket';
    if (d.quirk && !QUIRK_BY_ID[d.quirk]) return 'quirk';
    if (d.habitat && !HABITAT_BY_ID[d.habitat]) return 'habitat';
    if (typeof d.phase !== 'string') return 'phase';
    return null;
  }
  const CHECKS = { run: invalidRun, profile: (d) => (isObj(d) && Array.isArray(d.ghosts) ? null : 'ghosts') };
  // Text of a save -> { data } or { error }. kind picks the validation: 'run' or 'profile'.
  function readSave(text, kind) {
    let data;
    try { data = JSON.parse(text); } catch (e) { return { error: 'not readable: ' + e.message }; }
    if (!isObj(data)) return { error: 'not a save' };
    let v = Number.isInteger(data.version) ? data.version : 1; // no field: the first shape
    if (v > SAVE_VERSION) return { error: `made by a newer version of the game (save ${v}, this build reads up to ${SAVE_VERSION})`, newer: true };
    while (v < SAVE_VERSION) {
      const step = (MIGRATIONS[kind] || {})[v];
      if (step) { try { data = step(data); } catch (e) { return { error: `a version ${v} save could not be brought up to date` }; } }
      v++;
    }
    data.version = v;
    const bad = CHECKS[kind] ? CHECKS[kind](data) : null;
    return bad ? { error: 'failed validation: ' + bad } : { data };
  }
  // Write so that a failure half-way never loses the last good save: write a temporary copy,
  // check it reads back, keep the previous save as a backup, then put the new one in place.
  // storage: anything with getItem / setItem / removeItem. Returns null, or the reason it failed.
  function saveSlot(storage, key, data) {
    const text = JSON.stringify({ ...data, version: SAVE_VERSION });
    try {
      storage.setItem(key + '.tmp', text);
      if (storage.getItem(key + '.tmp') !== text) return 'the save did not read back';
      const old = storage.getItem(key);
      if (old !== null && old !== undefined) storage.setItem(key + '.bak', old);
      storage.setItem(key, text);
      storage.removeItem(key + '.tmp');
      return null;
    } catch (e) {
      return e.message || 'storage is not available';
    }
  }
  // { data, from: 'main' | 'backup' } for the newest save that loads, else { data: null, error }.
  function loadSlot(storage, key, kind) {
    let error = null;
    for (const [k, from] of [[key, 'main'], [key + '.bak', 'backup']]) {
      let text = null;
      try { text = storage.getItem(k); } catch (e) { return { data: null, error: e.message }; }
      if (text === null || text === undefined) continue;
      const r = readSave(text, kind);
      if (r.data) return { data: r.data, from, error };
      error = error || r.error;
      if (r.newer) break; // do not fall back to an older backup and overwrite a newer save
    }
    return { data: null, error };
  }
  function clearSlot(storage, key) {
    try { for (const k of [key, key + '.bak', key + '.tmp']) storage.removeItem(k); } catch { /* nothing to clear */ }
  }

  return {
    hashSeed, stream, dailySeed, seedText, parseSeed, SAVE_VERSION, MIGRATIONS, readSave, saveSlot, loadSlot, clearSlot,
    SOCKETS, SOCKET_IDS, OUTER, TOUCH, LIMBS, fits, naturalSel, STAGES, ADULT, KINGDOMS, TRAITS_OFF, RES, RES_IDS, PARTS, PART_BY_ID, SPILL_DMG, LIMB_HP,
    describe, ruleText, metabolism, build, geneForm, grown, levelOf, LEVEL_AT, GROW_AT, simulate, autoAim, shuffle, randomSel, randomGenes, arrangedBuild, winRate,
    mulberry32, LADDERS, makeLadder, draftOffer, MOVES, LANDS, landOf, habitatMap, EVENTS, EVENT_BY_ID, dayEvent, weighted, SURPRISE, boosted, wildBuild, hunt, REGROW,
    splice, canSplice, QUIRKS, QUIRK_BY_ID, geneSlots, eggOffer, HABITATS, HABITAT_BY_ID, habitatOffer, settled, rebuild,
  };
});
