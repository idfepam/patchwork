# Prototype brief: Patchwork Beasts

Written 2026-12-11. The prototype has grown fourteen layers and none has a verdict yet. This page
is where the verdicts go.

```text
QUESTION:   Is choosing which part each socket wears, so that the parts feed each other, fun enough
            that a new player wants a second run?
CORE VERB:  Choose the part for a socket. (Until 2026-12-11: put any part in any socket.)
THROWAWAY:  yes. A keep means a rewrite in a real engine, not shipping this page.
TIMEBOX:    one playtest session of about 30 minutes per tester, no explaining.
KEEP IF:    without being told, the tester swaps a part to fix its feeding within the first
            two days of a run, and starts a second run unasked.
KILL IF:    the tester only places parts by their numbers and never looks at what feeds what,
            or needs the rules text read to them to make a first choice.
RESULT:     (none yet)
```

The full game design document, with every rule and number taken from the code, is
`design/GDD.md` (rebuild with `node design/gdd/build.js`).

## One line per layer

Fill in keep, kill or retune after watching someone play. "Bot" is what automated play showed;
it says nothing about fun.

| Layer | What to watch for | Bot | Verdict |
|-------|-------------------|-----|---------|
| Feeding (Blood, Toxin, Charge) | do they rearrange to stop a spill? | works | |
| Six sockets and links | do they read the links, or guess? | works | |
| Severing and aim | do they ever change the aim? | works | |
| Life stages and apex | do they notice new sockets opening? | works | |
| Genes | do they ever absorb a part? | works | |
| Kingdom traits | do they build around one? | works | |
| Growth by use, nursing | do they nurse on purpose? | nurse used about 5 times a run | |
| Eggs, quirks, habitats | does the egg change how they play? | works | |
| Splicing | do they find it, and is the hybrid worth it? | about 5 times a run | |
| Day with a food budget | is there a real choice each day? | 3 to 5 food unspent a day | |
| Hunts on a trail of three depths (replaced by the map; the trail is in `v14-fit`) | — | about 20 hunts a run, 22 parts brought home | |
| The day's map: places joined by paths, 4 moves a day for everyone, what a place holds is seen only from next to it | do they plan a route, or take the nearest thing? do they ever walk back? do they go for the elder or the rival's ground, or avoid them? do they stop early because of a wound? | about 20 moves a run (of 40): 8 lone prey, 3 packs, 2 elders, 5 carcasses, 0.5 shelters, 1.5 rivals' grounds; 20 parts brought home; beaten on the map 2 to 3 times a run | owner, 2026-12-11: asked for "a map based on habitat to explore", mixed with players |
| Equal nights: ten days and ten nights, every night moves on, won or lost; three lost nights end the run | does a lost night feel fair now that it cannot be retried? do they care about nights won, or only about lasting? | see the numbers below | owner, 2026-12-11: "so players battle equally" |
| Random days (2026-12-12): the mix of places is drawn each day (two lone prey near and an elder and a rival's ground far are always there), the habitat only leans it; one event a day (calm, storm, blood moon, toxic bloom, migration, clear skies, moulting season, wandering trader, plenty); rare surprises (wandering elder near the den, golden carcass) | do days feel different from each other? do they plan around the event, or ignore it? is a surprise exciting or just noise? | 85 different place mixes in 300 Storm Reef days; about 27 surprises per 100 maps; per run about 0.8 golden carcasses and 1 trader visit | owner, 2026-12-12: "the day options should be randomized as well, no? mobs too etc. so its a true rogue like" |
| Parts fit only where they grow (limbs on either pair of legs) | do they miss moving parts around? do they use splicing or the genome for a part with no socket? | no part out of place in 1,058 bot clicks | owner, 2026-12-11: "elephant legs in the head doesn't make any sense"; limited at the owner's word |
| Seeds, daily run | do they share or replay a seed? | new | |

## Known open numbers

- With the map and equal nights (30 runs each, final rules): a bot that scouts tonight's rival
  wins 8.5 of 10 nights and lasts all ten in 26 runs; one that does not wins 7.2 and lasts in
  17. The second bot's losses bunch at nights 6, 9 and 10. Against real players the average would be 5 of 10 by definition;
  the stand-in rivals are easier than that and have not been retuned.
- With random days (30 runs each): scouting bot 9.3 nights won, 28 of 30 last all ten; the
  other 7.6 and 18. Without the daily event but with the random mix: 9.1 and 7.6. So the
  random mix and surprises made runs a little easier (before: 8.5 and 7.2) and events barely
  change the result. Not retuned.
- A creature that never leaves the den wins 0.3 nights of 10. The map is the only source of
  parts, and everyone has the same 4 moves a day, so there is nothing to grind.
- The bot uses about half its moves: it stops when nothing next to it is new to it. Whether a
  person feels 4 moves as tight has not been tested.
- A rival's ground pays one of its parts, body included, already grown (or 3 food when it has
  nothing new). Bots challenge about 2 a run and win nearly all of those, because they only go
  when they expect to win. It barely changes the result: never challenging gives 8.7 and 7.1
  nights won instead of 8.5 and 7.2. So it is safe to skip, which may be wrong for a place
  that is meant to be the day's risk.
- Food: travelling is free, so a night now earns 1 (not 4) plus the same bonuses, and a run
  starts with 4 (not 7). The bot still ends its days holding about 9 food; it nurses only when
  a level is one step away, so a person may well spend more.
- "Other players" are stood in for: tonight's rival and the holder of a rival's ground are
  generated builds, or one of your own saved builds of the same night. Nothing is online.
- The first rival was weakened (it is drawn from the weakest fifth of its pool) because the
  scouting bot lost the first fight in 8 runs of 30.
- Losing on the map costs only the wound and the rest of the day's travel, and you still keep
  what you cut off. Whether walking into an elder on purpose is a good trick has not been tested.
- In the page: a click-through bot played 6 full runs (495 clicks, 82 fights on the map, 48
  nights, every kind of place, all four life stages, 37 save-and-reload comparisons) with no
  error and no difference after a reload.

## Decided 2026-12-11: a part fits only where it grows

A head on the head, a tail on the tail, a back part on the back, a body in the core; limbs fit
the front or the hind legs. Wild creatures, rivals and saved builds all obey it; an old save is
refitted when it is opened (a part with no socket of its own goes to the reserve).

What it cost, measured before the change on 300 random sets of five parts: the best layout
needed a part out of its own socket in 45% of sets (in 21% a front and hind swap was enough) and
beat the same parts in their own sockets in 58% of fights.

What still moves an ability to another socket: a splice (the body of one part, the ability of
the other) and the genome (a part with no free socket can be absorbed).

The version with free placement is in `v13-hunts`.

## Content size: researched 2026-12-11, not decided

The owner said 30 parts is far too few, that the theme is open (real and mythical creatures),
that every part must differ from every other in what it does and what it combines with (a
passive rule counts), and asked how much content comparable games have.

| Game | Main list | Source |
|------|-----------|--------|
| Super Auto Pets | about 60 pets and 16 foods in one pack; newer packs add 57 to 84 pets | community wiki, one weak source for the 60 |
| Teamfight Tactics (Set 9) | 60 champions, 28 traits | Mobalytics |
| Everything is Crab | 125+ abilities | Steam page |
| Balatro | 150 jokers, 105 of them from the first run | games.gg, PC Gamer |
| Backpack Battles | 161 items in the demo, 344 by the end of early access, 439 at 1.0 | developer's patch notes |
| Hearthstone Battlegrounds | 259 minions in tiers 1 to 6 | Hearthstone wiki |
| The Bazaar | over 100 items in each hero's pool | Mobalytics, April 2025 |
| Mewgenics | 1,000+ abilities (75 a class), 900+ items | Steam page |
| This prototype | 30 parts, 7 kingdoms, 6 quirks, 6 habitats | `game.js` |

Ours by socket: 5 heads, 4 bodies, 10 limbs, 4 tails, 7 backs. By kingdom: Beast 6, Cold-blood
7, Sea 5, and 3 each for Plant, Machine, Fungus and Bug. Four kingdoms cannot fill a whole
creature (Machine has no head or tail; Bug has no head, body or back). 15 rule patterns are
shared by the 30 parts.

Recommended, not decided: a first full set of 84 parts, 12 for each of the 7 kingdoms (2 heads,
2 bodies, 4 limbs, 2 tails, 2 backs; 5 common, 4 uncommon, 2 rare, 1 mythic, where mythic is
that kingdom's mythical creature). That gives 14 choices for each kind of socket. Built in waves
of about 30 with a bot check after each. About 150 for a launch, by adding kingdoms. A run
should use 4 or 5 kingdoms so the parts in play stay near 50 to 60. The art is the limit: the
sheet has 126 pictures for 30 parts, so 84 parts is about 350.

The owner asked for the 84 to be drafted ("Yes, draft 84"); the draft is in `PARTS-84.md`,
awaiting their review.

## What was polished before a verdict, and why that is a risk

Sound, screen shake, settings and saving were added on 2026-12-11 at the owner's request. The
rule this brief follows says polish can make a flat mechanic look finished. So judge the
question above with the sound off at least once.
