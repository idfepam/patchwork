# Full prompt for ChatGPT: PC screens

> Superseded on 2026-12-12 by `UI-PROMPT.md`, which works from screenshots of the Godot build.

Written 2026-12-12, after the first round came out looking like a phone game. Paste the whole
block below into a new ChatGPT chat, attach the style frame image (the three creatures), then ask
for one screen at a time: "Screen 6", "Screen 8", and so on.

```text
Create concept art for an original PC game called "Patchwork Beasts". I will ask for one screen
per image. Every image is a believable in-game screenshot of the PC version.

=== PLATFORM: PC, NOT MOBILE ===
The game is for PC (Steam), played with mouse and keyboard on a 1920x1080 monitor.
- Landscape 16:9, 1920x1080. Desktop layout: a thin top bar across the full width, a left side
  panel, a large central area, a right side panel. Everything visible at once, nothing stacked
  in one narrow column.
- No mobile patterns: no bottom tab bar, no hamburger menu, no full-width card stacks, no big
  thumb-sized buttons, no phone status bar, no rounded phone frame.
- Dense but readable, like a strategy game on PC: labels 14-18 px at 1080p, compact buttons
  about 36 px tall, lists and small tables, thin dividers.
- Mouse and keyboard cues: one hovered item with a tooltip panel showing details, small
  keyboard hints on buttons such as [Space] Fight, [Esc] Back, [M] Map, [1] [2] [3] speed.
- The art gets the room: the creature, the map or the arena takes at least half the screen.

=== LOOK OF THE CREATURES ===
Match the attached reference image (three creatures on a dark stage).
- Flat 2D vector art, side view. The player's creature faces right; an opponent faces left.
- Each creature is built from parts of different animals, plants, machines, fungi and bugs, and
  looks like it was born that way: one outline around the whole animal, flat colour fills, light
  from above, one shadow under it.
- Where a part joins the body, a flap of the body's own skin laps over the part's root with a
  crisp hard edge (fur, a skin lip, a bolted plate, a frill). Never blurry joins, never stitches
  or tape. Grotesque-cute, never gory: a part that is cut off leaves a clean stump, no blood.
- Kingdoms and their materials: Beast = fur, rust accent; Cold-blood = scales, moss green;
  Sea = wet skin, fins, teal; Bug = hard plates, segments, amber; Machine = metal, rivets,
  steel blue; Fungus = matte caps and stalks, bone white; Plant = leaves, vines, bark, green.

=== LOOK OF THE INTERFACE ===
- Dark and warm: background #14161c, panels #1d2029 and #262a36, borders #333848, text
  #e8eaf0, muted text #9aa1b3, one gold accent #f5b942 for the main action and the selection.
- Flat rounded rectangles, no glossy bevels, no gradients on panels. Clean sans-serif, short
  words. Simple outlined icons: paw, scale, wave, beetle, gear, mushroom, leaf for the kingdoms.
- Resource colours, used only for resources: Blood red #ff7b7b (drop), Toxin green #a6d854
  (bubble), Charge yellow #ffe04d (bolt).

=== GAME RULES THE PICTURES MUST RESPECT ===
- A run is 10 days and 10 nights. 3 lives. The creature grows through 4 stages: Hatchling,
  Juvenile, Adult, Apex. Sockets: head, body, front legs, hind legs, tail, back.
- Blood, Toxin and Charge exist ONLY during a fight, inside the creature. Never show them as
  counters in a top bar, never as rewards or prices.
- Between fights the only currency is food. Food pays for den actions: Splice 3, Nurse 2,
  Mend 2, The rival's remains 1.
- The map is travelled with moves: 4 moves a day, the same for every player. Going to a place
  costs 1 move, never food.
- Every day has one event (Calm, Storm, Blood moon, Toxic bloom, Migration, Clear skies,
  Moulting season, Wandering trader, Plenty).
- Each night the creature fights another player's saved creature of the same night,
  automatically. Win or lose, the next day comes. 3 losses end the run.
- Only these names. Eggs: a body plus one quirk (Thick Hide, Deep Sockets, Yolk, Wide Genome,
  Supple, Quick Growth). Habitats: Nest, Swamp, Hunting Grounds, Storm Reef, Tar Pits,
  Boneyard, Overgrowth. Parts: Wolf Head, Cobra Head, Anglerfish Head, Flytrap Head, Bear Body,
  Toad Body, Dynamo Core, Fungal Trunk, Tiger Claws, Gorilla Arms, Mantis Blades, Frog Legs,
  Spider Legs, Piston Legs, Scorpion Tail, Eel Tail, Lizard Tail, Eagle Wings, Venom Sacs,
  Tesla Spines, Puffball Spores, Hydra Heads, Kraken Arms.

=== THE SCREENS (desktop layouts) ===
1. Main menu. Left quarter: the title "Patchwork Beasts" and a vertical list of compact menu
   buttons (Continue, New run, Daily run, Bestiary, Saved creatures, Run history, Settings,
   Quit). The other three quarters: a wide dusk landscape with one large creature on a rock.
2. Settings. A centred window (about 900x650) over the dimmed game: categories on the left
   (Game, Audio, Video, Accessibility, Controls), options on the right as rows with sliders and
   toggles, Apply and Back at the bottom right.
3. Choose your egg. Three egg cards across the centre, each with the egg, the body inside
   (name, kingdom, one line of what it makes or eats) and its quirk. Right panel: a large
   preview of the selected body as a creature. Bottom bar: seed with Copy, a seed field, Daily
   run, and a gold Start run [Enter].
4. Choose a habitat. Two wide landscape panels side by side, each with its name, its rule
   ("whatever makes Charge makes 1 more"), its two favoured kingdoms, and a small picture of
   the player's creature standing there. Gold "Live here" under each.
5. Metamorphosis. The creature centred and large, bursting from a cracked husk, new sockets
   glowing gold. Banner "Juvenile". Right panel: what changed (new sockets, health). Continue.
6. The day (main screen). Top bar: "Day 4 of 10", ten night circles (won green, lost red,
   tonight gold), 3 hearts, food 6, four footprints for moves (2 used). Under it a slim event
   banner "Storm: whatever makes Charge makes 1 more today". Left panel "At your den": compact
   action rows with icon, name and food cost (Splice 3, Nurse 2, Mend 2, Remains 1). Centre,
   about 60% of the width: a painted top-down habitat map: the den at the left edge, 9 places
   in three columns (Near, Further out, Far) joined by dotted paths, each place a round
   medallion with an icon (lone prey, pack, elder's lair, carcass, shelter, rival's ground,
   golden carcass); the route walked today is a solid gold line; the paths you can take now
   glow; far places in fog. A tooltip on the hovered place: creature portrait, its parts tagged
   "new" or "you have it", "1 move". Right panel: the player's creature with a wounded part
   marked red, its sockets listed, and at the bottom a gold "Night 4: fight [Space]".
7. A place, before you go. The day screen stays visible, with a large panel over the map: on
   its left the wild creature full size facing left; on its right its name, distance, its parts
   with tags (new / yours grows / you have it), aim buttons (Auto, Head, Front, Back, Tail),
   and buttons "Hunt · 1 move" (gold) and "Back [Esc]".
8. Battle. A wide side-view arena across the top two thirds: the player's creature left facing
   right, the opponent right facing left, a habitat backdrop. Over each: name and health bar.
   On each creature, at every joint: a tiny part-health bar and small pips for stored Blood,
   Toxin and Charge; glowing droplets flow from parts that make a resource to parts that eat
   it; one store overflows with a splash and a red damage number; a part is being cut off and
   spins away with a clean stump. Bottom third: a left box with the player's parts and how
   well each was fed, a scrolling fight log in the middle, a right box with the timer and
   buttons Pause, 1x, 3x, Skip. Top centre: "Night 4 of 10".
9. Night intro. Split screen: the player's creature on the left, the rival on the right ("a
   creature saved by another player, night 4"), VS in the middle, tonight's event, Fight [Space].
10. After a fight. The arena dimmed behind a result window: Victory or Defeat, what grew (a
    part reached level 2), food earned, parts cut off and kept, wounded parts in red. Button
    "Next day" or "Back to the map".
11. Your creature (builder). Centre: the creature large, with six ring markers on its sockets
    and thin lines between sockets that touch (who can eat from whom); small make/eat icons by
    each socket and a warning where something spills or starves. Left panel: the reserve,
    parts grouped by where they grow, with the ones that fit the selected socket outlined gold.
    Right panel: tabs Stats / Flows / Genome; totals (health, attack, speed), gene slots.
    Bottom bar: Splice, Nurse, Test vs 200 builds.
12. Pick a part. A window over the map: title ("The carcass: keep 1 part"), three part cards
    side by side, each with its art, socket, kingdom, one line of what it makes or eats and one
    signature line; under each a tiny preview of where it would go on the creature. Take, Back.
13. Splice. A window with two part slots ("body from", "ability from") flowing into a result
    slot showing the hybrid and its combined line. Splice · 3 food, Cancel.
14. Nurse. A window listing the parts on the body and in the genome, each with a level badge
    (1-3) and a growth bar; parts already nursed today greyed. Nurse · 2 food.
15. Run end. Left: the final creature large. Right: ten night circles, "Run finished: 8 of 10
    nights won", a small table (stage reached, parts found, last fight), the seed with Copy,
    "Play this seed again", gold New run.
16. Bestiary. Left: the seven kingdoms with found counts (12 parts each). Centre: a grid of
    12 part tiles of the selected kingdom, found ones in colour with a rarity frame (grey
    common, green uncommon, blue rare, gold mythic), unfound ones as dark silhouettes. Right:
    the hovered part's full card.
17. Saved creatures. A grid of creature cards (night, won or lost, date) with filters by
    night on the left and the selected creature large on the right.
18. Run history. A table across the screen: run number, result, habitats in order, final
    stage, nights won and lost, parts found, with one row selected and its details below.

Start with screen 6. Wait for me to ask for the next one.
```
