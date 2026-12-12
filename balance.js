// Balance report: node balance.js
// With free placement there are far too many builds to try them all, so this samples random
// builds, fights each against a fixed field, then fights the top builds against each other.
const G = require('./game.js');

const SAMPLE = 6000, FIELD = 150;
const rnd = G.mulberry32(42);
const all = Array.from({ length: SAMPLE }, () => G.build(G.randomSel(rnd)));
const field = Array.from({ length: FIELD }, () => G.build(G.randomSel(rnd)));

const score = (a, b, seed) => {
  const w = G.simulate(a, b, seed, false).winner;
  return w === 0 ? 1 : w === -1 ? 0.5 : 0;
};
const vsField = (c) => field.reduce((s, o, i) => s + score(c, o, i + 1), 0) / field.length;
const names = (c) => G.SOCKET_IDS.map((id) => `${id}:${c.at[id] ? c.at[id].name.split(' ')[0] : '-'}`).join(' ');
const flows = (c) => G.RES_IDS.map((r) => c.flow[r].status).filter((s) => s !== 'none').join(', ');
const pct = (x) => (x * 100).toFixed(0).padStart(3) + '%';
const avg = (list, key = 'wr') => list.reduce((s, c) => s + c[key], 0) / (list.length || 1);

for (const c of all) c.wr = vsField(c);
all.sort((a, b) => b.wr - a.wr);
console.log(`${all.length} random builds`);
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

console.log('\nPart: average win rate | share of meta builds using it (22% would be even; 25% for bodies)');
for (const p of G.PARTS) {
  const using = all.filter((c) => c.parts.includes(p));
  const share = top.filter((c) => c.parts.includes(p)).length / top.length;
  console.log(p.name.padEnd(20), pct(avg(using)), pct(share));
}

// Does feeding matter? A chain is a resource where a maker touches an eater.
console.log('\nWorking chains: average win rate | share of meta builds');
for (let n = 0; n <= 3; n++) {
  const using = all.filter((c) => c.chains === n);
  console.log(`${n} chains`.padEnd(20), pct(avg(using)), pct(top.filter((c) => c.chains === n).length / top.length), `(${using.length} builds)`);
}

// Does position matter? Take the best builds, keep their parts, and shuffle which outer socket
// each part sits in. If win rates drop, where you attach a part is a real decision.
const best = all.slice(0, 200);
const shuffled = best.map((c, i) => {
  const r = G.mulberry32(i + 1);
  const outer = G.shuffle(G.OUTER, r);
  const sel = { core: c.sel.core };
  G.OUTER.forEach((id, k) => { sel[outer[k]] = c.sel[id]; });
  return vsField(G.build(sel));
});
console.log('\nPosition: top 200 builds as placed', pct(avg(best)), '| same parts, outer sockets shuffled', pct(shuffled.reduce((s, x) => s + x, 0) / shuffled.length));
const apart = all.filter((c) => G.RES_IDS.some((r) => c.flow[r].status === 'apart'));
console.log('builds where a maker and its eater do not touch:', pct(avg(apart)), `(${apart.length} builds)`);

// Severing: how many parts come off in a fight, and does choosing where to aim matter?
let fights = 0, cut = 0, anyCut = 0, secs = 0;
for (let i = 0; i < 2000; i++) {
  const r = G.simulate(all[(i * 7) % all.length], field[i % field.length], i + 1, false);
  const n = r.severed[0].length + r.severed[1].length;
  fights++; cut += n; anyCut += n > 0; secs += r.time;
}
console.log(`\nSevering: ${(cut / fights).toFixed(2)} parts cut off per fight (both sides), ${pct(anyCut / fights)} of fights lose at least one, average fight ${(secs / fights).toFixed(1)}s`);
const aimed = (c, aim) => vsField(G.build(c.sel, { aim }));
const sample = all.filter((_, i) => i % 20 === 0);
const mean = (list) => list.reduce((s, x) => s + x, 0) / list.length;
const byAim = { random: [], auto: [], best: [], worst: [] };
for (const c of sample) {
  byAim.random.push(aimed(c, 'random'));
  byAim.auto.push(aimed(c, 'auto'));
  const each = G.OUTER.map((s) => aimed(c, s));
  byAim.best.push(Math.max(...each));
  byAim.worst.push(Math.min(...each));
}
console.log(`Aim (${sample.length} builds vs the field): random ${pct(mean(byAim.random))} | auto, most linked part ${pct(mean(byAim.auto))} | best fixed socket ${pct(mean(byAim.best))} | worst fixed socket ${pct(mean(byAim.worst))}`);

// Life stages. Fights get longer and bloodier as the body grows; at the apex stage, does the
// choice of apex part matter?
for (let stage = 0; stage < G.STAGES.length; stage++) {
  const r2 = G.mulberry32(stage + 9);
  let t = 0, lost = 0, chains = 0;
  const N = 600;
  for (let i = 0; i < N; i++) {
    const a = G.arrangedBuild(r2, 0, stage), b2 = G.arrangedBuild(r2, 0, stage);
    const r = G.simulate(a, b2, i + 1, false);
    t += r.time; lost += r.severed[0].length + r.severed[1].length; chains += a.chains + b2.chains;
  }
  console.log(`${G.STAGES[stage].name.padEnd(10)} ${G.STAGES[stage].sockets.length} sockets | average fight ${(t / N).toFixed(1)}s | parts cut off ${(lost / N).toFixed(1)} | working chains per creature ${(chains / N / 2).toFixed(2)}`);
}
const r3 = G.mulberry32(77);
const apexField = Array.from({ length: 120 }, () => G.arrangedBuild(r3, 0, 3));
const vsApex = (c) => apexField.reduce((s, o, i) => s + score(c, o, i + 1), 0) / apexField.length;
const apexStats = { none: [], linked: [], best: [], worst: [] };
const apexPick = {};
for (let i = 0; i < 200; i++) {
  const c = G.arrangedBuild(r3, 0, 3);
  const each = G.SOCKET_IDS.map((s) => [vsApex(G.build(c.sel, { stage: 3, apex: s, genes: c.genes.map((g) => g.id) })), s]).sort((x, y) => y[0] - x[0]);
  apexStats.none.push(vsApex(G.build(c.sel, { stage: 3, genes: c.genes.map((g) => g.id) })));
  apexStats.linked.push(vsApex(c));
  apexStats.best.push(each[0][0]);
  apexStats.worst.push(each[5][0]);
  const name = c.at[each[0][1]].name;
  apexPick[name] = (apexPick[name] || 0) + 1;
}
console.log(`Apex part (200 builds vs apex rivals): none ${pct(mean(apexStats.none))} | most linked part ${pct(mean(apexStats.linked))} | best choice ${pct(mean(apexStats.best))} | worst choice ${pct(mean(apexStats.worst))}`);
console.log('Most often the best apex part:', Object.entries(apexPick).sort((x, y) => y[1] - x[1]).slice(0, 8).map(([n, k]) => `${n} ${k}`).join(', '));

// Genes: is absorbing a spare part worth it, and does it matter which?
const r4 = G.mulberry32(123);
const geneField = Array.from({ length: 120 }, () => G.arrangedBuild(r4, 0, 2));
const vsGenes = (c) => geneField.reduce((s, o, i) => s + score(c, o, i + 1), 0) / geneField.length;
const geneStats = { none: [], random: [], best: [], worst: [] };
const genePick = {}, geneSeen = {};
for (let i = 0; i < 150; i++) {
  const c = G.arrangedBuild(r4, 0, 2);
  const spare = G.randomGenes(r4, c.sel, 8);
  const each = spare.map((id) => [vsGenes(G.build(c.sel, { stage: 2, genes: [id] })), id]).sort((x, y) => y[0] - x[0]);
  geneStats.none.push(vsGenes(G.build(c.sel, { stage: 2 })));
  geneStats.random.push(mean(each.map((x) => x[0])));
  geneStats.best.push(each[0][0]);
  geneStats.worst.push(each[each.length - 1][0]);
  for (const [, id] of each) geneSeen[id] = (geneSeen[id] || 0) + 1;
  genePick[each[0][1]] = (genePick[each[0][1]] || 0) + 1;
}
console.log(`\nOne gene (150 adult builds, 8 spare parts each, vs rivals with 2 genes): no gene ${pct(mean(geneStats.none))} | a random spare ${pct(mean(geneStats.random))} | best of the 8 ${pct(mean(geneStats.best))} | worst of the 8 ${pct(mean(geneStats.worst))}`);
console.log('Best gene when on offer:', Object.entries(genePick).map(([id, k]) => [k / geneSeen[id], id]).sort((x, y) => y[0] - x[0]).slice(0, 8).map(([share, id]) => `${G.PART_BY_ID[id].name} ${pct(share)}`).join(', '));

// Kingdoms: how do builds do by how many parts of a kingdom they carry, and what is each trait worth?
// Trait value: builds with 2+ parts of the kingdom, with the trait on and with it switched off
// (genes included for Plant), against the same field.
console.log('\nKingdom: parts | average part win rate | builds with 2+ of it: trait on, trait off');
for (const k of G.KINGDOMS) {
  const mine = G.PARTS.filter((p) => p.kind === k.id);
  const partAvg = mean(mine.map((p) => avg(all.filter((c) => c.parts.includes(p)))));
  const heavy = all.filter((c) => c.parts.filter((p) => p.kind === k.id).length >= 2).filter((_, i) => i % 4 === 0).slice(0, 150);
  const spare = (c) => mine.filter((p) => !c.parts.includes(p)).slice(0, 2).map((p) => p.id);
  const on = mean(heavy.map((c) => vsField(G.build(c.sel, { genes: spare(c) }))));
  G.TRAITS_OFF.add(k.id);
  const off = mean(heavy.map((c) => vsField(G.build(c.sel, { genes: spare(c) }))));
  G.TRAITS_OFF.delete(k.id);
  console.log(k.id.padEnd(11), String(mine.length).padStart(2), pct(partAvg), '|', `${heavy.length} builds`.padEnd(10), pct(on), pct(off), `  ${k.trait}: ${k.text}`);
}

// Growth: how much are levels worth, and how often does a part grow?
const lv = (c, level) => G.build(c.sel, { levels: Object.fromEntries(Object.values(c.sel).map((id) => [id, level])) });
const sampleL = all.filter((_, i) => i % 30 === 0);
console.log(`\nLevels (${sampleL.length} builds vs a level 1 field): all parts level 1 ${pct(mean(sampleL.map((c) => vsField(c))))} | level 2 ${pct(mean(sampleL.map((c) => vsField(lv(c, 2)))))} | level 3 ${pct(mean(sampleL.map((c) => vsField(lv(c, 3)))))}`);
let grewN = 0, partsN = 0;
const r5 = G.mulberry32(31);
for (let i = 0; i < 600; i++) {
  const a = G.arrangedBuild(r5, 0, 2), b2 = G.arrangedBuild(r5, 0, 2);
  const r = G.simulate(a, b2, i + 1, true);
  grewN += r.grew[0].length; partsN += Object.keys(a.sel).length;
}
console.log(`Share of a sensibly arranged adult's parts that grow in a fight: ${pct(grewN / partsN)}`);

// Egg quirks that act in a fight: the same builds with and without each one, against the plain field.
const gene1 = (c) => G.randomGenes(G.mulberry32(Object.values(c.sel).join().length), c.sel, 4);
const withQuirk = (c, quirk) => G.build(c.sel, { quirk, genes: gene1(c).slice(0, G.geneSlots(G.ADULT, quirk) - 1) });
console.log(`\nEgg quirks (${sampleL.length} builds, each carrying genes like a rival): none ${pct(mean(sampleL.map((c) => vsField(withQuirk(c, null)))))} | ` +
  ['hide', 'deep', 'yolk', 'genome'].map((q) => `${G.QUIRK_BY_ID[q].name} ${pct(mean(sampleL.map((c) => vsField(withQuirk(c, q)))))}`).join(' | '));

// Habitats: both fighters live there. How much does a habitat reshuffle who wins, and which kingdoms does it suit?
const fieldH = field.filter((_, i) => i % 3 === 0);
const inField = (c, habitat) => fieldH.reduce((s, o, i) => s + score(G.rebuild(c, { habitat }), G.rebuild(o, { habitat }), i + 1), 0) / fieldH.length;
const homeRates = sampleL.map((c) => inField(c, null));
console.log('\nHabitat: average change in a build\'s win rate | builds with 2+ parts of a kingdom that gain most and lose most');
for (const h of G.HABITATS) {
  const change = sampleL.map((c, i) => inField(c, h.id) - homeRates[i]);
  const byKind = G.KINGDOMS.map((k) => {
    const idx = sampleL.map((c, i) => i).filter((i) => Object.values(sampleL[i].at).filter((p) => p.kind === k.id).length >= 2);
    return [k.id, idx.length ? mean(idx.map((i) => change[i])) : 0];
  }).sort((a, b) => b[1] - a[1]);
  const pts = (x) => (x >= 0 ? '+' : '') + (x * 100).toFixed(0);
  console.log(`${h.name.padEnd(16)} ${(mean(change.map(Math.abs)) * 100).toFixed(0).padStart(2)} points | ${byKind[0][0]} ${pts(byKind[0][1])}, ${byKind[1][0]} ${pts(byKind[1][1])} … ${byKind[5][0]} ${pts(byKind[5][1])}, ${byKind[6][0]} ${pts(byKind[6][1])}   (${h.text}; offers favour ${h.kinds.join(', ')})`);
}

// Splicing: a sensibly arranged adult with one spare part. How much is one splice worth?
// Options: the spare gives its ability to an attached body, or an attached part gives its ability to the spare's body.
{
  const r6 = G.mulberry32(77), N = 120;
  let none = 0, rand = 0, bestSum = 0, improved = 0;
  const tally = {};
  for (let n = 0; n < N; n++) {
    const c = G.arrangedBuild(r6, 0, G.ADULT);
    const o = { ...c.opts, quirk: null };
    const spare = G.shuffle(G.PARTS.filter((p) => !Object.values(c.sel).includes(p.id) && !o.genes.includes(p.id) && p.home !== 'core'), r6)[0];
    const options = [];
    for (const s of G.SOCKET_IDS) {
      const id = c.sel[s];
      if (!id) continue;
      for (const hid of [id + '+' + spare.id, spare.id + '+' + id]) {
        const h = G.PART_BY_ID[hid];
        if (h && G.fits(h, s)) options.push(G.build({ ...c.sel, [s]: hid }, o));
      }
    }
    const rate = (x) => G.winRate(x, 60, 5);
    const base0 = rate(G.build(c.sel, o)), rates = options.map(rate), top1 = Math.max(...rates);
    none += base0; rand += mean(rates); bestSum += Math.max(base0, top1);
    if (top1 > base0 + 0.02) improved++;
    const bestC = options[rates.indexOf(top1)];
    for (const p of Object.values(bestC.at)) if (p.hybrid && top1 > base0 + 0.02) tally[G.PART_BY_ID[p.hybrid[1]].name] = (tally[G.PART_BY_ID[p.hybrid[1]].name] || 0) + 1;
  }
  console.log(`\nSplicing (${N} arranged adults, one spare part each): no splice ${pct(none / N)} | a random splice ${pct(rand / N)} | the best splice ${pct(bestSum / N)} | a splice helps in ${pct(improved / N)} of builds`);
  console.log('Abilities most often moved in the best splice: ' + Object.entries(tally).sort((a, b) => b[1] - a[1]).slice(0, 6).map(([k, v]) => `${k} ${v}`).join(', '));
}
