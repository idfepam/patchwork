# Patchwork Beasts: every screen, described for image generation

> Superseded on 2026-12-12 by `UI-PROMPT.md`, which works from screenshots of the Godot build.

Written 2026-12-12. A description of each screen the game needs, with a prompt ready to paste
into ChatGPT's image generator. It describes the game as designed so far: the prototype's rules,
the habitat map, daily events, and the 84-part draft in `PARTS-84.md`. "Patchwork Beasts" is a
working title.

## How to use this with ChatGPT

1. Start a new chat. Paste the **style block** below first, as its own message, and ask for the
   **style frame** (screen 0). Regenerate until you like it.
2. Then ask for one screen per message, pasting that screen's prompt. Add "Same style as the
   style frame above." if the chat drifts.
3. Ask for **16:9, 1920×1080** every time (it is in each prompt).
4. Image models garble text. Every prompt keeps words short. Expect to fix labels later; judge
   the layout, mood and creatures, not the spelling.
5. Do not ask for anything "in the style of" another game or artist. The prompts below name
   none, on purpose.

## The style block (paste first)

```text
You are making concept art for an original 2D video game, "Patchwork Beasts": an auto-battler
where each player grows one creature out of body parts from different animals, plants, machines,
fungi and bugs, and the parts feed each other.

Look of the creatures:
- Flat 2D vector art, side view, creatures face right (an opponent faces left).
- One animal, not stickers: a single dark outline around the whole silhouette, no outline per
  part. Flat colour fills, at most one inner shape and one accent per part. Light from above,
  one shadow under the whole creature.
- Where a part joins the body, a flap of the body's own skin (a "cuff") laps over the part's root
  with a crisp hard edge, like fur, a lip, a bolted plate or a frill. Never blurry, faded or
  see-through joins, never visible stitches, tape or bandages.
- Bodies have real anatomy (shoulder, haunch, belly), not ovals. Grotesque-cute, never gory.
- Each part's kingdom shows in its material: Beast = fur, blunt wedges, rust accent; Cold-blood
  = scales, S-curves, moss green; Sea = wet, fins, ribbons, teal; Bug = hard plates, segments,
  amber; Machine = metal, rivets, circles, steel blue; Fungus = matte caps, stalks, gills, bone
  white with spots; Plant = leaves, tendrils, bark, leaf green.

Look of the interface:
- Dark, warm UI: near-black blue background (#14161c), panels in dark slate (#1d2029, #262a36),
  thin borders (#333848), light text (#e8eaf0), muted text (#9aa1b3), one gold accent (#f5b942)
  for the main action and the current selection.
- Three resource colours, used only for resources: Blood red (#ff7b7b), Toxin green (#a6d854),
  Charge yellow (#ffe04d).
- Rounded rectangles, flat, no glossy bevels, no gradients on panels. Clean sans-serif labels,
  short words only. Icons simple and outlined.

Format: 16:9, 1920x1080, a believable in-game screenshot, readable at a glance.
```

## The game in one paragraph (for context, not a prompt)

A run lasts ten days and ten nights. You start from an egg (a body and one quirk). Your creature
grows through four life stages (Hatchling, Juvenile, Adult, Apex); each opens more sockets on its
body: head, body (core), front legs, hind legs, tail, back. A part fits only where it grows.
Parts make and eat three resources, Blood, Toxin and Charge; a part eats from its own socket and
the sockets next to it, and what nobody eats spills and hurts you. Each day you travel a map of
your habitat with 4 moves, hunting wild creatures for their parts (you keep what you cut off),
looting carcasses, resting in shelters, and challenging rival-held ground; at your den you spend
food to splice, nurse and mend. Each night you fight another player's saved creature of the same
night, automatically. Win or lose, the next day comes; three losses end the run.

---

## Screen list

| # | Screen | When the player sees it |
|---|--------|-------------------------|
| 0 | Style frame | Not a game screen: one picture to lock the look |
| 1 | Title and main menu | Opening the game |
| 2 | Settings | From the menu or in a run |
| 3 | Choose your egg | Start of a run |
| 4 | Choose a habitat | At nights 3, 6 and 9 (a new life stage) |
| 5 | Metamorphosis | The moment the creature reaches a new stage |
| 6 | The day: den and map | Every day: the main screen of the game |
| 7 | A place, before you go | Clicking a place on the map |
| 8 | Battle | Every fight: hunts on the map and the night fight |
| 9 | Night intro | Just before the night fight |
| 10 | After a fight | Result of a hunt or a night |
| 11 | Your creature (builder) | Placing, moving and absorbing parts |
| 12 | Pick a part | Carcass, trader, rival's prize, rival's remains |
| 13 | Splice | Fusing two parts into one hybrid |
| 14 | Nurse | Giving one part growth |
| 15 | Run end | After night 10 or the third loss |
| 16 | Bestiary | Every part you have found, by kingdom |
| 17 | Saved creatures | Your builds that other players meet |
| 18 | Part card | The card used on every screen above |
| 19 | Icon sheet | Resources, kingdoms, places, events |
| 20 | Habitat backgrounds | One per habitat, behind the map and the battle |
| 21 | Creature sheet | Example creatures across kingdoms |

---

## 0. Style frame

One picture that fixes the look of creatures and interface before any screen.

```text
A style frame for the game: on a dark stage, three finished creatures stand side by side on one
ground line, each facing right, each built from parts of different kingdoms and looking like it
was born that way:
1) a bear body with a wolf head, tiger claws on the front legs, frog legs at the back and eagle
   wings, fur cuffs over each joint;
2) a toad body with a cobra head, a scorpion tail and spider legs, a smooth skin lip at each joint;
3) a brass-and-steel dynamo body with an anglerfish head (glowing lure), piston legs and tesla
   spines on its back, a bolted plate at each joint.
Below them a strip of UI swatches: a gold button reading "Fight", a dark panel, three small
resource pips in red, green and yellow labelled Blood, Toxin, Charge. 16:9, 1920x1080.
```

## 1. Title and main menu

**Purpose:** the first screen; sets the mood.
**On it:** the title "Patchwork Beasts" large at the top left; a menu column: Continue run, New
run, Daily run, Bestiary, Saved creatures, Settings, Quit; behind it a dusky habitat with one big
creature in silhouette, part bear, part machine, part fungus, standing on a rock; small footer
with the version and today's daily seed.

```text
Main menu screen of "Patchwork Beasts". Left third: the title in a bold, slightly organic
lettering, below it a vertical menu of dark rounded buttons: Continue, New run, Daily run,
Bestiary, Saved creatures, Settings, Quit; "Continue" highlighted with a gold border. Right two
thirds: a dusk landscape of swamp and stone, and on a rock one large creature in near-silhouette
facing right, its parts clearly from different kingdoms (bear shoulders, machine piston leg,
mushroom caps along its back, a crocodile tail), rim-lit by a low gold sun. Calm, mysterious,
inviting. Small footer text bottom left. 16:9, 1920x1080, the game's dark UI style.
```

## 2. Settings

**Purpose:** sound, text size, motion and flashing options.
**On it:** a centred dark panel with sliders (Master, Music, Effects, Interface volume), Text
size, toggles (Reduce screen shake, Reduce flashing), fight speed (1x, 3x), a Done button.

```text
Settings panel over a dimmed game screen. Centred dark rounded panel titled "Settings" with four
volume sliders (Master, Music, Effects, Interface), a Text size slider, two toggles (Reduce
shake, Reduce flashing), a two-way switch for fight speed 1x / 3x, and a gold "Done" button.
Clean, readable, generous spacing. 16:9, 1920x1080.
```

## 3. Choose your egg

**Purpose:** start of a run: pick one of three eggs; each is a body plus one quirk for the run.
**On it:** three large egg cards side by side; each shows the egg (shell pattern hints at the
body inside), the body's name and kingdom, its job (for example "makes 1 Blood a second"), and
the quirk (for example "Deep Sockets: every socket holds 3 more"). Below: the run's seed with a
Copy button, a field to enter a seed, a button for today's daily run.

```text
"Choose your egg" screen. Three large vertical cards in a row, each with a big egg at the top:
a furry brown egg with claw marks (Bear Body, Beast), a speckled green egg with a damp sheen
(Toad Body, Cold-blood), a riveted metal egg with a faint glow at a seam (Dynamo Core, Machine).
Under each egg: the body's name, a kingdom tag, one line with a small resource icon ("makes 1
Blood a second"), and a gold-edged quirk line ("Deep Sockets: every socket holds 3 more"). The
middle card is hovered and lifted. Bottom strip: "Seed 1CC8FXY" with a Copy button, a short
text field, a "Daily run" button. 16:9, 1920x1080.
```

## 4. Choose a habitat

**Purpose:** at each new life stage, choose where the creature lives and fights next.
**On it:** two habitat cards, each a landscape painting with its name, its rule (for example
"whatever makes Charge makes 1 more"), which kingdoms turn up more there, what its map holds
("carcasses wash up near and far"), and a small preview of how your creature would fare.

```text
"Choose a habitat" screen. Two wide landscape cards side by side. Left: "Storm Reef": a stormy
coral shore with lightning over the sea, tags "Sea" and "Machine", rule line with a yellow
Charge icon "whatever makes Charge makes 1 more". Right: "Tar Pits": black glossy pools,
half-sunk bones and rusted gears, tags "Machine" and "Bug", rule line "spills hurt twice as
much". Under each card, a small panel shows the player's creature standing in that place with
a short verdict line. A gold "Live here" button under each. 16:9, 1920x1080.
```

## 5. Metamorphosis

**Purpose:** the reward moment when the creature reaches a new stage.
**On it:** the creature in the centre, larger than before, shedding an old skin or cocoon; new
empty sockets glowing where parts can grow (back, hind legs, tail); a banner "Juvenile"; a line
"New sockets: back, hind legs. Every part can move once."

```text
Metamorphosis moment. Centre stage: a young creature (bear body, wolf head, tiger claws)
bursting out of a cracked translucent husk, now bigger, with two new empty sockets on its body
outlined in soft gold (on its back and at its hips). Pieces of shell flying out. A wide banner
above: "Juvenile". Below, a short line of text and a gold "Continue" button. Dark background
with a ring of light behind the creature. Celebratory but restrained. 16:9, 1920x1080.
```

## 6. The day: den and map (main screen)

**Purpose:** the heart of the game. Every day the player decides where to go with 4 moves and
what to do at the den with their food.
**On it:**
- **Top bar:** "Day 4 of 10"; ten night pips (won green, lost red, tonight outlined gold, with
  small gaps between life stages); lives as three hearts; food count; moves left as four
  footprints.
- **Event banner** under the top bar: today's event, for example "Storm: whatever makes Charge
  makes 1 more today".
- **Left column, "At your den":** cards for Splice (3 food), Nurse (2), Mend (2), The rival's
  remains (1), and on trader days The wandering trader (2).
- **Centre, the map:** the den at the left edge; places at three distances (Near, Further out,
  Far) joined by dotted paths; the paths you can take now glow gold; the paths you walked are
  solid. Each place is a small medallion with an icon: lone prey, pack, elder's lair, carcass,
  shelter, rival's ground; rare ones: golden carcass, wandering elder. Places next to where you
  have been show a mini portrait of the creature and its parts ("Wolf Head · new"); the rest are
  in fog showing only their icon.
- **Right column:** your creature, small, with its wounds marked; the "Night 4: fight" button
  in gold at the bottom.

```text
The main day screen of the game, a top-down painted habitat map with UI around it. Top bar:
"Day 4 of 10", ten small circles (three green, one red, one outlined gold), three hearts, a
food counter "6", and four footprint icons (two used, two bright). Under it a gold-edged banner
with a lightning icon: "Storm: whatever makes Charge makes 1 more today".
Left column titled "At your den": four dark cards with small icons and food costs: Splice 3,
Nurse 2, Mend 2, Remains 1.
Centre: a stormy coral-reef land seen from above, the den (a burrow under a rock) at the left
edge, nine round place medallions spread in three columns, joined by dotted paths: a young prey,
a pack of two, a grown prey, a carcass, a shelter (a cave), an elder's lair (a big skull-marked
nest), a rival's ground (a banner on a rock) and a golden carcass glowing. The route walked
today is a solid gold line through two places; the two paths leading on from where the player
stands glow; the far places are under drifting fog with only their icons visible. Hovering one
place shows a small tooltip with a creature portrait and "Wolf Head · new".
Right column: the player's creature (toad body, cobra head, scorpion tail) with a red mark on
one wounded part, and a large gold button "Night 4: fight". 16:9, 1920x1080.
```

## 7. A place, before you go

**Purpose:** look before you spend a move: what lives there, what you could take, the risk.
**On it:** the foe in the arena preview (full creature art); its parts listed with tags (new,
yours grows, you have it); for packs, the members in order (1, 2, 3); for an elder, a warning
that it goes for your best part and what you cut off comes grown; aim buttons (which of its
parts to go for); "Hunt · 1 move" in gold; "Back to the map".

```text
Preview panel for a place on the map. Upper half: a small arena with the wild creature standing
facing left, a "grown" wild beast: crocodile tail, gorilla arms, jellyfish tendrils on its back,
health bar above it. Lower half: a panel titled "Grown prey: Crocola · further out · 1 move".
A row of its parts as small chips with tags in colour: "Gorilla Arms - new" (gold), "Jellyfish
Tendrils - yours grows" (green), "Crocodile Tail - you have it" (grey). A row of aim buttons:
Auto, Head, Front, Back, Tail, with "Front" selected. Buttons: a large gold "Hunt · 1 move" and
a dark "Back to the map". 16:9, 1920x1080.
```

## 8. Battle

**Purpose:** fights are automatic; the screen must show why you win or lose: who feeds whom,
what spills, what gets cut off.
**On it:**
- Side-view arena; your creature on the left facing right, the foe on the right facing left;
  the habitat background softly behind.
- Above each creature: name, health bar, a small row of quirk and kingdom tags.
- On each creature, at each socket: a tiny part-health bar, and the socket's store as small
  coloured pips (red Blood, green Toxin, yellow Charge). Feeding shows as small droplets moving
  from a maker to an eater along the body; a spill shows as a splash with a red damage number.
- Hit moments: a lunge, a damage number, a part being cut off flying away with a hard-edged
  stump (no gore).
- Under the arena: a fight log (one line per event), the fight timer, Speed 1x / 3x and Skip.
- For hunts with a pack: the next pack members waiting in a small queue at the right edge.
- Top: "Night 4 of 10" or "Hunt · Pack of 2 · 1 of 2".

```text
Battle screen, side view arena on a stormy reef shore. Left: the player's creature facing
right (toad body, cobra head, scorpion tail, spider legs). Right: the opponent facing left
(bear body, wolf head, gorilla arms, eagle wings). Above each a name and a long health bar.
On each creature, small round pips sit at each joint in red, green and yellow, showing stored
resources; a few glowing droplets travel from the toad body up into the cobra head. The wolf
head has just bitten: a white damage number "18" pops over the toad, and the opponent's left
wing is being cut off, spinning away with a clean hard edge, no blood. A green splash with "-3"
shows a spill on the opponent. Under the arena: a dark log panel with four short lines, a timer
"12.4 s", buttons "Speed 3x" and "Skip". Top centre: "Night 4 of 10". 16:9, 1920x1080.
```

## 9. Night intro

**Purpose:** the versus moment: you are about to meet another player's creature.
**On it:** the two creatures facing each other across a split screen; the rival's name (for
example "Saved by Mira, night 4") and its record; tonight's event; the night number; a short
countdown or "Fight" button.

```text
Versus card before a night fight. Split diagonally: left side warm, the player's creature
facing right; right side cool, a rival creature facing left (fungal trunk body, morel club
arms, piston legs, puffball spores on its back). Over the rival: "Night 4 · a creature saved
by another player". Centre: a large "VS" mark. Bottom: tonight's event in a small banner
"Blood moon" with a red moon icon, and a gold "Fight" button. Dramatic, moonlit. 16:9,
1920x1080.
```

## 10. After a fight

**Purpose:** what the fight gave and cost, before moving on.
**On it:** win or loss headline; for a hunt: "Cut off and kept: Gorilla Arms (in your reserve),
Wolf Head (yours grows)"; wounded parts in red; for a night: what grew (and any level up), food
earned (1 for the day, plus parts fed well, plus parts cut off), lives left; one button: "Next
day" or "Back to the map".

```text
Result panel after a fight, over the dimmed arena. Headline "Victory" in gold (or "Defeat" in
red). Three short rows with icons: "Cut off and kept: Gorilla Arms", "Grew: Cobra Head reached
level 2" with a small level badge, "Food +4". A row in muted red: "Wounded: Spider Legs - it
starts today's fights cut off". Bottom right: gold button "Back to the map". Clear and quick
to read. 16:9, 1920x1080.
```

## 11. Your creature (builder)

**Purpose:** where the player places parts. The core decision of the game: which part goes in
which socket so the parts feed each other.
**On it:**
- Centre: the creature large, with its six sockets as labelled rings (head, body, front legs,
  hind legs, tail, back); lines between sockets that touch, showing who can eat from whom; a
  closed socket greyed with "opens at Adult".
- Each socket shows what it makes and eats with resource icons; a warning icon where something
  starves or spills.
- Left: the reserve, parts grouped by where they grow ("Heads", "Front limbs (fit hind too)",
  "Tails"...); parts that fit the selected socket are outlined.
- Right: the genome (gene slots: absorbed parts that run at half pace from the core), totals
  (health, attack, speed), grafts left this fight.
- Bottom: "Test against 200 random builds" and the result.

```text
Creature builder screen. Centre: a large creature (bear body, wolf head, tiger claws, frog legs,
lizard tail, eagle wings) on a dark stage, with six ring markers on it at head, body, front legs,
hind legs, tail and back, labelled; faint lines connect the body to every ring and each ring to
its two neighbours, showing feeding links. Next to each ring small resource icons: a red Blood
drop on the body ("makes 1"), red on the wolf head ("eats 1"). One ring flashes a warning: "spills".
Left panel "Reserve": parts grouped under small headings Heads, Front limbs, Tails, with part
cards; three cards outlined gold because they fit the selected socket. Right panel: "Genome"
with three slots (one filled), and totals Health 205, Attack 15, Speed 1.1. Bottom: a button
"Test vs 200 random builds" and a line "Wins 72%". 16:9, 1920x1080.
```

## 12. Pick a part

**Purpose:** one screen for every "keep N of these" moment: carcass (keep 1, or 2 on a day of
Plenty), golden carcass (keep 2, already grown), the trader (pay 2 food for 1 of 3), a rival's
ground you won (1 of its parts, already grown), the rival's remains.
**On it:** a title saying where the parts come from and how many to keep ("2 to go"), 2 or 3
part cards, a preview of where each would go on your creature.

```text
"Pick a part" screen. Title "The golden carcass: keep 2 parts, already grown (2 to go)". Behind
the title, a glowing golden carcass on sand. Three large part cards in a row: "Kraken Arms"
(Sea, teal), "Mandrake Roots" (Plant, green), "Tesla Spines" (Machine, steel). Each card shows
the part's art, its socket, its job line and its signature line, and a small gold "already
grown" badge. Under each card a tiny silhouette of the player's creature with the part in
place. Hovered card lifted with a gold edge. 16:9, 1920x1080.
```

## 13. Splice

**Purpose:** fuse two parts into one hybrid: the body of one, the ability of the other.
**On it:** two part slots ("body from", "ability from") with an arrow into a result slot that
shows the hybrid's art and combined text; cost 3 food; Confirm and Cancel.

```text
Splice screen. Left slot: "Body from: Wolf Head" (fur, wedge-shaped wolf head). Middle slot:
"Ability from: Cobra Head" (scaled hooded head). Both flow into a right slot: the hybrid, a
wolf head with a cobra's hood and fangs, one creature not two, with its combined text "Wolf
Head body, Cobra Head ability, Beast and Cold-blood traits". A thin organic swirl connects the
slots. Bottom: "Splice · 3 food" gold button and "Cancel". 16:9, 1920x1080.
```

## 14. Nurse

**Purpose:** give one part 1 growth (once a day per part).
**On it:** the parts on your body and in your genome as a list, each with its level (1 to 3)
and a growth bar towards the next level; those already nursed today greyed; cost 2 food (1 on
a moulting day).

```text
Nurse screen. A list of six part rows, each with a small part portrait, its name, a level badge
(Lv 1, Lv 2) and a short growth bar with notches; one row highlighted gold "1 more growth to
level 2"; two rows greyed "nursed today". Title "Nurse a part · 2 food". A soft warm light like
a nest. 16:9, 1920x1080.
```

## 15. Run end

**Purpose:** close the run: how far you got, what killed you, what carries over.
**On it:** the ten night pips with results; "Run finished: 8 of 10 nights won" or "Run over on
night 6"; the creature as it ended, large; the cause of the last loss; the seed with Copy and
"Play this seed again"; a note that your builds are saved and will meet other players; New run.

```text
Run end screen. Large headline "Run finished: 8 of 10 nights won". Under it ten circles (eight
green, two red). Left: the player's final creature at Apex size, posed proudly, one part
glowing as its apex part. Right: a panel with short rows: "Reached: Apex, night 10", "Last
fight: beat Sporeback in 21 s", "Seed 1CC8FXY [Copy]", "3 builds saved: other players will meet
them". Buttons: "Play this seed again" and a gold "New run". 16:9, 1920x1080.
```

## 16. Bestiary

**Purpose:** collection: every part found so far, by kingdom; the urge to find the rest.
**On it:** tabs for the seven kingdoms; a grid of 12 part tiles per kingdom, found ones in full
colour with name and rarity frame, unfound ones as dark silhouettes; one mythic tile larger and
locked with a hint ("found on elders and rival-held ground").

```text
Bestiary screen. A row of seven kingdom tabs with emblems (paw for Beast, scale for Cold-blood,
wave for Sea, leaf for Plant, gear for Machine, mushroom for Fungus, beetle for Bug); Sea is
selected. A grid of twelve part tiles: eight found (anglerfish head, eel tail, jellyfish
tendrils, whale body...) in colour with name and a thin rarity frame (grey common, green
uncommon, blue rare), three dark silhouettes, and one large tile with a golden frame showing a
locked silhouette of kraken arms labelled "Mythic". 16:9, 1920x1080.
```

## 17. Saved creatures

**Purpose:** the builds you saved at each night, which other players meet as rivals.
**On it:** a gallery of creature cards, each with its night number, win or loss, the run's seed
and date; filter by night.

```text
Saved creatures gallery. A grid of eight creature cards, each a small portrait of a different
patchwork creature, a tag "Night 3", "Night 7" etc., a small green or red mark for won or lost,
and a date. A filter row at the top: All nights, 1-2, 3-5, 6-8, 9-10. Title "Your creatures
other players meet". 16:9, 1920x1080.
```

## 18. Part card

**Purpose:** one card design used everywhere a part is shown.
**On it:** rarity frame (common grey, uncommon green, rare blue, mythic gold); the part's art on
a small stage; name; socket icon; kingdom tag in its accent colour; the job line with a resource
icon ("eats 1 Blood per attack: +8 damage"); the signature line ("With no aim set, your hits go
for the weakest enemy part"); level pips (1 to 3); stat chips (attack +2, crit +5).

```text
A sheet of six game cards on a dark background, same layout, different parts and rarities:
"Wolf Head" (common, grey frame, Beast rust tag), "Hydra Heads" (mythic, gold frame, Cold-blood
green tag, three serpent heads), "Solar Panels" (rare, blue frame, Machine steel tag), "Morel
Club" (common, Fungus bone tag), "Starfish Arms" (uncommon, green frame, Sea teal tag),
"Catkin Tail" (rare, Plant leaf tag). Each card: part art on a small stage at the top, name,
small socket icon, kingdom tag, one line with a resource icon, one signature line, three level
pips, two small stat chips. Clean, legible, game-ready. 16:9, 1920x1080.
```

## 19. Icon sheet

**Purpose:** every small symbol the interface needs, drawn as one family.
**On it:** resources (Blood drop, Toxin bubble, Charge bolt); kingdoms (7 emblems); sockets (6);
map places (den, lone prey, pack, elder's lair, carcass, shelter, rival's ground, golden
carcass, wandering elder); day events (calm, storm, blood moon, toxic bloom, migration, clear
skies, moulting season, wandering trader, plenty); status (wound, spill, cut off, stun, level
up, lives heart, food, move footprint).

```text
An icon sheet for a game UI, on a dark background, arranged in labelled rows, all in one
consistent flat outlined style with a single accent colour each:
Row 1, resources: a red blood drop, a green toxin bubble, a yellow charge bolt.
Row 2, kingdoms: paw, scale, wave, leaf, gear, mushroom, beetle.
Row 3, map places: burrow (den), small creature (prey), two creatures (pack), skull nest (elder),
ribcage (carcass), cave (shelter), banner on a rock (rival's ground), glowing ribcage (golden
carcass), skull with footprints (wandering elder).
Row 4, day events: sun (calm), lightning (storm), red moon (blood moon), green spores (toxic
bloom), arrows of footprints (migration), clear eye (clear skies), shed skin (moulting), pack
with coins (trader), overflowing basket (plenty).
Row 5, status: cracked limb (wound), splash (spill), severed joint (cut off), stars (stun), up
arrow (level up), heart, food, footprint. 16:9, 1920x1080.
```

## 20. Habitat backgrounds

**Purpose:** the land behind the map and behind the battle; one per habitat. Each needs a
top-down version (map) and a side-view version (battle stage).

| Habitat | Look | Its rule |
|---------|------|----------|
| Nest | a mossy hollow under roots, soft and safe | none |
| Swamp | green water, reeds, rotting logs, mist | Toxin makers make 1 more |
| Hunting Grounds | open savanna, tall grass, bones, a lone tree | Blood makers make 1 more |
| Storm Reef | coral shore, crashing waves, lightning | Charge makers make 1 more |
| Tar Pits | black glossy pools, sunk bones and gears | spills hurt twice as much |
| Boneyard | a valley of giant skeletons, dust | outer parts have less part health |
| Overgrowth | dense jungle, vines linking everything | every socket linked to every other |

```text
Two background paintings for the habitat "Tar Pits" in the game's style, shown one above the
other: (top) a top-down map view: black glossy tar pools, half-sunk ribcages and rusted gears,
cracked earth paths between them, room left for small map markers; (bottom) a side-view battle
stage: a flat ground line across the lower third, tar pools in the background, rusted machine
wreck and bones on the horizon, dark amber sky. Flat colours, low detail, no creatures, no
text. 16:9, 1920x1080.
```

(Swap "Tar Pits" and its description for each habitat in the table.)

## 21. Creature sheet

**Purpose:** show how far mixing can go, and that every mix still reads as one animal.

```text
A creature concept sheet: eight finished patchwork creatures in two rows on one dark stage,
each facing right on its own ground shadow, each mixing three or four kingdoms and still
reading as one living animal with crisp skin cuffs at every joint:
a whale body with mantis blades and bamboo tail; a fungal trunk with a rhino head and tank
treads; a bear body with kraken arms and a phoenix plume tail; a python body with grasshopper
legs and a sunflower head; a locust body with stag beetle mandibles and nautilus shell; a toad
body with hydra heads and porcupine quills; a dynamo core with mudskipper fins and an inkcap
head; a hyena body with mandrake roots and dragonfly wings. Grotesque-cute, readable
silhouettes. 16:9, 1920x1080.
```

---

## Notes before you share these

- Everything here is concept art: the game's real creatures are drawn by code from part
  pictures (`art/ART-DIRECTION.md`), so a generated picture is a target to aim at, not a file
  that goes into the game as is.
- If any generated art ships in the game, Steam's content survey asks about AI-generated
  content. Keep a note of which images came from ChatGPT.
- Screens 9, 16 and 17 describe things the prototype does not have yet (the versus card, the
  bestiary, the gallery). Screen 6 includes the daily events that are being finished now.
