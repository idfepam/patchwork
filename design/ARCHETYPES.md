# Archetypes and strains

How builds work in Patchwork Beasts, and how we check that they stay interesting. The rules
live in `game.js` (the source of truth) and are ported to `godot/core/rules.gd` and
`godot/core/sim.gd`; `godot/tests/run_tests.gd` proves both give identical fights.

## The idea in one paragraph

Like the item games (Backpack Battles, The Bazaar), every part speaks a small shared language
of keywords, belongs to one or two **archetypes** as a *maker* (it produces the thing) or a
*payoff* (it gets stronger with the thing), and a build is worth more than the sum of its
parts. What is ours: a build lives on a **body**. Parts of one archetype only count together
when they **touch** (the same touching sockets that feeding uses), so where you attach a part
matters as much as what you own, and losing a part mid-fight can break a strain.

## Keywords

| Keyword | What it does |
|---|---|
| Bleed | Stacks on the enemy; each stack costs 1 health a second. Every heal removes two stacks; armor holds back a stack per point. |
| Venom | Toxin put into the enemy's core; what overflows spills and hurts it. |
| Shock | Charge put into the enemy's core; with a shocker (Jellyfish Tendrils) every Charge there hurts each second. |
| Rot | While the enemy's core holds Toxin, its healing is cut by a third. |
| Thorns, reflect | The attacker takes damage back. |
| Regrow | A cut-off part grows back after 4 s (Cold-blood, or parts with `regrows`). Triggers *when a part grows back*. |
| Sever | Triggers *when you cut off an enemy part*. |
| Lure, silk, discharge, rage, slow… | One-part passive signatures; see the PAS_TEXT table in `game.js`. |

## The six archetypes

| Archetype | Fluid / theme | Strain bonus (3 touching / 5 touching) |
|---|---|---|
| Bleed | Blood, many cuts | Your Bleed hurts more |
| Venom | Toxin into the enemy | Toxin the enemy spills hurts more |
| Storm | Charge, stuns, Shock | Sockets hold more Charge, Shock hurts more |
| Bulwark | Armor, thorns, part health | More armor |
| Endure | Healing, regrowth, Toxin eaten | Healing is stronger |
| Swarm | Speed, dodge, many hits | Attack speed |

Every strain tier also gives extra health (1 share at 3 parts, 3 shares at 5), so focus pays on
its own. Genes count toward the strain that runs through the core. The strengths of the bonuses
are the `STRAIN_POWER` numbers in `game.js`, set by `tools/tune.js`.

Counters are designed as a web, not a strict triangle: armor holds back Bleed and punishes many
small hits; Venom ignores armor; healing clears Bleed and eats Toxin; Rot cuts healing; stuns and
Shock beat slow sustain; fast Swarm builds kill Storm before it charges.

## How it is checked

`node tools/archetypes.js` makes creatures with bots and fights them:

- **random**: random parts, the best-fed of four layouts (how a newcomer plays)
- **damage**: the most raw damage in every socket, ignoring synergy
- **best**: the strongest creature an optimiser finds from all parts
- **one per archetype**: the strongest creature from that archetype's parts

The checks: every archetype beats the damage-stacker; none wins more than 65% of its matchups
against the others and none less than 35%; every archetype has a counter (an archetype that beats
it 55% of the time or more); piles of unrelated parts do not beat focused builds; focused builds
beat random ones. `node tools/tune.js --full` searches the strain strengths against these checks.

`node tools/ladder.js` sets how strong each night's rival is (the `q` values in `LADDERS.draft`)
so a newcomer wins about 70% of night 1, falling to about 27% by night 10; players who build
strains do better.
