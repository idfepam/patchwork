// Builds design/GDD.md from design/gdd/template.md. Every number in the tables comes from the
// game's own code (game.js, index.html, feel.js, audio.js) or from the 84-part draft
// (parts84.js), so the document can be rebuilt whenever the code changes:
//   node design/gdd/build.js
const fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..', '..');
const G = require(path.join(ROOT, 'game.js'));
const Feel = require(path.join(ROOT, 'feel.js'));
const P84 = require('./parts84.js');
const src = (f) => fs.readFileSync(path.join(ROOT, f), 'utf8');
const GAME = src('game.js'), PAGE = src('index.html'), AUDIO = src('audio.js');

// The value of `const NAME = value` (or `NAME = value` inside a multi-name const) in a source file.
const constant = (text, name) => {
  const m = new RegExp(`\\b${name}\\s*=\\s*`).exec(text);
  if (!m) throw new Error('constant not found: ' + name);
  let i = m.index + m[0].length;
  if ('{['.includes(text[i])) { // a literal object or array: up to its matching bracket
    let depth = 0, j = i;
    do { if ('{['.includes(text[j])) depth++; else if ('}]'.includes(text[j])) depth--; j++; } while (depth && j < text.length);
    return text.slice(i, j).replace(/\/\/.*$/gm, '').replace(/\s+/g, ' ');
  }
  return text.slice(i).match(/^[^;,\n]+/)[0].trim();
};
const num = (text, name) => Number(constant(text, name));
const table = (head, rows) => `| ${head.join(' | ')} |\n|${head.map(() => '---').join('|')}|\n${rows.map((r) => `| ${r.join(' | ')} |`).join('\n')}`;
const esc = (t) => String(t).replace(/\|/g, '\\|');
const SOCK = { head: 'Head', core: 'Body (core)', front: 'Front legs', hind: 'Hind legs', tail: 'Tail', back: 'Back' };
const sockName = (id) => SOCK[id];
const RES = G.RES;

const T = {};

// ---------- constants ----------
const gameConsts = [
  ['BASE', 'base stats of every creature before parts'], ['SPILL_DMG', 'damage per point that spills'], ['LIMB_HP', 'part health of an outer part, before the part\'s own health'],
  ['REND', 'Beast: extra wound per Beast part'], ['REGROW', 'Cold-blood: seconds until a cut-off part grows back'], ['BLADDER', 'Sea: socket holds this many times as much'],
  ['SHELL', 'Bug: share of a wound that gets through'], ['GROW_AT', 'share of the time a part must be fed to grow'], ['LEVEL_AT', 'growth for level 2 and level 3'],
  ['LEVEL_MULT', 'multiplier at level 0, 1, 2, 3'], ['HIDE', 'Thick Hide: extra part health'], ['DEEP', 'Deep Sockets: extra store per socket'], ['YOLK', 'Yolk: start of fight, each resource in the core'],
  ['FAVOUR', 'how much likelier a favoured kingdom\'s part is'], ['DT', 'fight tick, seconds'], ['FATIGUE_AT', 'seconds before fatigue starts'], ['MAX_TIME', 'longest fight, seconds'],
  ['RIVAL_SETS', 'part sets tried for each arranged rival'], ['MOVES', 'moves a day'], ['SURPRISE', 'chance a drawn map place is a surprise'], ['SAVE_VERSION', 'save format version'],
];
const pageConsts = [
  ['START_LIVES', 'lives at the start of a run'], ['START_FOOD', 'food at the start of a run'], ['DAY_FOOD', 'food every night'], ['FED_CAP', 'most food for parts fed well'],
  ['CUT_CAP', 'most food for enemy parts cut off'], ['COST', 'den prices in food'], ['ELDER_GROWTH', 'growth on a part cut from an elder, won from a rival\'s ground, or from a golden carcass'],
  ['PRIZE_FOOD', 'food for beating a rival\'s ground that holds nothing new'], ['GHOST_CHANCE', 'chance a night\'s rival is one of your own saved builds (random seeds only)'],
  ['GHOSTS_PER_RANK', 'saved builds kept per night'],
];
T.CONSTANTS = table(['Name', 'Value', 'Meaning', 'Where'], [
  ...gameConsts.map(([n, m]) => [`\`${n}\``, `\`${esc(constant(GAME, n))}\``, m, 'game.js']),
  ...pageConsts.map(([n, m]) => [`\`${n}\``, `\`${esc(constant(PAGE, n))}\``, m, 'index.html']),
  ...['DECAY', 'MAX_STOP', 'REST', 'SLOW', 'FLASHES_PER_SECOND'].map((n) => [`\`${n}\``, `\`${JSON.stringify(Feel[n])}\``, { DECAY: 'screen shake: trauma lost per second', MAX_STOP: 'longest hit-freeze, seconds', REST: 'pause between freezes, seconds', SLOW: 'playback speed during a freeze', FLASHES_PER_SECOND: 'most flashes in any second' }[n], 'feel.js']),
]);
const BASE = Function(`return (${constant(GAME, 'BASE')})`)();
const COST = Function(`return (${constant(PAGE, 'COST')})`)();
T.BASE = table(['Stat', 'Every creature starts with'], [['Health', BASE.hp], ['Attack (damage per hit)', BASE.atk], ['Crit chance', BASE.crit + '%'], ['Store per socket', BASE.cap + ' of each resource'], ['Attack speed', '1 attack a second'], ['Armour, dodge', '0']]);

// ---------- body ----------
T.SOCKETS = table(['Socket', 'Opens at', 'Touches (can eat from)', 'Part health'], G.SOCKET_IDS.map((id) => [
  sockName(id), G.STAGES.find((s) => s.sockets.includes(id)).name, G.TOUCH[id].map(sockName).join(', '),
  id === 'core' ? 'cannot be cut off' : `${G.LIMB_HP} + the part's own health`,
]));
T.STAGES = table(['Stage', 'Open sockets', 'Gene slots', 'Apex part', 'Drawn size', 'Nights'], G.STAGES.map((s, i) => [
  s.name, s.sockets.map(sockName).join(', '), s.genes, s.apex ? 'yes: one part fires twice' : '—', ['70%', '85%', '100%', '108%'][i],
  G.LADDERS.draft.map((r, n) => (r[2] === i ? n + 1 : null)).filter(Boolean).join(', '),
]));
T.KINGDOMS = table(['Kingdom', 'Trait', 'What it does', 'Parts built', 'Parts in the 84 draft'], G.KINGDOMS.map((k) => [
  k.id, k.trait, k.text, G.PARTS.filter((p) => p.kind === k.id).length, P84.filter((p) => p.kingdom === k.id).length,
]));
T.LEVELS = table(['Level', 'Growth needed', 'With Quick Growth', 'Multiplier'], [1, 2, 3].map((l) => [l, l === 1 ? 0 : G.LEVEL_AT[l - 2], l === 1 ? 0 : G.LEVEL_AT[l - 2] - 1, '×' + JSON.parse(constant(GAME, 'LEVEL_MULT'))[l]]));

// ---------- eggs, habitats, events ----------
T.QUIRKS = table(['Quirk', 'Effect'], G.QUIRKS.map((q) => [q.name, q.text]));
T.EGG_BODIES = G.PARTS.filter((p) => p.home === 'core').map((p) => p.name).join(', ');
T.HABITATS = table(['Habitat', 'Rule (both creatures, every fight there)', 'Favoured kingdoms (×' + num(GAME, 'FAVOUR') + ')', 'Land'], [
  ['Nest (Hatchling only)', 'none', '—', G.LANDS.nest.text],
  ...G.HABITATS.map((h) => [h.name, h.text, h.kinds.join(', '), G.LANDS[h.id].text]),
]);
const totalW = G.EVENTS.reduce((a, e) => a + e.weight, 0);
T.EVENTS = table(['Event', 'Weight', 'Chance', 'Effect'], G.EVENTS.map((e) => [e.name, e.weight, Math.round((e.weight / totalW) * 100) + '%', e.text]));

// ---------- the map ----------
const KINDNAME = { prey: 'lone young prey', grown: 'lone grown prey', pack2: 'pack of 2 young', pack3: 'pack of 2 young + 1 grown', elder: 'elder', carcass: 'carcass', rest: 'shelter', rival: 'rival\'s ground' };
const DRAW = Function(`return (${GAME.match(/const DRAW = (\[[\s\S]*?\]);/)[1].replace(/\/\/.*$/gm, '')})`)();
const MOST = Function(`return (${constant(GAME, 'MOST')})`)();
T.DRAW = table(['What', 'Near', 'Further out', 'Far'], Object.keys(KINDNAME).map((k) => [KINDNAME[k], ...DRAW.map((col) => col[k] || '—')]));
T.LANDS = table(['Land', 'Places (near / further / far)', 'Path chance in a column', 'Leans towards'], Object.entries(G.LANDS).map(([id, l]) => [
  id === 'nest' ? 'Nest' : G.HABITAT_BY_ID[id].name, l.size.join(' / '), l.links, Object.entries(l.favour || {}).map(([k, v]) => `${KINDNAME[k]} ×${v}`).join(', ') || '—',
]));
T.MOST = Object.entries(MOST).map(([k, v]) => `${KINDNAME[k]}: ${v}`).join(', ');
const WILD = Function(`return (${GAME.match(/const WILD = (\{[\s\S]*?\n  \});/)[1]})`)();
T.WILD = table(['Kind', 'Health', 'Aim', 'Tries at a good layout', 'Stage', 'Parts', 'Growth'], [
  ['Young', '×' + WILD.young.hp, 'random part', WILD.young.tries, 'one stage younger than you', 'body + 1 (Hatchling) or body + 2', 'night\'s growth − 1'],
  ['Grown', '×' + WILD.grown.hp, 'your most linked part', WILD.grown.tries, 'your stage', 'body + 2 (Hatchling, Juvenile) or body + 3', 'night\'s growth'],
  ['Elder', '×' + WILD.elder.hp, 'your most linked part', WILD.elder.tries, 'your stage', 'every open socket; apex part at Apex', 'night\'s growth'],
]);

// ---------- the ten nights ----------
T.LADDER = table(['Night', 'Stage', 'Rival parts', 'Rival strength (0 = weakest of 150, 1 = strongest)', 'Rival growth', 'Rival part level'], G.LADDERS.draft.map(([k, q, st, gr], i) => [
  i + 1, G.STAGES[st].name, k, q, gr, G.levelOf(gr),
]));

// ---------- parts as built ----------
const statText = (s) => G.describe(s) || '—';
const abil = (p) => (p.rules.length ? p.rules.map(G.ruleText).join('; ') : 'no ability');
const built = G.PARTS.slice().sort((a, b) => G.SOCKET_IDS.indexOf(a.home) - G.SOCKET_IDS.indexOf(b.home) || a.kind.localeCompare(b.kind));
T.PARTS_BUILT = table(['Part', 'Kingdom', 'Socket', 'Stats', 'Part health', 'Ability (level 1)'], built.map((p) => [
  `**${p.name}**`, p.kind, sockName(p.home), statText(p.stats), p.home === 'core' ? '—' : G.LIMB_HP + (p.stats.hp || 0), esc(abil(p)),
]));
T.PARTS_LEVELS = table(['Part', 'Level 2', 'Level 3', 'As a gene', 'As the apex part'], built.map((p) => {
  const g = G.geneForm(p);
  return [
    p.name,
    esc([statText(G.grown(p, 2).stats), p.rules.length ? abil(G.grown(p, 2)) : ''].filter((x) => x && x !== '—').join('; ') || '—'),
    esc([statText(G.grown(p, 3).stats), p.rules.length ? abil(G.grown(p, 3)) : ''].filter((x) => x && x !== '—').join('; ') || '—'),
    esc(g.rules.length ? g.rules.map(G.ruleText).join('; ') : statText(g.stats)),
    p.rules.length ? 'ability fires twice' : 'nothing extra',
  ];
}));
const makers = (res) => built.filter((p) => p.rules.some((r) => r.make && r.make[0] === res)).map((p) => p.name);
const eaters = (res) => built.filter((p) => p.rules.some((r) => r.eat && r.eat[0] === res)).map((p) => p.name);
T.FEEDING_BUILT = table(['Resource', 'Made by', 'Eaten by'], G.RES_IDS.map((r) => [RES[r], makers(r).join(', '), eaters(r).join(', ')]));
T.SPLICE_COUNT = (() => { const ps = G.PARTS; let n = 0; for (const a of ps) for (const b of ps) if (G.canSplice(a, b)) n++; return n; })();

// ---------- the 84-part draft ----------
const RARITY = { C: 'Common', U: 'Uncommon', R: 'Rare', M: 'Mythic' };
const ORDER = ['head', 'core', 'front', 'hind', 'tail', 'back'];
T.PARTS_84 = [...new Set(P84.map((p) => p.kingdom))].map((k) => {
  const ps = P84.filter((p) => p.kingdom === k).sort((a, b) => ORDER.indexOf(a.s) - ORDER.indexOf(b.s) || 'CURM'.indexOf(a.r) - 'CURM'.indexOf(b.r));
  return `#### ${k}\n\n` + table(['', 'Part', 'Socket', 'Rarity', 'Stats', 'Job', 'Signature', 'Type'], ps.map((p) => [
    p.old ? '●' : '', `**${p.n}**`, sockName(p.s), RARITY[p.r], p.st, p.job === 'none' ? '—' : esc(p.job), esc(p.sig), p.t === 'P' ? 'passive' : 'triggered',
  ]));
}).join('\n\n');
const roles = (r) => P84.filter((p) => p.roles.includes(r)).length;
T.P84_FEEDING = table(['Resource', 'Parts that make it', 'Parts that eat it'], [['Blood', roles('B+'), roles('B-')], ['Toxin', roles('T+'), roles('T-')], ['Charge', roles('C+'), roles('C-')]]);

// ---------- feel and sound ----------
T.FEEL = table(['Tier', 'Used for', 'Shake (trauma 0..1)', 'Freeze (s)', 'Flash', 'Pop'], Object.entries(Feel.TIERS).map(([k, v]) => [
  k, { small: 'a spill, a miss', hit: 'an ordinary hit', medium: 'a crit, a part growing back', large: 'a part cut off, a creature dying' }[k], v.trauma, v.stop, v.flash ? 'yes' : 'no', v.pop,
]));
T.SOUNDS = [...AUDIO.matchAll(/^\s{6}([a-z]+): \[([\d.]+),/gm)].map((m) => `\`${m[1]}\` (${m[2]} s)`).join(', ');
T.AUDIO = `${constant(AUDIO, 'BPM')} BPM, at most ${constant(AUDIO, 'MAX_VOICES')} copies of one sound at once`;
T.DEFAULTS = constant(PAGE, 'DEFAULTS');

// ---------- fill the template ----------
let out = fs.readFileSync(path.join(__dirname, 'template.md'), 'utf8');
out = out.replace(/\{\{([A-Z0-9_]+)\}\}/g, (m, k) => { if (!(k in T)) throw new Error('no table ' + k); return T[k]; });
out = out.replace('{{GENERATED}}', '');
fs.writeFileSync(path.join(ROOT, 'design', 'GDD.md'), out);
console.log('design/GDD.md written:', out.split('\n').length, 'lines,', out.length, 'characters');
