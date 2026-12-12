# Draft: 84 parts

Written 2026-12-11 for review. **Nothing here is in the game.** Numbers are first guesses for the
bots to tune; names can change. The 30 parts in the game today are all kept (marked ●), with a
signature added; one job changes (Crocodile Tail eats Toxin instead of Blood).

## The rules every part follows

- **A job and one signature.** The job is plain feeding (makes or eats Blood, Toxin or Charge),
  so what feeds what stays readable. The signature is one rule no other part has. A passive rule
  counts. 47 signatures are passive, 37 fire on something.
- **No signature repeats.** Some share a trigger (four parts do something when an enemy part is
  cut off) but never the same effect. A script checks this.
- **Rarity buys more per socket, when built around.** Uncommon about 15% stronger than common,
  rare about 30%, both only when the part's condition is met. A part's level still counts for
  more than its rarity: a fully grown common part beats a fresh rare one.
- **Mythic bends a rule of the game.** One per kingdom, the kingdom's mythical creature, found
  only on elders and rival-held ground.
- **Every signature is built from shared keywords** (cut off, dodge, stun, spill, aim, and so on),
  each written once in the engine and reused, as the card-game skill advises. Unique parts, not
  unique code.

## The seven kingdoms

| Kingdom | Trait (today) | Feeds on | What its parts do |
|---|---|---|---|
| Beast | Rend: your hits wound enemy parts harder for each Beast part | Blood | The hunt: critical hits, heavy wounds, cutting parts off and feeding on what is cut. |
| Cold-blood | Regrowth: grows back 4 s after it is cut off | Toxin, and Blood from others | Losing parts on purpose: tails that drop, heads that grow back stronger, venom. |
| Sea | Bladder: its socket holds twice as much | Charge | Store up and let go: big stores, stuns, discharges. |
| Plant | Seed: as a gene it runs at full pace | Blood | Grow and spread: feeding neighbours, levels and genes, slow ramps. |
| Machine | Vents: its socket never spills | Charge, made from Blood | Run hot: waste is free and overflow is power; precise hits. |
| Fungus | Mycelium: linked to every socket | Toxin | Feed on decay: rot from lost parts, spores, parts that stop working. |
| Bug | Shell: wounds to it are cut to 70% | Toxin, and speed | Many small hits: speed that builds, armour that cracks, empty sockets filled. |

Each kingdom has 2 heads, 2 bodies, 2 front legs, 2 hind legs, 2 tails and 2 backs, so every
kingdom can build a whole creature alone; and 5 common, 4 uncommon, 2 rare, 1 mythic. Limbs fit
either pair of legs, as today.

## Beast

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
| ● | **Wolf Head** | Head | Common | atk +2, crit +5 | eats 1 Blood per attack: +8 damage | With no aim set, your hits go for the enemy part with the least part health left. |
|  | **Rhino Head** | Head | Uncommon | atk +2, armour +2 | eats 1 Blood per attack: 5 damage that ignores armour | Your first hit of each fight deals triple damage. |
| ● | **Bear Body** | Body | Common | health +40 | makes 1 Blood a second | Below half health it makes 2 Blood a second instead of 1. |
|  | **Hyena Body** | Body | Rare | health +45 | makes 1 Blood a second | Whenever any part is cut off, yours or the enemy's, it makes 3 Blood and heals you 10. |
| ● | **Tiger Claws** | Front legs | Common | atk +3, crit +5 | makes 1 Blood on each hit | Its critical hits wound the enemy part three times as hard. |
| ● | **Gorilla Arms** | Front legs | Uncommon | atk +3, speed -10% | eats 2 Blood per attack: +18 damage | Each fed hit slows the enemy's attacks by 5% for the rest of the fight (up to 25%). |
|  | **Cheetah Legs** | Hind legs | Common | speed +10% | — | +40% attack speed for the first 5 seconds of a fight, then -10%. |
| ● | **Elephant Legs** | Hind legs | Rare | health +45, armour +2, speed -10% | — | Your other outer parts have 20 more part health, and stuns on you last half as long. |
|  | **Skunk Tail** | Tail | Uncommon | health +15 | makes 1 Toxin a second | What spills from its socket goes into the enemy's core instead of hurting you. |
|  | **Phoenix Plume** | Tail | Mythic | health +20 | eats 1 Blood a second: heals 3 | The first time you would die, you burn instead: back to 40% health, every part you lost grows back, the enemy takes 20 damage, and the plume burns away. |
|  | **Porcupine Quills** | Back | Common | health +20, armour +1 | — | Each enemy hit leaves a quill in the attacker: 1 damage a second per quill (up to 5). |
| ● | **Eagle Wings** | Back | Uncommon | dodge +15, speed +10% | — | Each time you dodge, your next hit is a critical hit. |

## Cold-blood

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
| ● | **Cobra Head** | Head | Common | atk +3 | eats 1 Toxin per attack: puts 3 Toxin into the enemy's core | While the enemy's core is full of Toxin, your hits stun for 0.3 seconds. |
|  | **Hydra Heads** | Head | Mythic | atk +3 | eats 1 Toxin per attack: +6 damage | Cut it off and two grow back: it returns in 2 seconds, not 4, with double part health, and its ability fires once more per attack each time (up to 3). |
| ● | **Toad Body** | Body | Common | health +55 | makes 1 Toxin a second | Each time you are hit, 1 Toxin goes into the attacker's core. |
|  | **Python Body** | Body | Rare | health +50 | eats 1 Blood a second | While fed, it squeezes: the enemy heals half as much, and the enemy part you aim at loses 3 part health a second. |
|  | **Gecko Pads** | Front legs | Uncommon | speed +5%, dodge +5 | — | Once per fight, a part of yours that would be cut off holds on with 1 part health. |
|  | **Komodo Claws** | Front legs | Rare | atk +3 | makes 1 Toxin on each hit | An enemy part it wounds festers: 2 part health a second. A part lost to festering never grows back. |
| ● | **Frog Legs** | Hind legs | Common | health +15, dodge +5 | eats 1 Blood when hit: blocks 40% of the hit | After it blocks, your next attack comes 30% sooner. |
|  | **Chameleon Feet** | Hind legs | Uncommon | health +15 | — | It takes on the kingdom of the strongest part next to it, and has that kingdom's trait as well as its own. |
| ● | **Lizard Tail** | Tail | Common | health +20 | eats 1 Blood a second: heals 9 | When a hit would cut off another part of yours, the tail drops instead. |
| ● | **Crocodile Tail** | Tail | Uncommon | health +25, armour +2 | eats 1 Toxin when hit: 5 damage back (today it eats Blood) | Each time it grows back, it lashes the enemy for 15. |
| ● | **Venom Sacs** | Back | Common | health +30 | makes 2 Toxin a second | What it cannot hold flows into the sockets next to it before anything spills. |
| ● | **Turtle Shell** | Back | Uncommon | health +15, armour +3, holds +2 | — | While you are stunned, you take no damage. |

## Sea

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
| ● | **Anglerfish Head** | Head | Common | health +25, atk +2 | makes 1 Charge a second | Its lure draws the enemy's hits: while it is attached, they land on it. |
| ● | **Lamprey Mouth** | Head | Uncommon | none | on each hit: makes 1 Blood and drains 1 Blood from the enemy | It drains 1 more for each enemy part below half part health. |
|  | **Sea Cucumber Body** | Body | Uncommon | health +45 | eats 1 Toxin a second: heals 4 | Once per fight, below 30% health, it throws out its guts: the enemy is stunned for 2 seconds, and all your stores empty. |
|  | **Whale Body** | Body | Rare | health +70 | makes 2 Charge a second | Its socket holds 4 times as much. Every 5 seconds it spouts: you heal 2 for each Charge in it, and it empties. |
| ● | **Pistol Shrimp Claw** | Front legs | Uncommon | atk +1 | eats 2 Charge per attack: 6 damage through armour and a 0.4 s stun | While it has the enemy stunned, the enemy's makers stop too. |
|  | **Kraken Arms** | Front legs | Mythic | atk +4 | eats 2 Charge per attack: +8 damage | Each hit wounds the aimed part and both parts next to it. A part it cuts off works for you for the rest of the fight. |
|  | **Mudskipper Fins** | Hind legs | Common | health +15, speed +5% | — | It counts as Cold-blood too: it has Regrowth as well as Bladder. |
|  | **Starfish Arms** | Hind legs | Uncommon | health +20 | makes 1 Charge a second | When it is cut off, it becomes a gene for the rest of the fight. |
| ● | **Eel Tail** | Tail | Common | health +30 | makes 2 Charge a second | When it is cut off, everything stored in its socket hits the enemy for 3 damage a point. |
|  | **Thresher Tail** | Tail | Common | health +20, atk +2 | — | Every 4th attack is a tail slap that stuns for 0.6 seconds. |
| ● | **Jellyfish Tendrils** | Back | Common | atk +3 | eats 1 Charge per attack: puts 3 Charge into the enemy's core | Each second, the enemy loses 1 health for every Charge in its core. |
|  | **Nautilus Shell** | Back | Rare | health +25, armour +1 | — | What your sockets cannot hold is kept in its chambers (up to 10) and put back when there is room. Nothing of yours spills until the shell is full. |

## Plant

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
| ● | **Flytrap Head** | Head | Common | health +10, atk +3 | eats 1 Toxin per attack: heals 5 | Each enemy part you cut off heals you 15. |
|  | **Sunflower Head** | Head | Uncommon | health +15 | makes 1 Blood a second | It makes 1 more Blood for each other Plant part you have. |
|  | **Pitcher Body** | Body | Common | health +45 | eats 1 Toxin a second: heals 4 | What the enemy spills falls into its socket. |
|  | **Baobab Trunk** | Body | Rare | health +60, speed -10% | makes 1 Blood a second | +10 health for every level above 1 among your parts and genes, and all your genes run at full pace. |
|  | **Bramble Arms** | Front legs | Uncommon | atk +2 | makes 1 Blood each time you are hit | The enemy part it wounds is tangled: it stops working for 1 second. |
|  | **Sundew Tendrils** | Front legs | Uncommon | atk +1 | eats 1 Blood per attack: +4 damage | Each hit takes 5 dodge from the enemy for the rest of the fight. |
| ● | **Root Legs** | Hind legs | Common | health +30, speed -5% | eats 1 Charge a second: heals 6 | Each second it is fed, your most wounded part gets 5 part health back. |
|  | **Mandrake Roots** | Hind legs | Mythic | health +30 | eats 1 Blood a second: heals 5 | The first time it is cut off it screams (in your genome, it screams as the fight starts): the enemy is stunned for 3 seconds and every enemy part loses 25 part health. |
|  | **Bamboo Tail** | Tail | Common | health +20 | — | +2 attack for every 5 seconds the fight has lasted. |
|  | **Catkin Tail** | Tail | Rare | health +15 | — | Makers in the two sockets next to it make 1 more of what they make. |
|  | **Oak Bark** | Back | Common | health +20, armour +2 | — | Critical hits on you deal ordinary damage. |
| ● | **Bloodroot Vines** | Back | Uncommon | health +25 | makes 1 Blood a second | It makes 1 Blood into each socket next to it instead of its own. |

## Machine

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
|  | **Grinder Jaws** | Head | Common | atk +2 | eats 1 Blood per attack: +5 damage | Each hit grinds 1 armour off the enemy for the rest of the fight. |
|  | **Targeting Lens** | Head | Rare | crit +10 | eats 1 Charge per attack: +6 damage | Hits on the part you aim at are critical twice as often and wound it 30% harder. |
| ● | **Dynamo Core** | Body | Common | health +50 | eats 1 Blood a second: makes 3 Charge | Charge its socket vents speeds you up 5% a point, until the next second. |
|  | **Golem Heart** | Body | Mythic | health +75, speed -10% | — | Every part of yours counts as Machine too: none of your sockets ever spills. |
|  | **Drill Arm** | Front legs | Common | atk +2 | eats 1 Charge per attack: 5 damage through armour | Each hit in a row on the same enemy part wounds it 20% more than the last. |
|  | **Buzzsaw Arm** | Front legs | Uncommon | atk +1 | eats 1 Charge a second to keep spinning | While it spins, you attack twice as often but every hit deals half damage, so on-hit abilities fire twice as often. |
| ● | **Piston Legs** | Hind legs | Common | health +15, speed +5% | eats 1 Charge a second: 45% faster that second | Fed 3 seconds in a row, its speed-up doubles. |
|  | **Tank Treads** | Hind legs | Uncommon | health +30, armour +1, speed -5% | makes 1 Charge each time you are hit | +1 armour for each Machine part you have. |
|  | **Battery Tail** | Tail | Common | health +15 | — | Every fight starts with its socket full of Charge. |
|  | **Exhaust Pipe** | Tail | Uncommon | health +10 | — | Whatever any of your sockets vents is blown at the enemy: 1 damage a point. |
| ● | **Tesla Spines** | Back | Uncommon | health +15 | eats 1 Charge when hit: 8 damage back | The shock also wounds the attacker's part holding the most Charge, by 8. |
|  | **Solar Panels** | Back | Rare | health +15 | makes 1 Charge a second | It makes 1 more Charge for each of your sockets that is empty or cut off. |

## Fungus

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
|  | **Inkcap Head** | Head | Common | atk +2 | eats 1 Toxin per attack: +5 damage | When it is cut off, it melts into ink: the enemy's next 3 attacks miss. |
|  | **Cordyceps Crown** | Head | Rare | atk +1 | eats 1 Toxin per attack: puts 2 Toxin into the enemy's core | Each hit plants a spore in the part it wounds. At 3 spores that part stops working for good; it is not cut off, so it cannot grow back. |
| ● | **Fungal Trunk** | Body | Common | health +40 | eats 1 Toxin a second: heals 5 | Each of your sockets whose part was cut off rots: 1 Toxin a second into it. |
|  | **Lichen Body** | Body | Uncommon | health +50 | makes 1 Toxin a second | You take no fatigue damage, and spills hurt you half as much. |
| ● | **Morel Club** | Front legs | Common | atk +3 | eats 1 Toxin per attack: +7 damage | +1 damage for each Toxin still in reach after it eats (up to +8). |
|  | **Slime Mold Arms** | Front legs | Uncommon | atk +1 | eats 1 of whatever you hold most of, each second: makes 2 Toxin | It eats from your fullest socket anywhere, whatever the resource. |
|  | **Bootlace Legs** | Hind legs | Common | health +20, speed +5% | makes 1 Toxin a second | It lives underground: it cannot be aimed at, and hits aimed at it land elsewhere. |
|  | **Earthstar Legs** | Hind legs | Uncommon | health +15 | makes 1 Toxin each time you are hit | +5 dodge for each of your parts that has been cut off. |
|  | **Glowcap Tail** | Tail | Common | health +20 | — | Your attacks cannot be dodged. |
|  | **Blue Mold Tail** | Tail | Uncommon | health +15 | makes Toxin from what the enemy puts in you | Each second it takes up to 2 of what the enemy put into your core and makes 1 Toxin from it. |
| ● | **Puffball Spores** | Back | Rare | health +15 | eats 1 Toxin a second: puts 3 Toxin into the enemy's core | After 10 seconds of a fight its puffs are doubled. When it is cut off it bursts: 3 Toxin into every enemy socket. |
|  | **Fairy Ring Cap** | Back | Mythic | health +30 | — | The fight happens inside the ring: every socket of both creatures is linked to every other, and your Fungus parts fire twice. |

## Bug

| | Part | Socket | Rarity | Stats | Job | Signature |
|---|---|---|---|---|---|---|
|  | **Stag Beetle Mandibles** | Head | Common | atk +3 | — | +1 damage for each point of the enemy's armour. |
|  | **Mosquito Proboscis** | Head | Uncommon | atk +1 | makes 1 Blood on each hit | Your hits heal you for a quarter of the damage they deal. |
|  | **Locust Body** | Body | Common | health +35 | makes 1 Toxin a second | +2% attack speed for every hit you have landed this fight (up to +40%). |
|  | **Queen Abdomen** | Body | Rare | health +45 | makes 1 Blood a second | Every 5 seconds a grub hatches into one of your empty or cut-off sockets: 25 part health, +2 attack, for the rest of the fight. |
| ● | **Mantis Blades** | Front legs | Common | atk +2, speed +5% | eats 1 Blood a second: 45% faster that second | While you are sped up, your hits wound the enemy part twice as hard. |
|  | **Mole Cricket Claws** | Front legs | Common | atk +2, armour +1 | — | When you cut off an enemy part, whatever it held goes into your core. |
| ● | **Spider Legs** | Hind legs | Common | speed +15% | makes 1 Toxin on each hit | Enemy parts you cut off are wrapped in silk and never grow back. |
|  | **Grasshopper Legs** | Hind legs | Uncommon | speed +10% | — | Speed-ups on you are 50% stronger. |
| ● | **Scorpion Tail** | Tail | Uncommon | atk +2 | eats 2 Toxin per attack: 9 damage through armour | Double damage to an enemy below 25% health. |
|  | **Bombardier Abdomen** | Tail | Rare | health +20 | makes 1 Toxin a second | When you take a critical hit or lose a part, it sprays: 6 Toxin into the attacker's core and a 1-second stun. |
|  | **Dragonfly Wings** | Back | Uncommon | dodge +10, speed +5% | — | Each time you dodge, you strike back at once with a free attack. |
|  | **Sun Scarab Carapace** | Back | Mythic | health +25, armour +2 | — | Shell covers every part of yours, whatever its kingdom. Every 8 seconds the sun rises: a shield of 15% of your health. |

## What the script checked

- 84 parts, 12 per kingdom, 2 of each socket per kingdom, 5 / 4 / 2 / 1 by rarity per kingdom
  (35 common, 28 uncommon, 14 rare, 7 mythic). All 30 of today's parts are in. 54 are new.
- No two signatures are the same. 19 triggers are shared by more than one part, each with a
  different effect; the most shared:
  - aim: Wolf Head (go for the weakest part), Anglerfish Head (draws enemy hits), Targeting Lens (crits and wounds the aimed part), Bootlace Legs (cannot be aimed at)
  - enemy part cut off: Kraken Arms (its ability works for you), Flytrap Head (heal), Mole Cricket Claws (take what it held), Spider Legs (no regrowth)
  - own part cut off: Starfish Arms (becomes a gene), Eel Tail (stored Charge discharges), Mandrake Roots (scream), Inkcap Head (enemy misses 3)
  - own spill: Skunk Tail (into enemy core), Venom Sacs (into neighbours first), Nautilus Shell (stored for later)
  - hurt: Porcupine Quills (quills: damage over time on attacker), Toad Body (Toxin into attacker), Tesla Spines (wound the charged part)
- Feeding, as parts that make / eat each resource: Blood 10 / 12, Toxin 12 / 12,
  Charge 8 / 9. Charge comes only from Sea and Machine, so Plant's Root Legs and
  anyone else who eats Charge has to borrow a kingdom. Cold-blood makes no Blood and Machine
  makes none either; both lean on Beast, Plant or Bug for it. That pull between kingdoms is on
  purpose.
- 22 parts have no feeding job of their own (today: 3 of 30). Seven of them change how feeding
  works for others (Catkin Tail, Nautilus Shell, Golem Heart, Exhaust Pipe, Fairy Ring Cap,
  Chameleon Feet, Mudskipper Fins). The other 15 are plain defence or speed parts. If the
  playtest says feeding is the fun, some of those should get a job.

## What it would take

- **Engine:** about 35 shared keywords that do not exist yet. Triggers: a part is cut off (yours,
  theirs, or any), would be cut off, or grows back; you dodge, block, crit or take a crit; you
  would die; every Nth attack or N seconds; time into the fight; health below a share; while
  stunned or sped up; fed several seconds in a row; first hit. Effects: rules for where hits
  land; slows and losses of armour or dodge that stack; damage over time on the attacker or on a
  part; a part that stops working for a second or for good; less healing; healing from damage;
  a shield; resources moved (spills sent elsewhere, overflow kept, a neighbour fed, a cut-off
  part's store taken); kingdom changes; a part that becomes a gene; a stolen ability; grubs in
  empty sockets; links changed; extra attacks.
- **Art:** 54 new parts. At today's rate (126 pictures for 30 parts, all their joints and
  sides) that is about 230 more pictures, and each of the 10 new bodies needs its own cuff edge.
- **Balance:** in waves of about 30, with the bots after each wave: one kingdom's parts at a time,
  checking that no part is never picked and none decides runs alone.

## The ones I am least sure of

- **Golem Heart** switches spills off for its owner. Spills are one of the main tensions, so this
  may be too strong even for a mythic, or it may be a fun way to break the rules for a whole run.
- **Fairy Ring Cap** links every socket of both creatures, so it also helps the enemy.
- **Buzzsaw Arm** doubles every on-hit ability (Tiger Claws, Spider Legs, Mosquito Proboscis,
  Komodo Claws). Likely the first part to break the balance.
- **Kraken Arms** runs a stolen enemy ability for you. The hardest one to build and to read.
- **Chameleon Feet** and **Mudskipper Fins** give a part two kingdoms. Simple to read, but they
  touch every kingdom-count rule.
