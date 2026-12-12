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

| Stat | Every creature starts with |
|---|---|
| Health | 100 |
| Attack (damage per hit) | 10 |
| Crit chance | 5% |
| Store per socket | 6 of each resource |
| Attack speed | 1 attack a second |
| Armour, dodge | 0 |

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

| Socket | Opens at | Touches (can eat from) | Part health |
|---|---|---|---|
| Head | Hatchling | Body (core), Front legs, Back | 60 + the part's own health |
| Body (core) | Hatchling | Head, Back, Tail, Hind legs, Front legs | cannot be cut off |
| Front legs | Hatchling | Body (core), Hind legs, Head | 60 + the part's own health |
| Back | Juvenile | Body (core), Head, Tail | 60 + the part's own health |
| Hind legs | Juvenile | Body (core), Tail, Front legs | 60 + the part's own health |
| Tail | Adult | Body (core), Back, Hind legs | 60 + the part's own health |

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

| Stage | Open sockets | Gene slots | Apex part | Drawn size | Nights |
|---|---|---|---|---|---|
| Hatchling | Head, Body (core), Front legs | 1 | — | 70% | 1, 2 |
| Juvenile | Head, Body (core), Front legs, Back, Hind legs | 2 | — | 85% | 3, 4, 5 |
| Adult | Head, Body (core), Front legs, Back, Hind legs, Tail | 3 | — | 100% | 6, 7, 8 |
| Apex | Head, Body (core), Front legs, Back, Hind legs, Tail | 4 | yes: one part fires twice | 108% | 9, 10 |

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

| Kingdom | Trait | What it does | Parts built | Parts in the 84 draft |
|---|---|---|---|---|
| Beast | Rend | your hits wound enemy parts 20% harder for each Beast part you have | 6 | 12 |
| Cold-blood | Regrowth | grows back 4 seconds after it is severed | 7 | 12 |
| Sea | Bladder | its socket holds twice as much | 5 | 12 |
| Bug | Shell | wounds to it are cut to 70% | 3 | 12 |
| Machine | Vents | its socket never spills: overflow is lost harmlessly | 3 | 12 |
| Fungus | Mycelium | linked to every socket, not only its neighbours | 3 | 12 |
| Plant | Seed | as a gene it runs at full pace | 3 | 12 |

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

| Resource | Made by | Eaten by |
|---|---|---|
| Blood | Lamprey Mouth, Bear Body, Tiger Claws, Bloodroot Vines | Wolf Head, Dynamo Core, Gorilla Arms, Mantis Blades, Frog Legs, Crocodile Tail, Lizard Tail |
| Toxin | Toad Body, Venom Sacs, Spider Legs | Cobra Head, Flytrap Head, Fungal Trunk, Morel Club, Puffball Spores, Scorpion Tail |
| Charge | Anglerfish Head, Dynamo Core, Eel Tail | Pistol Shrimp Claw, Tesla Spines, Jellyfish Tendrils, Piston Legs, Root Legs |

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

| Level | Growth needed | With Quick Growth | Multiplier |
|---|---|---|---|
| 1 | 0 | 0 | ×1 |
| 2 | 2 | 1 | ×1.5 |
| 3 | 5 | 4 | ×2 |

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

A run starts with a choice of **three eggs**. Each egg is a **body** (one of: Bear Body, Toad Body, Dynamo Core, Fungal Trunk) and
a **quirk** that lasts the whole run; the three eggs have different bodies and different quirks.

| Quirk | Effect |
|---|---|
| Thick Hide | its outer parts have 25 more part health |
| Deep Sockets | every socket holds 3 more |
| Yolk | starts every fight with 2 Blood, 2 Toxin and 2 Charge in its core |
| Wide Genome | its genome holds one more gene |
| Supple | two grafts per fight instead of one |
| Quick Growth | its parts level up one growth sooner |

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

| Night | Stage | Rival parts | Rival strength (0 = weakest of 150, 1 = strongest) | Rival growth | Rival part level |
|---|---|---|---|---|---|
| 1 | Hatchling | 2 | 0.2 | 0 | 1 |
| 2 | Hatchling | 3 | 0.45 | 0 | 1 |
| 3 | Juvenile | 3 | 0.85 | 0 | 1 |
| 4 | Juvenile | 4 | 0.8 | 1 | 1 |
| 5 | Juvenile | 5 | 0.75 | 1 | 1 |
| 6 | Adult | 5 | 0.8 | 2 | 2 |
| 7 | Adult | 6 | 0.65 | 2 | 2 |
| 8 | Adult | 6 | 0.8 | 3 | 2 |
| 9 | Apex | 6 | 0.85 | 4 | 2 |
| 10 | Apex | 6 | 0.92 | 5 | 3 |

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

| Habitat | Rule (both creatures, every fight there) | Favoured kingdoms (×3) | Land |
|---|---|---|---|
| Nest (Hatchling only) | none | — | a small, gentle land |
| Swamp | whatever makes Toxin makes 1 more | Cold-blood, Fungus | small prey everywhere |
| Hunting Grounds | whatever makes Blood makes 1 more | Beast, Plant | packs, and ground held by rivals |
| Storm Reef | whatever makes Charge makes 1 more | Sea, Machine | carcasses wash up near and far |
| Tar Pits | spills hurt twice as much | Machine, Bug | the tar keeps what sinks in it: carcasses everywhere |
| Boneyard | outer parts have 25 less part health | Beast, Cold-blood | elders, and carcasses to pick |
| Overgrowth | every socket is linked to every other | Plant, Bug | paths everywhere, and shelter to rest in |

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
- With the 30 built parts, 783 different hybrids are possible.

---

## 9. The day: the habitat map

### 9.1 Shape [BUILT]

A map is drawn fresh every day from the seed, the day, the life stage, the habitat and the
event, never from what the player owns. Your den is at the left; places stand at three
distances (Near, Further out, Far) and are joined by paths.

| Land | Places (near / further / far) | Path chance in a column | Leans towards |
|---|---|---|---|
| Nest | 2 / 3 / 2 | 0.3 | shelter ×2, rival's ground ×0 |
| Swamp | 3 / 3 / 3 | 0.3 | lone young prey ×4, lone grown prey ×2 |
| Hunting Grounds | 3 / 3 / 3 | 0.3 | pack of 2 young ×2.5, pack of 2 young + 1 grown ×2.5, rival's ground ×3 |
| Storm Reef | 3 / 3 / 3 | 0.3 | carcass ×2.5 |
| Tar Pits | 3 / 3 / 3 | 0.3 | carcass ×4 |
| Boneyard | 3 / 3 / 3 | 0.3 | elder ×4, carcass ×2 |
| Overgrowth | 3 / 3 / 3 | 0.85 | shelter ×3 |

How paths are laid: each place links to the nearest place in the next column and sometimes also
to the one beside it; no place is left unreachable; within a column, neighbouring places are
linked with the land's path chance. Every place is at most 3 steps from the den.

### 9.2 What is on it [BUILT]

Every map has **two lone young prey next to the den**, carrying different kinds of part (so a
Hatchling can always complete its body), and an **elder** and a **rival's ground** far out. Every
other place is drawn from this table, multiplied by the habitat's lean above (and by 4 for packs
on a Migration day):

| What | Near | Further out | Far |
|---|---|---|---|
| lone young prey | 3 | — | — |
| lone grown prey | — | 3 | 1 |
| pack of 2 young | 1.5 | 2.5 | — |
| pack of 2 young + 1 grown | — | — | 2.5 |
| elder | — | — | 1 |
| carcass | 1.5 | 1.5 | 1.5 |
| shelter | 1 | 1.5 | — |
| rival's ground | — | 0.5 | 1 |

At most, counting the sure ones: shelter: 2, rival's ground: 2, elder: 2.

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

| Kind | Health | Aim | Tries at a good layout | Stage | Parts | Growth |
|---|---|---|---|---|---|---|
| Young | ×0.7 | random part | 1 | one stage younger than you | body + 1 (Hatchling) or body + 2 | night's growth − 1 |
| Grown | ×1 | your most linked part | 3 | your stage | body + 2 (Hatchling, Juvenile) or body + 3 | night's growth |
| Elder | ×0.85 | your most linked part | 10 | your stage | every open socket; apex part at Apex | night's growth |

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

| Event | Weight | Chance | Effect |
|---|---|---|---|
| A calm day | 3 | 27% | nothing out of the ordinary |
| Storm | 1 | 9% | whatever makes Charge makes 1 more today, in every fight |
| Blood moon | 1 | 9% | whatever makes Blood makes 1 more today, in every fight |
| Toxic bloom | 1 | 9% | whatever makes Toxin makes 1 more today, in every fight |
| Migration | 1 | 9% | packs are on the move: many more of them on the map |
| Clear skies | 1 | 9% | you can see what every place holds |
| Moulting season | 1 | 9% | nursing costs 1 food today |
| Wandering trader | 1 | 9% | a trader at your den sells one of three parts for 2 food |
| Plenty | 1 | 9% | you keep 2 parts from every carcass today |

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

| Part | Kingdom | Socket | Stats | Part health | Ability (level 1) |
|---|---|---|---|---|---|
| **Wolf Head** | Beast | Head | +2 attack, +5% crit chance | 60 | Eats 1 Blood per attack: +8 damage |
| **Cobra Head** | Cold-blood | Head | +3 attack | 60 | Eats 1 Toxin per attack: puts 3 Toxin into the enemy's core |
| **Flytrap Head** | Plant | Head | +10 health, +3 attack | 70 | Eats 1 Toxin per attack: heals 5 |
| **Anglerfish Head** | Sea | Head | +25 health, +2 attack | 85 | Makes 1 Charge every second |
| **Lamprey Mouth** | Sea | Head | — | 60 | Makes 1 Blood, drains 1 Blood from the enemy when it hits |
| **Bear Body** | Beast | Body (core) | +40 health | — | Makes 1 Blood every second |
| **Toad Body** | Cold-blood | Body (core) | +55 health | — | Makes 1 Toxin every second |
| **Fungal Trunk** | Fungus | Body (core) | +40 health | — | Eats 1 Toxin every second: heals 5 |
| **Dynamo Core** | Machine | Body (core) | +50 health | — | Eats 1 Blood every second: makes 3 Charge |
| **Tiger Claws** | Beast | Front legs | +3 attack, +5% crit chance | 60 | Makes 1 Blood when it hits |
| **Gorilla Arms** | Beast | Front legs | +3 attack, -10% attack speed | 60 | Eats 2 Blood per attack: +18 damage |
| **Mantis Blades** | Bug | Front legs | +2 attack, +5% attack speed | 60 | Eats 1 Blood every second: +45% attack speed |
| **Morel Club** | Fungus | Front legs | +3 attack | 60 | Eats 1 Toxin per attack: +7 damage |
| **Pistol Shrimp Claw** | Sea | Front legs | +1 attack | 60 | Eats 2 Charge per attack: +6 damage that ignores armor, stuns for 0.4s |
| **Eagle Wings** | Beast | Back | +15% dodge, +10% attack speed | 60 | no ability |
| **Venom Sacs** | Cold-blood | Back | +30 health | 90 | Makes 2 Toxin every second |
| **Turtle Shell** | Cold-blood | Back | +15 health, +3 armor, every socket holds +2 | 75 | no ability |
| **Puffball Spores** | Fungus | Back | +15 health | 75 | Eats 1 Toxin every second: puts 3 Toxin into the enemy's core |
| **Tesla Spines** | Machine | Back | +15 health | 75 | Eats 1 Charge when attacked: attacker takes 8 damage |
| **Bloodroot Vines** | Plant | Back | +25 health | 85 | Makes 1 Blood every second |
| **Jellyfish Tendrils** | Sea | Back | +3 attack | 60 | Eats 1 Charge per attack: puts 3 Charge into the enemy's core |
| **Elephant Legs** | Beast | Hind legs | +45 health, +2 armor, -10% attack speed, every socket holds +3 | 105 | no ability |
| **Spider Legs** | Bug | Hind legs | +15% attack speed | 60 | Makes 1 Toxin when it hits |
| **Frog Legs** | Cold-blood | Hind legs | +15 health, +5% dodge | 75 | Eats 1 Blood when attacked: the hit does 40% less damage |
| **Piston Legs** | Machine | Hind legs | +15 health, +5% attack speed | 75 | Eats 1 Charge every second: +45% attack speed |
| **Root Legs** | Plant | Hind legs | +30 health, -5% attack speed | 90 | Eats 1 Charge every second: heals 6 |
| **Scorpion Tail** | Bug | Tail | +2 attack | 60 | Eats 2 Toxin per attack: +9 damage that ignores armor |
| **Crocodile Tail** | Cold-blood | Tail | +25 health, +2 armor | 85 | Eats 1 Blood when attacked: attacker takes 5 damage |
| **Lizard Tail** | Cold-blood | Tail | +20 health | 80 | Eats 1 Blood every second: heals 9 |
| **Eel Tail** | Sea | Tail | +30 health | 90 | Makes 2 Charge every second |

### 13.1 At level 2, level 3, as a gene, as the apex part

| Part | Level 2 | Level 3 | As a gene | As the apex part |
|---|---|---|---|---|
| Wolf Head | +3 attack, +8% crit chance; Eats 1 Blood per attack: +12 damage | +4 attack, +10% crit chance; Eats 1 Blood per attack: +16 damage | Eats 1 Blood every 2nd attack: +8 damage | ability fires twice |
| Cobra Head | +5 attack; Eats 1 Toxin per attack: puts 5 Toxin into the enemy's core | +6 attack; Eats 1 Toxin per attack: puts 6 Toxin into the enemy's core | Eats 1 Toxin every 2nd attack: puts 3 Toxin into the enemy's core | ability fires twice |
| Flytrap Head | +15 health, +5 attack; Eats 1 Toxin per attack: heals 8 | +20 health, +6 attack; Eats 1 Toxin per attack: heals 10 | Eats 1 Toxin per attack: heals 5 | ability fires twice |
| Anglerfish Head | +38 health, +3 attack; Makes 2 Charge every second | +50 health, +4 attack; Makes 2 Charge every second | Makes 1 Charge every 2 seconds | ability fires twice |
| Lamprey Mouth | Makes 2 Blood, drains 2 Blood from the enemy when it hits | Makes 2 Blood, drains 2 Blood from the enemy when it hits | Makes 1 Blood, drains 1 Blood from the enemy every 2nd hit | ability fires twice |
| Bear Body | +60 health; Makes 2 Blood every second | +80 health; Makes 2 Blood every second | Makes 1 Blood every 2 seconds | ability fires twice |
| Toad Body | +83 health; Makes 2 Toxin every second | +110 health; Makes 2 Toxin every second | Makes 1 Toxin every 2 seconds | ability fires twice |
| Fungal Trunk | +60 health; Eats 1 Toxin every second: heals 8 | +80 health; Eats 1 Toxin every second: heals 10 | Eats 1 Toxin every 2 seconds: heals 5 | ability fires twice |
| Dynamo Core | +75 health; Eats 1 Blood every second: makes 5 Charge | +100 health; Eats 1 Blood every second: makes 6 Charge | Eats 1 Blood every 2 seconds: makes 3 Charge | ability fires twice |
| Tiger Claws | +5 attack, +8% crit chance; Makes 2 Blood when it hits | +6 attack, +10% crit chance; Makes 2 Blood when it hits | Makes 1 Blood every 2nd hit | ability fires twice |
| Gorilla Arms | +5 attack, -10% attack speed; Eats 2 Blood per attack: +27 damage | +6 attack, -10% attack speed; Eats 2 Blood per attack: +36 damage | Eats 2 Blood every 2nd attack: +18 damage | ability fires twice |
| Mantis Blades | +3 attack, +8% attack speed; Eats 1 Blood every second: +68% attack speed | +4 attack, +10% attack speed; Eats 1 Blood every second: +90% attack speed | Eats 1 Blood every 2 seconds: +45% attack speed | ability fires twice |
| Morel Club | +5 attack; Eats 1 Toxin per attack: +11 damage | +6 attack; Eats 1 Toxin per attack: +14 damage | Eats 1 Toxin every 2nd attack: +7 damage | ability fires twice |
| Pistol Shrimp Claw | +2 attack; Eats 2 Charge per attack: +9 damage that ignores armor, stuns for 0.6s | +2 attack; Eats 2 Charge per attack: +12 damage that ignores armor, stuns for 0.8s | Eats 2 Charge every 2nd attack: +6 damage that ignores armor, stuns for 0.4s | ability fires twice |
| Eagle Wings | +23% dodge, +15% attack speed | +30% dodge, +20% attack speed | +8% dodge, +5% attack speed | nothing extra |
| Venom Sacs | +45 health; Makes 3 Toxin every second | +60 health; Makes 4 Toxin every second | Makes 2 Toxin every 2 seconds | ability fires twice |
| Turtle Shell | +23 health, +5 armor, every socket holds +3 | +30 health, +6 armor, every socket holds +4 | +8 health, +2 armor, every socket holds +1 | nothing extra |
| Puffball Spores | +23 health; Eats 1 Toxin every second: puts 5 Toxin into the enemy's core | +30 health; Eats 1 Toxin every second: puts 6 Toxin into the enemy's core | Eats 1 Toxin every 2 seconds: puts 3 Toxin into the enemy's core | ability fires twice |
| Tesla Spines | +23 health; Eats 1 Charge when attacked: attacker takes 12 damage | +30 health; Eats 1 Charge when attacked: attacker takes 16 damage | Eats 1 Charge every 2nd time attacked: attacker takes 8 damage | ability fires twice |
| Bloodroot Vines | +38 health; Makes 2 Blood every second | +50 health; Makes 2 Blood every second | Makes 1 Blood every second | ability fires twice |
| Jellyfish Tendrils | +5 attack; Eats 1 Charge per attack: puts 5 Charge into the enemy's core | +6 attack; Eats 1 Charge per attack: puts 6 Charge into the enemy's core | Eats 1 Charge every 2nd attack: puts 3 Charge into the enemy's core | ability fires twice |
| Elephant Legs | +68 health, +3 armor, -10% attack speed, every socket holds +5 | +90 health, +4 armor, -10% attack speed, every socket holds +6 | +23 health, +1 armor, -5% attack speed, every socket holds +2 | nothing extra |
| Spider Legs | +23% attack speed; Makes 2 Toxin when it hits | +30% attack speed; Makes 2 Toxin when it hits | Makes 1 Toxin every 2nd hit | ability fires twice |
| Frog Legs | +23 health, +8% dodge; Eats 1 Blood when attacked: the hit does 60% less damage | +30 health, +10% dodge; Eats 1 Blood when attacked: the hit does 80% less damage | Eats 1 Blood every 2nd time attacked: the hit does 40% less damage | ability fires twice |
| Piston Legs | +23 health, +8% attack speed; Eats 1 Charge every second: +68% attack speed | +30 health, +10% attack speed; Eats 1 Charge every second: +90% attack speed | Eats 1 Charge every 2 seconds: +45% attack speed | ability fires twice |
| Root Legs | +45 health, -5% attack speed; Eats 1 Charge every second: heals 9 | +60 health, -5% attack speed; Eats 1 Charge every second: heals 12 | Eats 1 Charge every second: heals 6 | ability fires twice |
| Scorpion Tail | +3 attack; Eats 2 Toxin per attack: +14 damage that ignores armor | +4 attack; Eats 2 Toxin per attack: +18 damage that ignores armor | Eats 2 Toxin every 2nd attack: +9 damage that ignores armor | ability fires twice |
| Crocodile Tail | +38 health, +3 armor; Eats 1 Blood when attacked: attacker takes 8 damage | +50 health, +4 armor; Eats 1 Blood when attacked: attacker takes 10 damage | Eats 1 Blood every 2nd time attacked: attacker takes 5 damage | ability fires twice |
| Lizard Tail | +30 health; Eats 1 Blood every second: heals 14 | +40 health; Eats 1 Blood every second: heals 18 | Eats 1 Blood every 2 seconds: heals 9 | ability fires twice |
| Eel Tail | +45 health; Makes 3 Charge every second | +60 health; Makes 4 Charge every second | Makes 2 Charge every 2 seconds | ability fires twice |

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

| Resource | Parts that make it | Parts that eat it |
|---|---|---|
| Blood | 10 | 12 |
| Toxin | 12 | 12 |
| Charge | 8 | 9 |

Charge comes only from Sea and Machine; Cold-blood and Machine make no Blood. That pull between
kingdoms is on purpose.

### 14.4 Every part

#### Beast

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
| ● | **Wolf Head** | Head | Common | atk +2, crit +5 | eats 1 Blood per attack: +8 damage | With no aim set, your hits go for the enemy part with the least part health left. | passive |
|  | **Rhino Head** | Head | Uncommon | atk +2, armour +2 | eats 1 Blood per attack: 5 damage that ignores armour | Your first hit of each fight deals triple damage. | triggered |
| ● | **Bear Body** | Body (core) | Common | health +40 | makes 1 Blood a second | Below half health it makes 2 Blood a second instead of 1. | passive |
|  | **Hyena Body** | Body (core) | Rare | health +45 | makes 1 Blood a second | Whenever any part is cut off, yours or the enemy's, it makes 3 Blood and heals you 10. | triggered |
| ● | **Tiger Claws** | Front legs | Common | atk +3, crit +5 | makes 1 Blood on each hit | Its critical hits wound the enemy part three times as hard. | triggered |
| ● | **Gorilla Arms** | Front legs | Uncommon | atk +3, speed -10% | eats 2 Blood per attack: +18 damage | Each fed hit slows the enemy's attacks by 5% for the rest of the fight (up to 25%). | triggered |
|  | **Cheetah Legs** | Hind legs | Common | speed +10% | — | +40% attack speed for the first 5 seconds of a fight, then -10%. | passive |
| ● | **Elephant Legs** | Hind legs | Rare | health +45, armour +2, speed -10% | — | Your other outer parts have 20 more part health, and stuns on you last half as long. | passive |
|  | **Skunk Tail** | Tail | Uncommon | health +15 | makes 1 Toxin a second | What spills from its socket goes into the enemy's core instead of hurting you. | passive |
|  | **Phoenix Plume** | Tail | Mythic | health +20 | eats 1 Blood a second: heals 3 | The first time you would die, you burn instead: back to 40% health, every part you lost grows back, the enemy takes 20 damage, and the plume burns away. | triggered |
|  | **Porcupine Quills** | Back | Common | health +20, armour +1 | — | Each enemy hit leaves a quill in the attacker: 1 damage a second per quill (up to 5). | triggered |
| ● | **Eagle Wings** | Back | Uncommon | dodge +15, speed +10% | — | Each time you dodge, your next hit is a critical hit. | triggered |

#### Cold-blood

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
| ● | **Cobra Head** | Head | Common | atk +3 | eats 1 Toxin per attack: puts 3 Toxin into the enemy's core | While the enemy's core is full of Toxin, your hits stun for 0.3 seconds. | passive |
|  | **Hydra Heads** | Head | Mythic | atk +3 | eats 1 Toxin per attack: +6 damage | Cut it off and two grow back: it returns in 2 seconds, not 4, with double part health, and its ability fires once more per attack each time (up to 3). | triggered |
| ● | **Toad Body** | Body (core) | Common | health +55 | makes 1 Toxin a second | Each time you are hit, 1 Toxin goes into the attacker's core. | triggered |
|  | **Python Body** | Body (core) | Rare | health +50 | eats 1 Blood a second | While fed, it squeezes: the enemy heals half as much, and the enemy part you aim at loses 3 part health a second. | passive |
|  | **Gecko Pads** | Front legs | Uncommon | speed +5%, dodge +5 | — | Once per fight, a part of yours that would be cut off holds on with 1 part health. | triggered |
|  | **Komodo Claws** | Front legs | Rare | atk +3 | makes 1 Toxin on each hit | An enemy part it wounds festers: 2 part health a second. A part lost to festering never grows back. | triggered |
| ● | **Frog Legs** | Hind legs | Common | health +15, dodge +5 | eats 1 Blood when hit: blocks 40% of the hit | After it blocks, your next attack comes 30% sooner. | triggered |
|  | **Chameleon Feet** | Hind legs | Uncommon | health +15 | — | It takes on the kingdom of the strongest part next to it, and has that kingdom's trait as well as its own. | passive |
| ● | **Lizard Tail** | Tail | Common | health +20 | eats 1 Blood a second: heals 9 | When a hit would cut off another part of yours, the tail drops instead. | triggered |
| ● | **Crocodile Tail** | Tail | Uncommon | health +25, armour +2 | eats 1 Toxin when hit: 5 damage back (today it eats Blood) | Each time it grows back, it lashes the enemy for 15. | triggered |
| ● | **Venom Sacs** | Back | Common | health +30 | makes 2 Toxin a second | What it cannot hold flows into the sockets next to it before anything spills. | passive |
| ● | **Turtle Shell** | Back | Uncommon | health +15, armour +3, holds +2 | — | While you are stunned, you take no damage. | passive |

#### Sea

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
| ● | **Anglerfish Head** | Head | Common | health +25, atk +2 | makes 1 Charge a second | Its lure draws the enemy's hits: while it is attached, they land on it. | passive |
| ● | **Lamprey Mouth** | Head | Uncommon | none | on each hit: makes 1 Blood and drains 1 Blood from the enemy | It drains 1 more for each enemy part below half part health. | passive |
|  | **Sea Cucumber Body** | Body (core) | Uncommon | health +45 | eats 1 Toxin a second: heals 4 | Once per fight, below 30% health, it throws out its guts: the enemy is stunned for 2 seconds, and all your stores empty. | triggered |
|  | **Whale Body** | Body (core) | Rare | health +70 | makes 2 Charge a second | Its socket holds 4 times as much. Every 5 seconds it spouts: you heal 2 for each Charge in it, and it empties. | triggered |
| ● | **Pistol Shrimp Claw** | Front legs | Uncommon | atk +1 | eats 2 Charge per attack: 6 damage through armour and a 0.4 s stun | While it has the enemy stunned, the enemy's makers stop too. | passive |
|  | **Kraken Arms** | Front legs | Mythic | atk +4 | eats 2 Charge per attack: +8 damage | Each hit wounds the aimed part and both parts next to it. A part it cuts off works for you for the rest of the fight. | triggered |
|  | **Mudskipper Fins** | Hind legs | Common | health +15, speed +5% | — | It counts as Cold-blood too: it has Regrowth as well as Bladder. | passive |
|  | **Starfish Arms** | Hind legs | Uncommon | health +20 | makes 1 Charge a second | When it is cut off, it becomes a gene for the rest of the fight. | triggered |
| ● | **Eel Tail** | Tail | Common | health +30 | makes 2 Charge a second | When it is cut off, everything stored in its socket hits the enemy for 3 damage a point. | triggered |
|  | **Thresher Tail** | Tail | Common | health +20, atk +2 | — | Every 4th attack is a tail slap that stuns for 0.6 seconds. | triggered |
| ● | **Jellyfish Tendrils** | Back | Common | atk +3 | eats 1 Charge per attack: puts 3 Charge into the enemy's core | Each second, the enemy loses 1 health for every Charge in its core. | passive |
|  | **Nautilus Shell** | Back | Rare | health +25, armour +1 | — | What your sockets cannot hold is kept in its chambers (up to 10) and put back when there is room. Nothing of yours spills until the shell is full. | passive |

#### Plant

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
| ● | **Flytrap Head** | Head | Common | health +10, atk +3 | eats 1 Toxin per attack: heals 5 | Each enemy part you cut off heals you 15. | triggered |
|  | **Sunflower Head** | Head | Uncommon | health +15 | makes 1 Blood a second | It makes 1 more Blood for each other Plant part you have. | passive |
|  | **Pitcher Body** | Body (core) | Common | health +45 | eats 1 Toxin a second: heals 4 | What the enemy spills falls into its socket. | triggered |
|  | **Baobab Trunk** | Body (core) | Rare | health +60, speed -10% | makes 1 Blood a second | +10 health for every level above 1 among your parts and genes, and all your genes run at full pace. | passive |
|  | **Bramble Arms** | Front legs | Uncommon | atk +2 | makes 1 Blood each time you are hit | The enemy part it wounds is tangled: it stops working for 1 second. | triggered |
|  | **Sundew Tendrils** | Front legs | Uncommon | atk +1 | eats 1 Blood per attack: +4 damage | Each hit takes 5 dodge from the enemy for the rest of the fight. | triggered |
| ● | **Root Legs** | Hind legs | Common | health +30, speed -5% | eats 1 Charge a second: heals 6 | Each second it is fed, your most wounded part gets 5 part health back. | passive |
|  | **Mandrake Roots** | Hind legs | Mythic | health +30 | eats 1 Blood a second: heals 5 | The first time it is cut off it screams (in your genome, it screams as the fight starts): the enemy is stunned for 3 seconds and every enemy part loses 25 part health. | triggered |
|  | **Bamboo Tail** | Tail | Common | health +20 | — | +2 attack for every 5 seconds the fight has lasted. | passive |
|  | **Catkin Tail** | Tail | Rare | health +15 | — | Makers in the two sockets next to it make 1 more of what they make. | passive |
|  | **Oak Bark** | Back | Common | health +20, armour +2 | — | Critical hits on you deal ordinary damage. | passive |
| ● | **Bloodroot Vines** | Back | Uncommon | health +25 | makes 1 Blood a second | It makes 1 Blood into each socket next to it instead of its own. | passive |

#### Machine

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
|  | **Grinder Jaws** | Head | Common | atk +2 | eats 1 Blood per attack: +5 damage | Each hit grinds 1 armour off the enemy for the rest of the fight. | triggered |
|  | **Targeting Lens** | Head | Rare | crit +10 | eats 1 Charge per attack: +6 damage | Hits on the part you aim at are critical twice as often and wound it 30% harder. | passive |
| ● | **Dynamo Core** | Body (core) | Common | health +50 | eats 1 Blood a second: makes 3 Charge | Charge its socket vents speeds you up 5% a point, until the next second. | triggered |
|  | **Golem Heart** | Body (core) | Mythic | health +75, speed -10% | — | Every part of yours counts as Machine too: none of your sockets ever spills. | passive |
|  | **Drill Arm** | Front legs | Common | atk +2 | eats 1 Charge per attack: 5 damage through armour | Each hit in a row on the same enemy part wounds it 20% more than the last. | passive |
|  | **Buzzsaw Arm** | Front legs | Uncommon | atk +1 | eats 1 Charge a second to keep spinning | While it spins, you attack twice as often but every hit deals half damage, so on-hit abilities fire twice as often. | passive |
| ● | **Piston Legs** | Hind legs | Common | health +15, speed +5% | eats 1 Charge a second: 45% faster that second | Fed 3 seconds in a row, its speed-up doubles. | passive |
|  | **Tank Treads** | Hind legs | Uncommon | health +30, armour +1, speed -5% | makes 1 Charge each time you are hit | +1 armour for each Machine part you have. | passive |
|  | **Battery Tail** | Tail | Common | health +15 | — | Every fight starts with its socket full of Charge. | passive |
|  | **Exhaust Pipe** | Tail | Uncommon | health +10 | — | Whatever any of your sockets vents is blown at the enemy: 1 damage a point. | triggered |
| ● | **Tesla Spines** | Back | Uncommon | health +15 | eats 1 Charge when hit: 8 damage back | The shock also wounds the attacker's part holding the most Charge, by 8. | triggered |
|  | **Solar Panels** | Back | Rare | health +15 | makes 1 Charge a second | It makes 1 more Charge for each of your sockets that is empty or cut off. | passive |

#### Fungus

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
|  | **Inkcap Head** | Head | Common | atk +2 | eats 1 Toxin per attack: +5 damage | When it is cut off, it melts into ink: the enemy's next 3 attacks miss. | triggered |
|  | **Cordyceps Crown** | Head | Rare | atk +1 | eats 1 Toxin per attack: puts 2 Toxin into the enemy's core | Each hit plants a spore in the part it wounds. At 3 spores that part stops working for good; it is not cut off, so it cannot grow back. | triggered |
| ● | **Fungal Trunk** | Body (core) | Common | health +40 | eats 1 Toxin a second: heals 5 | Each of your sockets whose part was cut off rots: 1 Toxin a second into it. | passive |
|  | **Lichen Body** | Body (core) | Uncommon | health +50 | makes 1 Toxin a second | You take no fatigue damage, and spills hurt you half as much. | passive |
| ● | **Morel Club** | Front legs | Common | atk +3 | eats 1 Toxin per attack: +7 damage | +1 damage for each Toxin still in reach after it eats (up to +8). | passive |
|  | **Slime Mold Arms** | Front legs | Uncommon | atk +1 | eats 1 of whatever you hold most of, each second: makes 2 Toxin | It eats from your fullest socket anywhere, whatever the resource. | passive |
|  | **Bootlace Legs** | Hind legs | Common | health +20, speed +5% | makes 1 Toxin a second | It lives underground: it cannot be aimed at, and hits aimed at it land elsewhere. | passive |
|  | **Earthstar Legs** | Hind legs | Uncommon | health +15 | makes 1 Toxin each time you are hit | +5 dodge for each of your parts that has been cut off. | passive |
|  | **Glowcap Tail** | Tail | Common | health +20 | — | Your attacks cannot be dodged. | passive |
|  | **Blue Mold Tail** | Tail | Uncommon | health +15 | makes Toxin from what the enemy puts in you | Each second it takes up to 2 of what the enemy put into your core and makes 1 Toxin from it. | passive |
| ● | **Puffball Spores** | Back | Rare | health +15 | eats 1 Toxin a second: puts 3 Toxin into the enemy's core | After 10 seconds of a fight its puffs are doubled. When it is cut off it bursts: 3 Toxin into every enemy socket. | triggered |
|  | **Fairy Ring Cap** | Back | Mythic | health +30 | — | The fight happens inside the ring: every socket of both creatures is linked to every other, and your Fungus parts fire twice. | passive |

#### Bug

|  | Part | Socket | Rarity | Stats | Job | Signature | Type |
|---|---|---|---|---|---|---|---|
|  | **Stag Beetle Mandibles** | Head | Common | atk +3 | — | +1 damage for each point of the enemy's armour. | passive |
|  | **Mosquito Proboscis** | Head | Uncommon | atk +1 | makes 1 Blood on each hit | Your hits heal you for a quarter of the damage they deal. | passive |
|  | **Locust Body** | Body (core) | Common | health +35 | makes 1 Toxin a second | +2% attack speed for every hit you have landed this fight (up to +40%). | passive |
|  | **Queen Abdomen** | Body (core) | Rare | health +45 | makes 1 Blood a second | Every 5 seconds a grub hatches into one of your empty or cut-off sockets: 25 part health, +2 attack, for the rest of the fight. | triggered |
| ● | **Mantis Blades** | Front legs | Common | atk +2, speed +5% | eats 1 Blood a second: 45% faster that second | While you are sped up, your hits wound the enemy part twice as hard. | passive |
|  | **Mole Cricket Claws** | Front legs | Common | atk +2, armour +1 | — | When you cut off an enemy part, whatever it held goes into your core. | triggered |
| ● | **Spider Legs** | Hind legs | Common | speed +15% | makes 1 Toxin on each hit | Enemy parts you cut off are wrapped in silk and never grow back. | passive |
|  | **Grasshopper Legs** | Hind legs | Uncommon | speed +10% | — | Speed-ups on you are 50% stronger. | passive |
| ● | **Scorpion Tail** | Tail | Uncommon | atk +2 | eats 2 Toxin per attack: 9 damage through armour | Double damage to an enemy below 25% health. | passive |
|  | **Bombardier Abdomen** | Tail | Rare | health +20 | makes 1 Toxin a second | When you take a critical hit or lose a part, it sprays: 6 Toxin into the attacker's core and a 1-second stun. | triggered |
|  | **Dragonfly Wings** | Back | Uncommon | dodge +10, speed +5% | — | Each time you dodge, you strike back at once with a free attack. | triggered |
|  | **Sun Scarab Carapace** | Back | Mythic | health +25, armour +2 | — | Shell covers every part of yours, whatever its kingdom. Every 8 seconds the sun rises: a shield of 15% of your health. | triggered |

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

| Tier | Used for | Shake (trauma 0..1) | Freeze (s) | Flash | Pop |
|---|---|---|---|---|---|
| small | a spill, a miss | 0.14 | 0 | no | 0.05 |
| hit | an ordinary hit | 0.22 | 0 | no | 0.09 |
| medium | a crit, a part growing back | 0.45 | 0.05 | yes | 0.14 |
| large | a part cut off, a creature dying | 0.85 | 0.12 | yes | 0.2 |

Shake is a "trauma" value that decays at 1.6 a second; the screen moves by trauma² up to 9 px
across, 6 px down and 2.2° of roll. A hit-freeze slows playback to 5% for at most 0.15 s, with
0.25 s between freezes. Flashes never exceed 3 a second (WCAG 2.3.1). The settings scale shake
down to nothing and replace flashes with a tint.

### 16.3 Sound [BUILT]

All sound is made by code (no audio files). Sounds: `hit` (0.16 s), `crit` (0.3 s), `miss` (0.18 s), `blood` (0.2 s), `toxin` (0.24 s), `charge` (0.2 s), `reflect` (0.14 s), `sever` (0.5 s), `regrow` (0.4 s), `start` (0.5 s), `win` (1.2 s), `lose` (1.3 s), `click` (0.05 s), `pick` (0.2 s), `grow` (0.3 s), `splice` (0.5 s), `deny` (0.14 s). A quiet procedural music bed at
96 BPM, at most 4 copies of one sound at once; a repeat is varied by up to a semitone and 2 dB so it never sounds identical. Four
buses (master, music, effects, interface) with these defaults: `{ master: 80, music: 65, sfx: 80, ui: 60, shake: calm ? 0 : 100, lessFlash: calm, text: 100, seenRules: false }`. Sounds pan to the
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

| Name | Value | Meaning | Where |
|---|---|---|---|
| `BASE` | `{ hp: 100, atk: 10, crit: 5, cap: 6 }` | base stats of every creature before parts | game.js |
| `SPILL_DMG` | `3` | damage per point that spills | game.js |
| `LIMB_HP` | `60` | part health of an outer part, before the part's own health | game.js |
| `REND` | `0.2` | Beast: extra wound per Beast part | game.js |
| `REGROW` | `4` | Cold-blood: seconds until a cut-off part grows back | game.js |
| `BLADDER` | `2` | Sea: socket holds this many times as much | game.js |
| `SHELL` | `0.7` | Bug: share of a wound that gets through | game.js |
| `GROW_AT` | `0.6` | share of the time a part must be fed to grow | game.js |
| `LEVEL_AT` | `[2, 5]` | growth for level 2 and level 3 | game.js |
| `LEVEL_MULT` | `[1, 1, 1.5, 2]` | multiplier at level 0, 1, 2, 3 | game.js |
| `HIDE` | `25` | Thick Hide: extra part health | game.js |
| `DEEP` | `3` | Deep Sockets: extra store per socket | game.js |
| `YOLK` | `2` | Yolk: start of fight, each resource in the core | game.js |
| `FAVOUR` | `3` | how much likelier a favoured kingdom's part is | game.js |
| `DT` | `0.05` | fight tick, seconds | game.js |
| `FATIGUE_AT` | `25` | seconds before fatigue starts | game.js |
| `MAX_TIME` | `60` | longest fight, seconds | game.js |
| `RIVAL_SETS` | `4` | part sets tried for each arranged rival | game.js |
| `MOVES` | `4` | moves a day | game.js |
| `SURPRISE` | `0.06` | chance a drawn map place is a surprise | game.js |
| `SAVE_VERSION` | `4` | save format version | game.js |
| `START_LIVES` | `3` | lives at the start of a run | index.html |
| `START_FOOD` | `4` | food at the start of a run | index.html |
| `DAY_FOOD` | `1` | food every night | index.html |
| `FED_CAP` | `3` | most food for parts fed well | index.html |
| `CUT_CAP` | `3` | most food for enemy parts cut off | index.html |
| `COST` | `{ splice: 3, nurse: 2, mend: 2, remains: 1 }` | den prices in food | index.html |
| `ELDER_GROWTH` | `2` | growth on a part cut from an elder, won from a rival's ground, or from a golden carcass | index.html |
| `PRIZE_FOOD` | `3` | food for beating a rival's ground that holds nothing new | index.html |
| `GHOST_CHANCE` | `0.5` | chance a night's rival is one of your own saved builds (random seeds only) | index.html |
| `GHOSTS_PER_RANK` | `12` | saved builds kept per night | index.html |
| `DECAY` | `1.6` | screen shake: trauma lost per second | feel.js |
| `MAX_STOP` | `0.15` | longest hit-freeze, seconds | feel.js |
| `REST` | `0.25` | pause between freezes, seconds | feel.js |
| `SLOW` | `0.05` | playback speed during a freeze | feel.js |
| `FLASHES_PER_SECOND` | `3` | most flashes in any second | feel.js |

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
