# Patchwork Beasts: Game Design Document

Written 2026-12-12. **This file is generated:** the prose is in `design/gdd/template.md` and
every table of numbers is filled in from the game's own code by `node design/gdd/build.js`. When
the code changes, run the script again and the numbers follow. "Patchwork Beasts" is a working
title.

**How to read the labels**

- **[BUILT]** is in the browser prototype now (`index.html`, `game.js`) and covered by its checks.
- **[DESIGNED]** is decided or drafted on paper but not in the game yet.
- **[OPEN]** is a question nobody has answered yet, usually because no one has played it.

Nothing here has been judged by a human playtest. Every balance number comes from bots.

## Contents

1. The game in one page
2. What is built and what is designed
3. The creature
4. Symbiosis: how parts feed each other
5. Combat
6. Growth and levels
7. A run, from egg to the last night
8. The day: food and the den
9. The day: the habitat map
10. Wild creatures and hunting
11. Daily events
12. The night fight
13. Parts: the 30 in the game
14. Parts: the 84-part design
15. Screens
16. Art, feel and sound
17. Saves, seeds and code
18. Balance: what the bots show
19. Decisions, open questions and risks
20. Appendix A: every constant
21. Appendix B: glossary A to Z

---

## 1. The game in one page

**Pitch.** A roguelike auto-battler for PC where you grow one creature out of body parts of
animals, plants, machines, fungi and bugs. The parts are alive: they make and eat Blood, Toxin
and Charge, and a part can only eat from the sockets it touches. Where you put each part decides
who feeds whom. Each night your creature fights another player's saved creature, automatically.

**Player fantasy.** "I grew this monster, and it works because I understood how its parts feed
each other."

**The unique mechanic: symbiosis.** Other auto-battlers combine items or units by counting
synergies. Here the combination is physical: a maker must touch its eater, overflow hurts the
owner, and a part cut off in a fight starves whatever it fed. The build is a small ecosystem.

**Pillars**

1. **Placement is the decision.** Which head, which legs, which tail, and what touches what.
2. **Everything is alive.** Parts grow by being used, are cut off in fights, regrow, rot.
3. **Fair nights.** Every player gets the same number of days, moves and nights. Randomness
   changes what is out there, never how much you can do.
4. **One animal, not stickers.** Every mix must look like it was born that way.

**Format.** PC (Steam) first, mouse and keyboard, 1920x1080, a free demo planned; mobile later.
Asynchronous PvP: you fight saved builds, there is no live netcode. A run lasts ten days and ten
nights, about 30 to 45 minutes (estimate, not measured).

**Core loop**

```text
Egg ──► Day 1 ──► Night 1 ──► Day 2 ──► Night 2 ──► … ──► Night 10 ──► Run end
          │           │
          │           └─ automatic fight against another player's creature of the same night
          └─ 4 moves on the habitat map (hunt, loot, rest, challenge) + food at the den
             (splice, nurse, mend, remains) + placing parts on the body
New life stage at nights 3, 6 and 9: more sockets, a new habitat, everything comes loose.
Three lost nights end the run early.
```

Concept diagrams of the run, the day and the map: `design/map-and-day.html`.

## 2. What is built and what is designed

| Area | State |
|---|---|
| Six sockets, links, feeding, spills | [BUILT] |
| Severing, aim, part health | [BUILT] |
| Four life stages, grafts, apex part | [BUILT] |
| Genome (genes) | [BUILT] |
| Seven kingdoms and their traits | [BUILT] |
| Growth by use, levels, nursing | [BUILT] |
| Eggs and quirks | [BUILT] |
| Habitats | [BUILT] |
| Splicing (hybrids) | [BUILT] |
| A part fits only where it grows | [BUILT] |
| Habitat map, 4 moves a day, fog, places | [BUILT] |
| Random place mix, surprises, daily events | [BUILT] |
| Equal nights (every night moves the run on) | [BUILT] |
| Seeds, daily run, saves, save migration | [BUILT] |
| Sound, screen shake, settings | [BUILT] |
| 30 parts | [BUILT] |
| 84 parts with a signature each | [DESIGNED] (`PARTS-84.md`) |
| Rarity (common, uncommon, rare, mythic) | [DESIGNED] |
| Online play: other players' saved creatures | [DESIGNED]: today your own saved builds and generated rivals stand in |
| PC screen layouts | [DESIGNED] (`design/PC-PROMPT.md`) |
| Final art (cuff joints, kingdom styles) | [DESIGNED] (`art/ART-DIRECTION.md`); the game still draws placeholder art |
| Bestiary, saved creatures gallery, run history | [DESIGNED] |

---

## 3. The creature

### 3.1 Base stats [BUILT]

Every creature starts from the same base, and its parts add to it.

{{BASE}}

Final stats are the base plus every attached part (and every gene with no ability, at half
value). Then three limits apply: attack speed is `1 + speed% / 100` attacks a second, never below
0.4; dodge is at most 60%; crit chance is at most 100%.

### 3.2 Sockets and links [BUILT]

A creature has a **body (core)** in the middle and five **outer sockets** in a ring around it,
in this order: head, back, tail, hind legs, front legs (and back to the head). The core touches
every socket. Each outer socket touches the core and its two neighbours on the ring.

```text
              Back
        Head ─┼─ Tail            ring: Head – Back – Tail – Hind – Front – Head
          │  Core  │             the core touches all five
       Front ─── Hind
```

{{SOCKETS}}

"Touches" is what feeding uses: a part eats from its own socket first, then from the sockets it
touches, in the order listed. Three things add links:

- **Fungus parts (Mycelium):** a Fungus part is linked to every socket, and every socket is linked
  to it.
- **The Overgrowth habitat:** every socket is linked to every other, for both creatures.
- **Genes** run from the core, so they reach every socket.

### 3.3 A part fits only where it grows [BUILT]

Decided by the owner on 2026-12-11 ("elephant legs in the head doesn't make any sense"). A body
goes in the core, a head on the head, a tail on the tail, a back part on the back. Limbs fit
either pair of legs: a front limb can be worn on the hind legs and the other way round.

- Wild creatures, generated rivals and saved builds obey the rule.
- An old save with a part out of place is refitted when it loads: the part moves to a free
  socket where it grows, or goes to the reserve.
- Abilities can still travel: splicing puts one part's ability on another part's body, and a
  gene runs from the core whatever its home.

### 3.4 Life stages [BUILT]

{{STAGES}}

At each new stage (before nights 3, 6 and 9) the creature goes through a **metamorphosis**:
more sockets open, the genome holds one more gene, the player chooses a new habitat, and the
body comes loose: every part can be moved freely until the next night (see 3.5). At the Apex
stage the player chooses one attached part to be the **apex part** (3.7).

### 3.5 Grafts: a body that grows in [BUILT]

After every night fight, the layout that fought is **grown in**. Until the next life stage, the
player may change only **one socket per fight** (a "graft"): put a part into an empty socket,
swap one part for another, or take one off. The **Supple** quirk allows two.

- A graft is counted as a socket whose part differs from the grown-in layout.
- A part won during the day goes straight onto the body if its own socket (or, for a limb, the
  other pair of legs) is open, empty and still within the graft limit; otherwise it waits in the
  **reserve**.
- A hybrid made by splicing takes its body part's place without costing a graft.
- At metamorphosis the body comes loose: no graft limit until the next night.

### 3.6 The genome [BUILT]

A part the player can spare, or has no socket for, can be **absorbed** into the genome.

- It is gone as a part (it cannot be put back on the body), but its **ability keeps running from
  the core**, where nothing can cut it off.
- A gene's rules fire **every second time** their trigger comes up (every 2 seconds, every 2nd
  attack, and so on). **Plant** genes (the Seed trait) fire at full pace.
- A gene gives none of the part's stats. A part with **no ability** gives **half its stats**
  (rounded) instead.
- Gene slots: 1 / 2 / 3 / 4 by stage (table 3.4), one more with the **Wide Genome** quirk.
- A gene can be released until the creature has fought a night with it; after that it is
  permanent.
- Absorbing a part that is on the body counts as a graft (the socket changes).

### 3.7 The apex part [BUILT]

At the Apex stage one attached part of the player's choice becomes the apex part: **its ability
fires twice** (it makes double and tries to eat double). Its stats do not change, so a part with
no ability gains nothing. Generated rivals make their most linked part the apex part.

### 3.8 Kingdoms [BUILT]

Every part belongs to a kingdom. A kingdom gives each of its parts the same trait; there is no
bonus for collecting a set.

{{KINGDOMS}}

The exact maths of each trait:

- **Beast, Rend.** When you hit, the wound to the enemy part is the hit's damage ×
  (1 + 0.2 × the number of Beast parts you still have attached), rounded. Two Beast parts: ×1.4.
- **Cold-blood, Regrowth.** A Cold-blood part that is cut off grows back after 4 seconds at full
  part health, working again. It drops what it held when it was cut off. A Cold-blood part never
  becomes a wound: one still growing back when a hunt ends counts as whole.
- **Sea, Bladder.** The socket of a Sea part holds twice as much of each resource (12 instead of
  6).
- **Bug, Shell.** A wound to a Bug part is cut to 70%, rounded up.
- **Machine, Vents.** The socket of a Machine part never spills: what does not fit is lost and
  does no damage.
- **Fungus, Mycelium.** A Fungus part is linked to every socket (3.2).
- **Plant, Seed.** As a gene, a Plant part fires at full pace instead of every second time.
- A hybrid has the traits of both its kingdoms.

---

## 4. Symbiosis: how parts feed each other

This is the heart of the game.

### 4.1 Resources [BUILT]

Three resources exist **only inside a fight**: **Blood** (red), **Toxin** (green), **Charge**
(yellow). They are not currencies, are never kept between fights, and are never shown as
rewards. Every fight starts with every store empty (except the **Yolk** quirk: 2 of each in the
core).

### 4.2 Makers and eaters [BUILT]

- A **maker** puts what it makes **into its own socket**.
- An **eater** pays for its ability by taking resources **from its own socket first, then from the
  sockets it touches**, in link order, until it has enough. If everything in reach together holds
  less than it needs, it takes nothing and its ability does not fire.
- An eater with no maker in reach never fires.
- One part can be both: Dynamo Core eats 1 Blood and makes 3 Charge.

### 4.3 Stores and spills [BUILT]

- Each socket holds up to **6** of each resource (+3 with **Deep Sockets**, +2 with **Turtle
  Shell**, ×2 for a **Sea** part's socket; cap bonuses add before the Sea doubling).
- What does not fit **spills**: the owner takes **3 damage per point** (×2 in the **Tar Pits**).
- A **Machine** part's socket vents instead: the overflow is lost, no damage.
- What the enemy puts into your core (Cobra Head, Jellyfish Tendrils, Puffball Spores) can make
  your core spill and hurt you.

### 4.4 Timing [BUILT]

Fights run in ticks of 0.05 seconds. Once a second, for each creature:

1. A Cold-blood part whose time is up grows back.
2. Speed-ups (haste) from the last second end.
3. **Eaters that fire every second** try to eat and fire, in socket order (head, core, front,
   back, hind, tail; genes right after the core).
4. **Makers that fire every second** make, in the same order.

So what is made this second is on offer to per-attack eaters until the next second, and the
per-second eaters take what is left first next time. Per-attack, on-hit and when-hit rules fire
when those events happen (5.2).

### 4.5 The feeding picture [BUILT]

Before a fight the game works out, for each resource, how much is made and eaten per second and
which maker touches which eater, and shows one verdict per resource:

| Verdict | Meaning |
|---|---|
| Balanced | made and eaten within 20% of each other |
| Eaters go hungry some of the time | made < 80% of what is eaten |
| More made than eaten: spills slowly | made > 120% of what is eaten |
| Nothing eats it: it spills and hurts you | made, never eaten |
| Nothing makes it: the eater does nothing | eaten, never made |
| Maker and eater do not touch | both exist, no maker touches an eater |

Per-attack rules are counted at the creature's attack speed; genes at half pace.

### 4.6 Who makes and eats what (the 30 built parts)

{{FEEDING_BUILT}}

### 4.7 A worked example

A Hatchling with **Bear Body** (core: makes 1 Blood a second) and **Wolf Head** (head: eats 1
Blood per attack for +8 damage):

- The Wolf Head touches the core, so it can eat the Bear's Blood.
- At 1 attack a second, the Wolf eats 1 Blood a second and the Bear makes 1: balanced. Each
  attack deals 10 + 2 + 8 = 20 before armour.
- Add **Gorilla Arms** in the front legs (eats 2 Blood per attack, −10% speed): now 3 Blood a
  second is wanted and 1 is made. The verdict turns to "eaters go hungry": the head and the arms
  compete for the same Blood, and whichever fires first in an attack takes it.
- Swap in **Mantis Blades** (eats 1 Blood a second for +45% speed that second): the Mantis eats
  before the Bear makes, so it takes last second's leftover; the Wolf now attacks more often and
  runs dry. The player sees the verdict and moves things around. This is the decision the game is
  built on.

---

## 5. Combat

### 5.1 The clock [BUILT]

- Tick: 0.05 s. Longest fight: 60 s.
- **Attack timing.** Each creature fills an attack bar at `attacks per second × (1 + haste% / 100)`
  per second and attacks when it is full. If both attack in the same tick, the order is random.
- **Stun.** A stunned creature's attack bar does not fill. Its per-second abilities keep running.
- **Haste** from abilities adds up within a second and ends at the next second.
- **Fatigue.** From 25 seconds on, both creatures lose health every second: round((t − 25 + 1) × 2),
  that is 2 at 25 s, 4 at 26 s, 6 at 27 s and so on, so every fight ends.

### 5.2 One attack, step by step [BUILT]

1. **Per-attack rules pay.** Every rule of the attacker that fires "per attack" tries to eat
   (gene rules only every second time). Those that can pay add their bonus damage, armour-
   piercing damage and stun. They pay **even if the attack then misses**.
2. **Dodge.** The defender dodges with its dodge chance (at most 60%). A miss ends the attack.
3. **Damage.** attack + bonus damage. A **critical hit** (crit chance) doubles that.
4. **Armour.** Armour is subtracted, but a hit always keeps at least a quarter of its damage:
   `max(damage × 0.25, damage − armour)`, rounded. Then armour-piercing damage is added in full.
5. **Block.** Each "when attacked" rule of the defender with a block (Frog Legs) that can pay
   cuts the damage by its percentage, rounded.
6. **The hit lands.** The defender loses that much health. A stun is applied (the longest one
   wins, it does not add up).
7. **A wound.** The hit also wounds one outer part of the defender (5.3) by the same damage ×
   Rend, then Shell if it is a Bug part. A part at 0 part health is **cut off** (5.4).
8. **On-hit rules** of the attacker fire (Tiger Claws, Lamprey Mouth, Spider Legs).
9. **Reflect.** Each "when attacked" rule of the defender with reflect (Crocodile Tail, Tesla
   Spines) that can pay deals its damage back to the attacker.

### 5.3 Where a hit lands: aim [BUILT]

- **The player** chooses an aim before a fight: **Auto**, or one of the enemy's outer sockets.
  Hits go to the aimed part while it is attached, then to the enemy's most linked part left.
- **Auto** means the enemy's **most linked part**: the outer part that takes part in the most
  maker-eater links (first in ring order on a tie).
- **Rivals and grown wild creatures** use Auto. **Young wild creatures** bite a random attached
  part.
- The core is never wounded. Once every outer part is gone, hits only cost health.

### 5.4 Part health and cutting off [BUILT]

- Each outer part has **60 part health + the part's own health bonus** (+25 with Thick Hide,
  −25 in the Boneyard).
- At 0 part health the part is **cut off** (severed). It stops working at once: its abilities stop,
  its stat bonuses go (the creature's maximum health stays), its store is emptied, and whatever it
  fed starves while whatever fed it may spill.
- **Cold-blood** parts grow back after 4 seconds.
- After a hunt, a part of yours that ended it cut off (and is not growing back) is **wounded**: it
  starts every later fight of that day cut off, the night's included, unless mended (8.3) or
  rested (9.6).

### 5.5 Winning [BUILT]

- A creature at 0 health loses.
- At 60 seconds the creature with the larger share of its health left wins.
- An exact draw counts as a loss for the player.

### 5.6 What the player watches [BUILT]

The fight is decided before it is shown (it is deterministic from the seed) and then played back:
damage numbers, misses, crits, spills, reflects, parts cut off and growing back, feeding drops,
each socket's stores as coloured numbers on the picture, health and part-health bars, a log. Speed
1x or 3x, and Skip. Feel and sound: section 16.

---

## 6. Growth and levels

### 6.1 How a part grows [BUILT]

There is no shop and no gold. Parts get stronger by being used.

- After a **night fight**, each attached part gains **1 growth** if it did its job:
  - an **eater** that was fed at least **60%** of the times it tried;
  - a **maker** whose output was at least 60% eaten rather than spilled;
  - a part **with no ability** that was not cut off.
- **Nursing** at the den gives 1 growth (8.3).
- Cutting off, in a hunt, a part you already wear gives that part 1 growth (10.4).
- A part cut from an **elder**, won from a **rival's ground**, or taken from a **golden carcass**
  arrives with **2 growth** (level 2).
- **Withering:** after a night, every part that is neither on the body nor in the genome loses
  all its growth.

### 6.2 Levels [BUILT]

{{LEVELS}}

At a level, a part's positive stats and its effects are multiplied: what it makes, puts into the
enemy or drains, its bonus damage, armour-piercing damage, healing, speed-up and reflect. A block
is capped at 80%. A stun is multiplied too. **What it eats stays the same**, so a grown part is
cheaper to run. Every value is rounded (halves round up). The full level 2 and level 3 values of
every built part are in section 13.

**A known quirk of the rounding:** a 1-point effect becomes 2 at level 2 and stays 2 at level 3
(×1.5 → 1.5 → 2; ×2 → 2). So Bear Body, Toad Body, Tiger Claws, Lamprey Mouth, Anglerfish Head
and other 1-point makers gain nothing in their ability from level 2 to level 3, only in their
stats. [OPEN] whether to round differently.

---

## 7. A run, from egg to the last night

### 7.1 Modes [BUILT]

- **Draft run** (the game): everything in this document.
- **Free build** (a sandbox): every built part owned, an Apex creature, a ladder of ten rivals
  of six parts at strengths 0.25 to 1, unlimited retries. For testing builds.

### 7.2 Seeds [BUILT]

- Every run has one **seed**, shown as 7 letters and digits (base 36, for example `1CC8FXY`).
- Everything random in a run comes from its own stream of that seed (eggs, rivals, each day's
  map, each day's event, each fight, the trader's stock), so one choice never changes another
  part of the run, and the same seed always gives the same run in any browser.
- **Daily run:** one seed per UTC day, the same for everyone; only the first attempt of the day
  is recorded.
- A seed can be copied, entered, or replayed ("Play this seed again"). Shared and daily seeds
  never use your own saved builds as rivals, so everyone meets the same rivals.

### 7.3 The egg [BUILT]

A run starts with a choice of **three eggs**. Each egg is a **body** (one of: {{EGG_BODIES}}) and
a **quirk** that lasts the whole run; the three eggs have different bodies and different quirks.

{{QUIRKS}}

The body goes into the core. The creature starts as a Hatchling with an empty head and front
legs: the first day's map provides the rest.

### 7.4 Ten days and ten nights [BUILT]

Decided by the owner on 2026-12-11: "so players battle equally."

- A run is **10 days and 10 nights**. Each day is followed by a night fight.
- **Every night moves the run on, won or lost.** A loss costs one of **3 lives**. Three losses
  end the run early.
- The run ends after night 10 ("Run finished: N of 10 nights won") or at the third loss ("Run
  over on night N").
- The top bar shows one circle per night: won (green), lost (red), tonight (gold), with gaps
  between life stages.

{{LADDER}}

**Who you fight each night.** In the finished game: another player's creature saved on the same
night of their run [DESIGNED]. Today [BUILT]: a generated rival per night, or, in a run on a
random seed, with a 50% chance per night, one of **your own** saved creatures from that night of
an earlier run. Generated rivals are made like this:

- For each night's spec, 150 rivals are built by "someone who understands feeding": 4 random
  sets of parts (each also tried with its limbs swapped), the best-linked kept, a random egg
  quirk, one gene fewer than the stage allows (the best of 8 tries), an apex part at Apex, and
  about two thirds of its working parts at the night's level.
- The 150 are ranked by how often they beat 40 random builds, and the night's **strength** picks
  one by rank (0.2 = from the weakest fifth).
- The rival is rebuilt in the player's habitat and in the day's weather.
- Night 1 was weakened on purpose: the bot lost it in 8 runs of 30 at strength 0.5.

**Saved creatures.** After every night fight the creature is saved as it fought (parts, apex,
genes, levels, quirk, night, won or lost). At most 12 per night are kept, oldest dropped first;
the same layout on the same night is kept once.

### 7.5 Habitats [BUILT]

From the Juvenile stage the creature lives somewhere, and every fight happens there: the
habitat's rule holds for **both** creatures. At each metamorphosis (before nights 3, 6 and 9) the
player chooses one of **two** habitats (never the current one). Parts of the habitat's two
kingdoms are 3× as likely on the map (carcasses, the trader, wild creatures).

{{HABITATS}}

### 7.6 Metamorphosis [BUILT]

When the next night belongs to a new life stage: the creature grows (more sockets, one more gene
slot, drawn bigger), the body comes loose (no graft limit until the next night), and the player
chooses a habitat. Then the day begins.

---

## 8. The day: food and the den

### 8.1 What a day holds [BUILT]

A day starts with **4 moves**, the creature **at its den**, every wound healed, and today's
**event** (section 11). In any order the player can:

- travel the habitat map (section 9), spending moves;
- spend food at the den (8.3);
- place, move, take off or absorb parts on the body (within the graft limit, 3.5);
- choose the aim for tonight and look at tonight's rival.

Pressing **Night N: fight** ends the day. Moves not used are lost; food is kept.

### 8.2 Food [BUILT]

Food is the only currency. It is never spent on travel.

| Food | Amount |
|---|---|
| At the start of a run | 4 |
| After every night, win or lose | 1, +1 for each of your parts that grew (up to 3), +1 for each enemy part you cut off (up to 3) |
| Beating a rival's ground that holds nothing new | +3 |

### 8.3 At the den [BUILT]

| Action | Food | What it does | Limit |
|---|---|---|---|
| **Splice** | 3 | fuse two parts into a hybrid (8.4) | any number, food allowing |
| **Nurse** | 2 (1 on a Moulting day) | one part on the body or in the genome gains 1 growth | each part once a day; not at level 3 |
| **Mend** | 2 | every wounded part is whole again | when something is wounded |
| **The rival's remains** | 1 | keep 1 of up to 3 parts of the rival you beat last night: the parts you cut off first, then the rest | once, after a won night |
| **The wandering trader** | 2 | keep 1 of 3 parts you do not have that fit an open socket | trader days only, once |

### 8.4 Splicing [BUILT]

Two parts become one **hybrid**: the **body** of the first (its stats, its socket, its look) and
the **ability** of the second, with **both kingdoms' traits**.

- Either part can be on the body or in the reserve; genes cannot be spliced.
- The ability part must have an ability. A hybrid cannot be spliced again.
- The hybrid is named after both (for example "Cobra-Wolf Head": a Wolf Head body with the Cobra
  Head's ability).
- It takes its body part's socket (or the ability part's socket, if it fits there) without
  costing a graft, and starts with the higher growth of the two.
- Both original parts are **used up for the run**: they cannot be found again. A wound on either
  is gone (new tissue).
- With the 30 built parts, {{SPLICE_COUNT}} different hybrids are possible.

---

## 9. The day: the habitat map

### 9.1 Shape [BUILT]

A map is drawn fresh every day from the seed, the day, the life stage, the habitat and the
event, never from what the player owns. Your den is at the left; places stand at three
distances (Near, Further out, Far) and are joined by paths.

{{LANDS}}

How paths are laid: each place links to the nearest place in the next column and sometimes also
to the one beside it; no place is left unreachable; within a column, neighbouring places are
linked with the land's path chance. Every place is at most 3 steps from the den.

### 9.2 What is on it [BUILT]

Every map has **two lone young prey next to the den**, carrying different kinds of part (so a
Hatchling can always complete its body), and an **elder** and a **rival's ground** far out. Every
other place is drawn from this table, multiplied by the habitat's lean above (and by 4 for packs
on a Migration day):

{{DRAW}}

At most, counting the sure ones: {{MOST}}.

**Surprises.** Each drawn place has a 6% chance to be a surprise instead: near or further out,
half the time a **wandering elder** (an elder where elders are never found) and half the time a
**golden carcass**; far out, a golden carcass. Across many maps that is about one surprise for
every four maps.

### 9.3 Moving [BUILT]

- Each step along a path costs **1 move**; 4 a day, for every player.
- From the den or a place you stand on, you can go to any place linked to it.
- Walking back to the den or to a place already visited costs a move and does nothing there.
- Places you can reach now have their paths lit; the route walked today is drawn solid.

### 9.4 Fog [BUILT]

You always see what **kind** of place each one is. You see **what it holds** (the creature, its
parts, a carcass's parts) only for places next to the den, places you have visited and places
next to those. On a **Clear skies** day, everything is visible.

### 9.5 Losing on the map [BUILT]

Losing a fight on the map costs **no life**. You **limp home**: the day's travelling is over, any
part of yours cut off stays wounded for the night, and you keep every part you cut off (from wild
creatures). Den actions and the night still happen.

### 9.6 The places [BUILT]

| Place | What happens | Reward |
|---|---|---|
| **Lone prey** | one fight against a young (or a grown) wild creature | every part you cut off (10.4) |
| **Pack** | 2 young, or 2 young and a grown one, fought one after another with no rest: your health and part health carry over, and your aim holds for each of them that has that part | every part you cut off |
| **Elder's lair** | one fight against an elder: full size, every socket filled, well arranged, aims at your most linked part | every part you cut off, each arriving at 2 growth |
| **Carcass** | no fight | keep 1 of up to 3 parts (2 on a Plenty day) |
| **Shelter** | no fight | every wound heals |
| **Rival's ground** | one fight against a creature built like tonight's rival (in a random-seed run, half the time one of your own saved creatures of this night) | win: keep 1 of its parts, body included, at 2 growth; if it has nothing new for you, 3 food. Parts you cut off there are not kept |
| **Golden carcass** (surprise) | no fight | keep 2 parts, both at 2 growth |
| **Wandering elder** (surprise) | an elder near the den | as an elder |

A carcass holds parts that fit a socket your stage has open, leaning to the habitat's kingdoms.
Before going, the player can open any seen place for a preview: the creature full size in the
arena, its parts tagged (10.4), and the aim buttons.

---

## 10. Wild creatures and hunting

### 10.1 Wild creatures [BUILT]

Wild creatures are natural: every part in its own socket, put together by chance rather than by
design. Their parts lean 3× to the habitat's kingdoms.

{{WILD}}

"Tries at a good layout": how many random creatures are built and the best-linked one kept. One
of the two lone young next to the den is sure to carry a part in a socket the other does not.

### 10.2 A hunt [BUILT]

- The whole hunt is decided from the seed when it starts (one fight per pack member) and then
  played back; closing the page in the middle replays the same hunt.
- You start at full health, with today's wounds already cut off.
- The day's weather holds for both sides.

### 10.3 Wounds [BUILT]

A part of yours that ends a hunt cut off (not Cold-blood, which counts as whole) is **wounded**:
it starts every later fight of that day cut off, the night's included. Mend (2 food) or a shelter
heals it; a new day heals everything. The fighter panel lists your wounds.

### 10.4 What you take home [BUILT]

You keep **every part you cut off** from wild creatures, **win or lose**. For each one:

| Tag | When | What you get |
|---|---|---|
| **new** | you do not have it | the part; it goes onto the body if its socket is open, free and within the graft limit, else into the reserve |
| **yours grows** | you wear it (body or genome), have not nursed it today and it is below level 3 | 1 growth for your own, and it counts as nursed today |
| **you have it** | otherwise | nothing |
| **used up** | you spliced it away earlier this run | nothing |

A part cut from an elder arrives at 2 growth. So the aim decides the loot: aim at the part you
want.

---

## 11. Daily events

One event a day, drawn from the seed, the same for everyone on that seed.

{{EVENTS}}

- **Weather** (Storm, Blood moon, Toxic bloom): every part that makes that resource makes 1 more,
  in every fight that day: your hunts, the wild creatures, the rival's ground, and tonight's
  fight, for both creatures. It adds to the habitat's +1.
- **Migration:** packs are 4× as likely when the map is drawn.
- **Clear skies:** the fog is gone (9.4).
- **Moulting season:** nursing costs 1 food.
- **Wandering trader:** a den action (8.3).
- **Plenty:** carcasses let you keep 2 parts.

---

## 12. The night fight

### 12.1 Before [BUILT]

The arena shows tonight's rival full size: its parts, its feeding verdicts, its stats, which of
your parts it will aim at first, and the aim buttons for yours. Your wounds are shown. The player
can still change the body (within the graft limit) and the aim.

### 12.2 After [BUILT]

In this order: the layout that fought is **grown in** (3.5); genes that fought become permanent;
the creature is **saved** for future rivals (7.4); parts that did their job **grow** (6.1); parts
off the body wither; **food** is paid (8.2); after a win the rival's **remains** go to the den
(8.3); the night is recorded; a loss costs a life. Then the next day, or a metamorphosis, or the
run end.

### 12.3 Run end [BUILT]

A summary: nights won, the seed (copy, play again), the stage and night reached, the last fight
(who, how long, health lost to your own spills, parts lost), the creature as it ended, and how
many of its builds were saved. The run's save is deleted; saved creatures and settings stay.

---

## 13. Parts: the 30 in the game [BUILT]

Each part has a home socket, a kingdom, stat bonuses and at most one ability. "Part health" is
for an outer part: 60 plus its own health bonus.

{{PARTS_BUILT}}

### 13.1 At level 2, level 3, as a gene, as the apex part

{{PARTS_LEVELS}}

### 13.2 Where parts come from [BUILT]

There is no shop. Parts come from: the egg (the body), wild creatures (what you cut off),
carcasses, golden carcasses, the rival's remains, the rival's ground, and the trader. Wherever a
part is offered at random, parts of the habitat's two kingdoms are 3× as likely. A part you have
spliced away is never offered again.

---

## 14. Parts: the 84-part design [DESIGNED]

Drafted 2026-12-11 at the owner's request ("every part has to be unique from every other part,
not just like numbers patch"). Full reasoning in `PARTS-84.md`. **Nothing here is in the game;
the numbers are first guesses.**

### 14.1 Rules every part follows

- **A job and one signature.** The job is plain feeding (makes or eats a resource). The signature
  is one rule no other part has. A passive rule counts.
- **No signature repeats.** Some share a trigger (cut off, dodge, spill…) but never the effect.
- **Rarity buys more per socket, when built around.** Uncommon about 15% stronger than common,
  rare about 30%, only when the part's condition is met. A part's level counts for more than its
  rarity: a fully grown common part beats a fresh rare one.
- **Mythic bends a rule.** One per kingdom, its mythical creature, found only on elders and
  rival-held ground.
- Each kingdom: 2 heads, 2 bodies, 2 front legs, 2 hind legs, 2 tails, 2 backs; 5 common, 4
  uncommon, 2 rare, 1 mythic. 35 / 28 / 14 / 7 in all. ● marks the 30 already in the game.

### 14.2 Kingdom identities

| Kingdom | Feeds on | What its parts do |
|---|---|---|
| Beast | Blood | the hunt: crits, heavy wounds, cutting parts off, feeding on what is cut |
| Cold-blood | Toxin, Blood from others | losing parts on purpose: tails that drop, heads that grow back stronger, venom |
| Sea | Charge | store up and let go: big stores, stuns, discharges |
| Plant | Blood | grow and spread: feeding neighbours, levels and genes, slow ramps |
| Machine | Charge made from Blood | run hot: waste is free, overflow is power, precise hits |
| Fungus | Toxin | feed on decay: rot from lost parts, spores, parts that stop working |
| Bug | Toxin, speed | many small hits: speed that builds, armour that cracks, empty sockets filled |

### 14.3 Feeding balance of the 84

{{P84_FEEDING}}

Charge comes only from Sea and Machine; Cold-blood and Machine make no Blood. That pull between
kingdoms is on purpose.

### 14.4 Every part

{{PARTS_84}}

### 14.5 What the 84 need from the engine

About 35 new shared keywords, each written once and reused. Triggers: a part is cut off (yours,
theirs, any), would be cut off, grows back; you dodge, block, crit or take a crit; you would die;
every Nth attack or N seconds; time into the fight; health below a share; while stunned or sped
up; fed several seconds in a row; first hit. Effects: rules for where hits land; stacking slows
and losses of armour or dodge; damage over time on the attacker or on a part; a part that stops
working for a second or for good; less healing; healing from damage; a shield; resources moved
(spills sent elsewhere, overflow kept, a neighbour fed, a cut-off part's store taken); kingdom
changes; a part that becomes a gene; a stolen ability; grubs in empty sockets; links changed;
extra attacks.

**Least sure of:** Golem Heart (switches spills off), Fairy Ring Cap (also helps the enemy),
Buzzsaw Arm (doubles on-hit abilities), Kraken Arms (a stolen ability), Chameleon Feet and
Mudskipper Fins (two kingdoms on one part).

---

## 15. Screens

### 15.1 Screens in the prototype [BUILT]

The prototype is one web page; its screens are panels that appear and disappear. All of it is
placeholder layout, built for testing the rules.

**Top bar (always).** Title; mode switch (Draft run / Free build); Settings; "Saved builds N" with
Clear; the life stage ("Hatchling (1 of 4)"); lives as hearts; one circle per night (won green,
lost red, tonight gold; gaps between stages).

**How to play (always, folded).** The rules in short, with the seven kingdoms and their traits.
Opens by itself the first time.

**Run info (draft run).** The egg and its quirk; the seed and the day; food ("earned at night,
spent at the den, kept if unspent"); the habitat and its rule.

**Choose your egg.** Three egg cards (body, its kingdom and trait, its health and ability, the
quirk). Below: the seed with Copy, "Play today's daily run", "or enter a seed" with "Play this
seed", and today's daily result if played.

**Choose a habitat.** Two habitat cards: name, rule, favoured kingdoms, and a preview line of how
your creature and tonight's rival would do there.

**The day.** Heading "Day N of 10" and your food. "At your den": cards for Splice, Nurse, Mend,
the rival's remains and, on trader days, the wandering trader, each with its price and greyed
when not possible. Today's event in a gold-edged banner (plain on a calm day). A line with the
habitat, its land and the moves left. The short rule text. The last result ("You brought down
the Woar. Cut off and kept: Wolf Head (in your head socket).") The map: den at the left, place
tiles at three distances, paths drawn under them; reachable places outlined gold with "1 move";
visited places dimmed; unseen ones dashed "not seen yet". On a narrow window the map turns
upright (den at the top). Footer: "When you are done, or out of moves, press Night N: fight."

**A place, before you go.** The creature in the arena, a heading with its name, distance and
moves left, the rule text for that kind of place, its parts tagged new / yours grows / you have
it / used up, and "Back to the map". The big arena button turns into "Hunt · 1 move",
"Challenge · 1 move", "Go there · 1 move" or "Rest there · 1 move".

**Nurse a part.** Your parts on the body and in the genome, each with its level and growth;
greyed when nursed today or at level 3.

**Splice two parts.** Pick the body part, then the ability part; a preview of the hybrid; Confirm.

**Pick a part.** Title from the source ("The carcass: keep a part", "The golden carcass: keep 2
parts, already grown (2 to go)"), the parts as cards, each with where it would go.

**Arena (always).** Two fighter panels and a centre column.
- Fighter panel: who it is (your creature, wild · young, a rival, your build from run N), its
  name, the picture, health bar, a part-health bar per outer part, the feeding verdict per
  resource, the stats, what it was fed last fight. For the rival: the aim buttons ("Aim your hits
  at" / "You keep what you cut off. Aim at"), its core, apex part and genes. For you: which of
  your parts it will hit first, and your wounds.
- Centre: "Night N of 10" or the place being fought, the big action button, Speed 1x/3x, Skip,
  the result line, "Test vs 200 random builds" with the win rate, and the fight log.
- During a fight: numbers float over the pictures, stores show as coloured numbers on each
  socket, parts cut off fall away, the loser falls over.

**Body map (always).** The stage and what opens next; the six sockets as tiles linked by lines
(a coloured line where a maker feeds an eater); each tile with its part or "takes a head / a
front or hind limb …"; at Apex, the apex part buttons; the genome tile. Beside it, your parts in
lists by where they grow ("Front limbs (fit hind too)"), outlined when they fit the chosen socket,
with notes like "grows only on the tail, opens when you become an Adult".

**Run end.** See 12.3.

**Settings (dialog).** Master volume, Music, Sound effects, Interface sounds, Screen shake, Reduce
flashing, Text size (100 / 125 / 150 / 200%); Abandon this run; Done.

**Art sheet (`index.html?sheet`).** Every body with every part in every socket where it grows,
for judging the art.

### 15.2 Screens of the PC game [DESIGNED]

Desktop layout throughout: a thin top bar, a left panel, a large centre (the creature, the map or
the arena takes at least half the screen), a right panel; hover tooltips; keyboard hints. Full
prompts for concept images: `design/PC-PROMPT.md`; earlier descriptions:
`design/SCREENS-FOR-IMAGES.md`.

| # | Screen | Left | Centre | Right / bottom |
|---|---|---|---|---|
| 1 | Main menu | title, menu (Continue, New run, Daily run, Bestiary, Saved creatures, Run history, Settings, Quit) | a dusk landscape with one creature | version, today's daily seed |
| 2 | Settings | categories (Game, Audio, Video, Accessibility, Controls) | options | Apply, Back |
| 3 | Choose your egg | — | three egg cards | preview of the body; seed, Daily run, Start run [Enter] |
| 4 | Choose a habitat | — | two habitat panels with rule, kingdoms, your creature there | Live here |
| 5 | Metamorphosis | — | the creature bursting from its husk, new sockets glowing | what changed; Continue |
| 6 | The day | den actions with prices | the habitat map, fog, lit paths, hover tooltip per place | your creature, wounds, Night N: fight [Space]; top: day, nights, lives, food, moves, event |
| 7 | A place | (day screen behind) | the creature full size | parts and tags, aim, Hunt · 1 move, Back [Esc] |
| 8 | Battle | your parts and how well fed | the arena: part-health bars, store pips, feeding drops, spills, cut-off parts | timer, Pause, 1x, 3x, Skip; the log |
| 9 | Night intro | your creature | VS, tonight's event | the rival ("saved by another player, night N"), Fight |
| 10 | After a fight | — | result window: what grew, food, parts kept, wounds | Next day / Back to the map |
| 11 | Your creature | reserve by socket, fitting parts outlined | the creature with socket rings and feeding lines, warnings | tabs Stats / Flows / Genome; Splice, Nurse, Test |
| 12 | Pick a part | — | 2 or 3 part cards with where each would go | Take, Back |
| 13 | Splice | — | body part + ability part → hybrid | Splice · 3 food |
| 14 | Nurse | — | parts with levels and growth bars | Nurse · 2 food |
| 15 | Run end | the final creature | nights, summary table, seed | Play this seed again, New run |
| 16 | Bestiary | the seven kingdoms with counts | 12 part tiles per kingdom, rarity frames, unfound as silhouettes | the hovered part's card |
| 17 | Saved creatures | filters by night | creature cards (night, won/lost, date) | the selected creature |
| 18 | Run history | — | table: run, result, habitats, stage, nights won/lost, parts found | details of the selected run |

**The part card** (used everywhere): rarity frame (grey common, green uncommon, blue rare, gold
mythic), the part on a small stage, name, socket icon, kingdom tag in its accent colour, the job
line with a resource icon, the signature line, level pips 1 to 3, stat chips. [DESIGNED]

**Icons:** resources (Blood drop, Toxin bubble, Charge bolt), the seven kingdoms (paw, scale, wave,
leaf, gear, mushroom, beetle), sockets, map places, the nine events, statuses (wound, spill, cut
off, stun, level up, life, food, move). [DESIGNED]

### 15.3 Input and comfort [BUILT]

- Everything works with the mouse; buttons are real buttons, so the keyboard can reach them, and
  the focus stays on the same control after the screen redraws.
- Settings: four volume buses, screen shake 0 to 100%, reduce flashing (a tint instead of a
  flash), text size up to 200% (the layout narrows when the text is enlarged).
- A system "reduce motion" preference starts the game with shake off and flashing reduced.

---

## 16. Art, feel and sound

### 16.1 Art direction [DESIGNED; placeholder art BUILT]

The full brief is `art/ART-DIRECTION.md`. In short:

- **Frame:** flat 2D side view; creatures face right, the rival is mirrored. A whole creature is
  about 250×175 px in a fight; a part 40 to 90 px. 1920×1080 target.
- **One animal, not six stickers:** one outline around the whole silhouette (1.6 px), flat fills,
  one light from above, one shadow under the animal.
- **The cuff** (owner's choice, 2026-12-11, after rejecting soft blended joins as "blurry at the
  connections"): where a part meets the body, a flap of the body's skin laps over the part's root
  with a hard edge. Each body brings its own cuff edge: Bear fur teeth, Toad smooth lip, Dynamo
  bolted plate, Fungal Trunk scalloped frill. No gradients, fades or see-through limbs.
- **Kingdom styles:** Beast heavy wedges and fur ticks (rust); Cold-blood S-curves and scale dots
  (moss); Sea drops and ribbons (teal); Bug thin segments and plates (amber); Machine straight edges
  and rivets (steel blue); Fungus domes and gills (bone); Plant leaves, tendrils, bark (leaf green).
- **Resource colours** are reserved for things that make or eat that resource: Blood #ff7b7b,
  Toxin #a6d854, Charge #ffe04d.
- **Interface:** background #14161c, panels #1d2029 / #262a36, lines #333848, text #e8eaf0,
  muted #9aa1b3, gold accent #f5b942, good #5fd08a, bad #ff6b6b.
- **Joint contract:** each socket has a fixed joint point and mound size; a part's root (at least
  12 px of plain neck, hip or stalk) sits on it; faces and claws never within 14 px of the joint.
- **State:** the game still draws code-made placeholder parts with the older soft joins. Redrawn
  bodies with cuffs exist as drafts (`art/figma-export/`), in the owner's private Figma file.
- **AI content:** the placeholder art was written as code by an AI assistant; concept images may
  be generated. Steam's content survey asks about this; keep a record per asset.

### 16.2 Feel [BUILT]

Every fight event fires one feedback bundle sized to it, so the fight stays in proportion:

{{FEEL}}

Shake is a "trauma" value that decays at 1.6 a second; the screen moves by trauma² up to 9 px
across, 6 px down and 2.2° of roll. A hit-freeze slows playback to 5% for at most 0.15 s, with
0.25 s between freezes. Flashes never exceed 3 a second (WCAG 2.3.1). The settings scale shake
down to nothing and replace flashes with a tint.

### 16.3 Sound [BUILT]

All sound is made by code (no audio files). Sounds: {{SOUNDS}}. A quiet procedural music bed at
{{AUDIO}}; a repeat is varied by up to a semitone and 2 dB so it never sounds identical. Four
buses (master, music, effects, interface) with these defaults: `{{DEFAULTS}}`. Sounds pan to the
side of the creature that makes them. Hunt sounds have not been listened to by a person.

---

## 17. Saves, seeds and code

### 17.1 Files [BUILT]

| File | What it is |
|---|---|
| `game.js` | the rules: parts, building a creature, feeding, fights, rivals, the map, events, saves, seeds. Runs in the browser and in Node |
| `index.html` | the page: screens, the run, the day, drawing creatures, playback |
| `feel.js` | screen shake, hit-freeze, flashes |
| `audio.js` | sound and music, made by code |
| `balance.js` | Node script: measures part and kingdom balance |
| `test.js` | Node checks: `node test.js` (52 checks, all pass on 2026-12-12) |
| `PARTS-84.md`, `BRIEF.md`, `art/ART-DIRECTION.md`, `design/` | design documents |
| `v1-tags` … `v15-map` | copies of earlier versions |

### 17.2 Determinism [BUILT]

Every fight, map, rival and offer comes from the run's seed through its own stream (an FNV-1a
style hash of the seed and a purpose, then a mulberry32 generator), both written in the game's
own arithmetic so a seed gives the same run everywhere. A fight is fully decided before it is
shown; reloading the page in the middle replays the same fight or hunt.

### 17.3 Saves [BUILT]

| Save | Key | Holds |
|---|---|---|
| The run | `patchwork-beasts-run` | everything about the run in progress; deleted when the run ends |
| The profile | `patchwork-beasts-v4` | saved creatures (rivals for later runs), the daily result |
| Settings | `patchwork-beasts-settings` | volumes, shake, flashing, text size |

- Each save is plain data with an integer version (now 4). It is written to a temporary key, the
  previous one kept as `.bak`, then put in place, so a crash never loses both.
- Loading refuses a save from a newer version, migrates older ones one step at a time, and checks
  every field before using anything; a broken save falls back to the backup, then to a new run,
  never touching the saved creatures.
- Migrations so far: 1→2 hunts replaced the old day sites; 2→3 parts that sat out of place move
  to where they grow or go to the reserve; 3→4 the day became a map travelled in moves, and every
  night moves the run on.
- Checkpoints: every step of a run is saved; closing the page keeps it; a fight that had begun is
  fought again with the same result.

### 17.4 Rebuilding this document

`node design/gdd/build.js` reads `design/gdd/template.md` and fills every table placeholder from the
code. Change rules in the code, then rebuild; change words in the template.

---

## 18. Balance: what the bots show

All numbers come from bots playing full runs in Node (30 runs per setting) and a bot clicking
through the page. They say whether the systems hold together, not whether anything is fun.

| Measure | Result |
|---|---|
| A bot that scouts tonight's rival (random days, events on) | 9.3 of 10 nights won; 28 of 30 runs last all ten |
| A bot that does not scout | 7.6 nights won; 18 of 30 last all ten |
| The same without daily events | 9.1 and 7.6 |
| Before the random mix (fixed places per habitat) | 8.5 and 7.2 |
| A creature that never leaves the den | 0.3 nights won |
| Moves used | about 20 of 40 a run |
| Places visited per run | about 8 lone prey, 3 packs, 2 elders, 5 carcasses, 0.5 shelters, 1.5 rival's grounds |
| Parts brought home per run | about 20 |
| Food left unspent per day | about 9 (the bot nurses only one step from a level) |
| Challenging rival's grounds or not | barely changes the result (8.7 / 7.1 never, 8.5 / 7.2 sometimes) |
| Page click-through | 6 full runs, 495 clicks, 82 map fights, 48 nights, 37 save-and-reload comparisons: no error, no difference |

**What this means:**

- The run is too easy against generated rivals. Against real players the average is 5 of 10 by
  definition, so this matters less once the game is online.
- The map is the only source of parts and everyone has the same moves: there is nothing to grind.
- Food piles up: a person probably nurses more than the bot, but the economy may need tightening.
- The rival's ground is safe to skip, which is wrong for a place meant to be the day's risk.

---

## 19. Decisions, open questions and risks

### 19.1 Decided by the owner

| Date | Decision | Owner's words |
|---|---|---|
| 2026-12-11 | A creature built from parts, fighting other players' saved creatures automatically | "so its an autobattler?" (yes) |
| 2026-12-11 | Staged runs, depth, a theme not limited to animals, one unique mechanic around symbiosis and parts | (brainstorm, "thinking aloud") |
| 2026-12-11 | Something to explore and combine between fights | "nothing to explore, nothing to combine" |
| 2026-12-11 | Parts that look like one animal | "right now we just put them with tape to each other" |
| 2026-12-11 | Hard-edged cuff joints, not soft blends | "for cuff, I think makes more sense" |
| 2026-12-11 | PvE fights during the day, not a copy of another game's day | "I hope it doesn't copy Bazaar on that part" |
| 2026-12-11 | A part fits only where it grows | "elephant legs in the head doesn't make any sense"; "Yes, limit them" |
| 2026-12-11 | A habitat map, mixed with players, no grinding PvE first, equal turns | "so players battle equally" |
| 2026-12-11 | Every part unique, real synergies, rarity that means better; far more parts, real and mythical | "every part has to be unique … not just like numbers patch" |
| 2026-12-12 | Random days: place mix, events, surprises | "so its a true rouge like"; "Yes, prototype it" |
| 2026-12-12 | PC first, not a mobile layout | "we need for pc" |
| 2026-12-11 | Figma for art, kept in the owner's personal account | "Use Figma … fully private" |

### 19.2 Open questions [OPEN]

1. Is placing parts so they feed each other fun for a new player? (The prototype's one question;
   see `BRIEF.md` for the keep and kill signals.) No playtest yet.
2. Do players read the feeding links, or guess?
3. Do 4 moves a day feel tight or generous to a person?
4. Is a lost night fair now that it cannot be retried?
5. Should the rival's ground be riskier or richer?
6. How much food should a day really give?
7. Online: how are saved creatures matched by night, and how many players are needed per night?
8. Which of the 84 designed parts break the balance first?
9. How long is a run in minutes, played by a person?

### 19.3 Risks

- **Depth hides behind reading.** Feeding is invisible until the player reads the verdicts.
  The battle screen must show flows, stores and spills, or wins and losses feel random.
- **Too many systems before a verdict.** Fourteen layers are built and none has been judged by a
  player.
- **Content cost.** 84 parts need about 350 pictures at today's rate, plus a cuff for each body.
- **Online cold start.** Fair nights need saved creatures for every night; until there are enough
  players, generated rivals must stand in without feeling fake.

---

## 20. Appendix A: every constant

{{CONSTANTS}}

## 21. Appendix B: glossary A to Z

- **Absorb:** put a part into the genome (3.6).
- **Aim:** which enemy part your hits go for (5.3).
- **Apex:** the fourth life stage; the **apex part** fires its ability twice (3.7).
- **Arena:** where fights are shown.
- **Auto (aim):** go for the enemy's most linked part.
- **Bladder:** the Sea trait: the socket holds twice as much.
- **Blood:** a resource (red).
- **Block:** cutting a hit's damage by a percentage (Frog Legs).
- **Body / core:** the middle socket; never cut off.
- **Carcass:** a map place with parts and no fight; **golden carcass**: keep 2, already grown.
- **Charge:** a resource (yellow).
- **Clear skies, Migration, Moulting season, Plenty, Storm, Blood moon, Toxic bloom, Wandering
  trader, Calm:** the daily events (11).
- **Cold-blood:** a kingdom; trait Regrowth.
- **Cuff:** the hard-edged flap of body skin over a part's root (16.1).
- **Cut off / severed:** a part at 0 part health stops working (5.4).
- **Daily run:** one seed per day, the same for everyone.
- **Den:** where each day starts; food is spent there (8.3).
- **Draft run:** the game, as opposed to **Free build**.
- **Drain:** taking a resource out of the enemy into your socket (Lamprey Mouth).
- **Eater:** a part that pays a resource to fire its ability.
- **Egg:** a body plus a quirk; the start of a run (7.3).
- **Elder:** the strongest wild creature; its parts arrive grown.
- **Fatigue:** growing damage to both creatures after 25 seconds.
- **Fit rule:** a part grows only where it belongs (3.3).
- **Fog:** places whose contents you have not seen yet (9.4).
- **Food:** the only currency (8.2).
- **Fungus:** a kingdom; trait Mycelium.
- **Gene / genome:** an absorbed part whose ability runs from the core at half pace (3.6).
- **Graft:** one change to the grown-in body (3.5).
- **Growth:** points that level a part up (6).
- **Habitat:** where the creature lives; its rule holds in every fight (7.5).
- **Haste:** a speed-up that lasts until the next second.
- **Hunt:** a fight on the map against wild creatures (10).
- **Hybrid:** a spliced part (8.4).
- **Inject:** putting a resource into the enemy's core (it may spill there).
- **Kingdom:** Beast, Cold-blood, Sea, Bug, Machine, Fungus, Plant (3.8).
- **Level:** 1 to 3; ×1.5 and ×2 at levels 2 and 3 (6.2).
- **Life stage:** Hatchling, Juvenile, Adult, Apex (3.4).
- **Limp home:** what happens when you lose on the map (9.5).
- **Machine:** a kingdom; trait Vents.
- **Maker:** a part that puts a resource into its own socket.
- **Mend:** heal every wound for 2 food.
- **Metamorphosis:** reaching a new life stage (7.6).
- **Move:** one step on the map; 4 a day.
- **Mythic:** the highest rarity in the 84-part design; one per kingdom.
- **Nurse:** give a part 1 growth for 2 food.
- **Pack:** wild creatures fought one after another with no rest.
- **Part health:** how much wounding an outer part takes before it is cut off.
- **Pierce:** damage that ignores armour.
- **Plant:** a kingdom; trait Seed.
- **Quirk:** the egg's lasting perk (7.3).
- **Rarity:** common, uncommon, rare, mythic [DESIGNED].
- **Reflect:** damage dealt back to the attacker.
- **Regrowth:** the Cold-blood trait: grows back 4 s after being cut off.
- **Remains:** the parts of the rival you beat, kept at the den for 1 food.
- **Rend:** the Beast trait: harder wounds per Beast part.
- **Reserve:** parts you own that are not on the body.
- **Rival:** tonight's opponent; **rival's ground:** a map place held by one.
- **Sea:** a kingdom; trait Bladder.
- **Seed:** the number a run is made from; also the Plant trait (genes at full pace).
- **Shell:** the Bug trait: wounds cut to 70%.
- **Shelter:** a map place where wounds heal.
- **Signature:** the one unique rule of a part in the 84-part design.
- **Socket:** a place on the body: head, body, front legs, hind legs, tail, back.
- **Splice:** fuse two parts into a hybrid for 3 food.
- **Spill:** resource that does not fit a socket; 3 damage per point.
- **Store:** what a socket holds; 6 of each resource by default.
- **Strength (rival):** where a generated rival ranks among 150.
- **Stun:** time when a creature's attacks do not charge.
- **Surprise:** a rare map place: wandering elder or golden carcass.
- **Toxin:** a resource (green).
- **Trait:** what a kingdom's tissue does (3.8).
- **Vents:** the Machine trait: overflow is lost, no damage.
- **Verdict (feeding):** balanced, short, surplus, spill, starved, apart (4.5).
- **Weather:** the events that make one resource's makers make 1 more.
- **Wild creature:** young, grown or elder (10.1).
- **Wither:** parts off the body and genome lose their growth after a night.
- **Wound:** a part cut off in a hunt that stays cut off for the rest of the day (10.3).
