# Interface prompt for ChatGPT, screen by screen

Written 2026-12-12 for the Godot build. It replaces `PC-PROMPT.md` and `SCREENS-FOR-IMAGES.md`.

The idea: the game already runs, so ChatGPT does not have to invent layouts. For each screen you
attach a screenshot of the real build and ask for the same screen with a proper look. What comes
back maps one to one onto what is built, so I can rebuild it in Godot.

## How to use it

1. Open a **new ChatGPT chat**. Paste **Part 1 (the brief)** as the first message. Do not ask
   for an image yet.
2. Send **Screen 0 (the kit)**. This one picture decides the look of everything. Regenerate or
   ask for changes until you like it. Do not go on before you do.
3. Then send one screen per message, in order. For each one: attach the screenshot named in its
   heading (they are in `design/ui-ref/`) and paste that screen's block.
4. After about 8 images a chat starts to drift. When it does, open a new chat, paste Part 1,
   attach your approved kit image, write "This is the approved kit. Match it exactly.", and
   carry on.
5. Save every image you accept into `design/ui-images/` under the name given in its heading
   (for example `03-day.png`). Then tell me they are there.

Things to expect:

- **Size.** Each block asks for 16:9. ChatGPT may give 3:2 instead. That is fine; I adapt.
- **Words.** Small text can come out misspelt. Judge layout, shapes and colour. I set all real
  text in the game myself.
- **Creatures.** Their art is made separately, part by part. In these pictures they only need
  to stay recognisable; do not spend regenerations on them.
- **What I do with the pictures.** Screens 1 to 17 are targets that I rebuild in Godot. The kit
  (0), the icons (18) and the backgrounds (19, 20) can be cut up and used in the game as they
  are, so those four are worth the most care.

If you want a different look from the one I propose, change only the section "THE LOOK" in
Part 1, then make the kit again. Two alternatives you could paste there are at the end of this
file.

---

## Part 1: the brief (paste once, first message)

```text
You are the interface artist for an original PC game, "Patchwork Beasts". I will ask for one
image per message. Read this brief, reply "Ready", and wait.

=== THE GAME ===
An auto-battler. Each player grows one creature out of body parts taken from different animals,
plants, machines, fungi and bugs. Parts sit in six sockets (head, body, front legs, hind legs,
tail, back) and feed each other three resources: Blood, Toxin, Charge. A run is 10 days and 10
nights. By day you travel a small map of your habitat and hunt wild creatures for their parts.
Each night your creature fights another player's creature by itself.

=== HOW WE WORK ===
- With most requests I attach a screenshot of the working game. It is a plain grey-box build.
  Treat it as the wireframe: KEEP its layout, its regions, their sizes and positions, every
  control, and every word and number exactly as written. REDESIGN how it looks.
- Do not add controls, counters, tabs or panels that are not in the screenshot or in my text.
  Do not remove any.
- Do not invent words. Use the text from the screenshot and from my message, spelled the same.
- Output: a flat, front-on in-game screenshot, 16:9 (1920x1080). No device frame, no
  perspective, no tilt, no mock-up scene, no hands, no watermark, no signature.

=== PLATFORM ===
PC (Steam), mouse and keyboard, 1920x1080. A desktop strategy-game layout: a top bar, side
panels, a large centre. Compact controls, text 14 to 18 px, small keyboard hints in square
brackets on buttons, like [Space] and [Esc]. Nothing from phone interfaces: no bottom tab bar,
no hamburger menu, no oversized buttons, no full-width card stacks.

=== THE LOOK: "GROWN, NOT MANUFACTURED" ===
The interface belongs to the same world as the creatures: it looks grown and assembled from
natural materials, drawn in the same flat style as the creatures.
- Drawing style: flat 2D vector. Every element has one dark ink outline of even weight. Shading
  is hard-edged and two-tone only: one lighter strip along the top edge, one darker strip along
  the bottom. NO gradients, NO soft glow, NO blur, NO glass, NO glossy bevels, NO photographic
  texture, NO soft drop shadows (a shadow is a hard, flat, offset shape).
- Panels: slabs of dark slate-blue hide, flat inside, with a thin ink outline and a slightly
  lighter inner line. Small horn or bone caps sit on the four corners only.
- Windows (dialogs): a heavier frame of dark horn with a title strip across the top.
- The main button on a screen: a slab of warm amber resin, dark text. Other buttons: dark
  horn, light text. Disabled buttons: flat and dim, no caps.
- Selection and "you can act here": a gold outline. Nothing else is gold.
- Tags and chips: small specimen labels with a notch or a pin.
- Bars: a dark socket with a flat coloured fill and notch marks; health bars are long and
  plain, part-health bars are short.
- Headings: a sturdy display typeface with character, slightly organic, easy to read.
  Everything else: a clean humanist sans-serif. Numbers are clear and wide.
- It must stay calm and readable. Decoration lives on frames and corners, never behind text
  and never over the creature, the map or the arena.

=== BUILD RULES (the interface is cut into pieces for the game engine) ===
- Every frame, panel and button is a straight-edged rectangle with rounded corners and a
  border of the same thickness all the way round. Ornaments only in the corners. The middle of
  every panel is one flat colour.
- The same component looks identical everywhere: one panel style, one window style, one main
  button, one plain button, one tag, one tooltip, one part card.
- Nothing rotated, nothing overlapping at odd angles, no torn or irregular outer edges.

=== COLOURS ===
- Background #14161c. Panels #1d2029 and #262a36. Borders #333848. Text #e8eaf0. Muted text
  #9aa1b3. Gold accent #f5b942. Good #a6d854. Bad #ff7b7b. Bone and horn details #d9cfb8 and
  #6b5a45.
- Resources, and only resources: Blood #ff7b7b (a drop), Toxin #a6d854 (a bubble), Charge
  #ffe04d (a bolt).
- Kingdoms, as small tags and icons: Beast #c8743a (paw), Cold-blood #7fa23c (scales), Sea
  #3aa6b9 (wave), Bug #d9a21b (beetle), Machine #8f9cab (gear), Fungus #d8c9a8 (mushroom),
  Plant #4f9a4a (leaf).

=== THE CREATURES ===
Flat 2D vector, side view, one dark outline around the whole animal, flat fills, one shadow
under it. The player's creature faces right, an opponent faces left. Keep each creature in my
screenshot as it is (same parts, same colours, same pose); you may tidy its lines. Do not
repaint creatures in a different style and do not add detail to them. Never gory: a part that
is cut off leaves a clean flat stump.

=== RULES THE PICTURES MUST RESPECT ===
- Blood, Toxin and Charge exist only inside a creature during a fight. Never show them as
  counters in the top bar, as prices or as rewards.
- Between fights the only currency is food. Travelling costs moves (4 a day), never food.
- 3 lives, shown as hearts. 10 nights, shown as 10 small circles: won green, lost red, tonight
  ringed in gold, the rest empty.
- Life stages: Hatchling, Juvenile, Adult, Apex.

=== ORIGINALITY ===
This is an original game. Do not imitate the interface, layout, logo or characters of any
existing game, and do not work in the style of any named artist.

Reply "Ready" and wait for my first request.
```

---

## Screen 0: the kit

**Attach:** `03-day.png` and `10-builder.png` (so it sees what the pieces are for).
**Save as:** `00-kit.png`

```text
Screen 0: the interface kit. Not a game screen: one sheet that shows every component of the
interface, laid out in tidy labelled groups on the plain background #14161c, front-on, nothing
overlapping, with clear space around each piece so they can be cut out. The two attached
screenshots show the grey-box versions of these components. 16:9.

Groups:
1. Panels: a side panel (empty, about 340x500), a nested inner panel, a banner strip.
2. A window: frame with a title strip reading "Splice two parts", empty inside.
3. Buttons, each in four states (normal, hover, pressed, disabled): the main amber button
   "Night 7: fight [Space]"; a plain button "Back [Esc]"; a wide den-action row "Nurse · 2 food".
4. Small pieces: tags "Adult", "Tar Pits", "new", "yours grows", "you have it", "wounded",
   "Lv 3"; three level pips (one, two and three filled); a selected and an unselected option
   button "Auto" / "Wolf Head"; a scrollbar; a text field reading "00000RW".
5. Bars: a long health bar at 70% (green), 35% (gold), 15% (red); a short part-health bar full,
   half, empty; a growth bar with notches.
6. Top bar pieces: "Day 7 of 10"; ten night circles (six green, one red, one ringed gold, two
   empty); three hearts (two full, one empty); a food counter "15 food" with a drumstick icon;
   four footprint icons (three bright, one dim) with "3 moves".
7. Map pieces: a round place medallion in five states (can go there: gold ring; here: gold
   ring with a pointer above; seen; visited: dimmed with a tick; unknown: a question mark),
   and a dotted path in three states (can walk: bright dashes; walked: solid gold; other: dim
   dashes).
8. A tooltip: dark, with a small pointer, reading "Prey · Near" and "1 move · click to look
   closer".
9. One part card, about 300x420: a dark stage at the top with a wolf head on it, the name "Wolf
   Head", three level pips, a paw icon with "Head · Beast", the line "Eats 1 Blood per attack:
   +8 damage" with a red drop, a muted line "Rend: your hits wound enemy parts 20% harder", and
   an amber button "Take".
10. One part row, about 320x62: a small part picture, "Mantis Blades", "Limb · Bug", tag "new".
11. Builder pieces: a socket ring in three states (empty, filled, selected in gold) with the
    label "Head"; a dashed link line; a solid feeding line in red, green and yellow.
12. Typography: the heading face and the text face, each with "Patchwork Beasts 0123456789".
```

---

## The screens that exist in the build

Each of these comes with a screenshot. The block says what the screen is for, what to keep, and
where the look matters most.

### Screen 1: choose your egg

**Attach:** `01-egg.png` **Save as:** `01-egg.png`

```text
Screen 1: choose your egg. The start of a run: three eggs, each gives the creature its body and
one quirk for the whole run. Keep the attached layout and all its words: the title, the
subtitle, three cards in a row, the seed row and the small line under it. 16:9.

Redesign:
- The title "Patchwork Beasts" in the heading typeface, large.
- Each card is one large part card from the kit. On its stage, draw an egg in front of a faint
  silhouette of the body it holds: a pale egg with brown-capped spots (Fungal Trunk), a riveted
  steel egg with a glowing yellow ring (Dynamo Core), a rust-brown furry egg (Bear Body).
- The quirk line of each card sits in a gold-edged label.
- The button "Hatch this egg [1]" is the main amber button on each card. The middle card is
  hovered: gold outline.
- A quiet, dark den behind the cards: a hollow under roots in flat shapes, very low contrast.
```

### Screen 2: metamorphosis and a new habitat

**Attach:** `02-metamorphosis.png` **Save as:** `02-metamorphosis.png`

```text
Screen 2: metamorphosis. The creature has reached a new life stage and the player chooses
where it lives next. Keep the attached layout and words: the headline, the line under it, the
creature in the middle, "Where will it live now?", and two habitat cards with "Move here [1]"
and "Move here [2]". 16:9.

Redesign:
- The headline in gold in the heading typeface. This is the reward moment of the game: behind
  the creature, a flat ring of light and pieces of a cracked shell flying outward in hard-edged
  shapes. Restrained, no glow blur.
- The creature stands on a small stage; its two newly opened sockets are marked by gold rings.
- Each habitat card has a small flat landscape picture across its top, in that habitat's
  colours, then the name, the two rule lines, the kingdom icons, and the amber button.
```

### Screen 3: the day (the main screen)

**Attach:** `03-day.png` **Save as:** `03-day.png`

```text
Screen 3: the day. The main screen of the game: the player spends 4 moves on the map and food
at the den, then fights at night. Keep the attached layout and all words. 16:9. The regions:
- Top bar, full width: day, ten night circles, stage tag, habitat tag; on the right the seed,
  three hearts, food, four footprints and the moves left.
- A slim banner under it: today's event on the left, the habitat's rules on the right.
- Left panel "At your den": action rows with a name and a food cost, each with one line of
  explanation under it; a hint in gold at the bottom.
- Centre, the largest area: the map. The den on the left, places in three columns under the
  headings NEAR, FURTHER OUT, FAR, joined by dotted paths.
- Right panel: the creature's name and quirk tag, the creature on a stage, its three numbers,
  one row per socket with the part's name and level pips, three feeding lines with resource
  icons, and the main button "Night 7: fight [Space]" at the bottom.

Redesign:
- The map is a top-down painting of the habitat in flat hard-edged shapes (here: Tar Pits:
  black glossy pools, half-sunk ribs and rusted gears, cracked earth). Dark and low in
  contrast so the medallions and paths stand out. No creatures and no words on the ground.
- Place medallions and paths exactly as in the kit: the den, three reachable prey with gold
  rings and bright dashed paths from the den, six unknown places with question marks.
- Each den action gets a small icon: a bandage leaf (Mend), a nest (Nurse), two parts joined
  (Splice), a bone (The rival's remains), a paw in a ring (Your creature).
- The right panel's socket rows read as a neat list with small socket icons.
```

### Screen 4: the day, hovering a place

**Attach:** `04-day-tooltip.png` **Save as:** `04-day-tooltip.png`

```text
Screen 4: the same day screen with the mouse over one place on the map. Keep the attached
layout and words. 16:9. Same look as Screen 3.

The only new thing is the tooltip beside the hovered medallion. Design it as the kit's
tooltip, larger: the place's name and distance, a small picture of the wild creature facing
left, its name, one row per part with a tag ("new", "yours grows", "you have it"), and a last
line in gold "1 move · click to look closer". The hovered medallion is slightly larger.
```

### Screen 5: a place, before you go

**Attach:** `05-place.png` **Save as:** `05-place.png`

```text
Screen 5: a place on the map, looked at before spending a move. A window over the dimmed day
screen. Keep the attached layout and words. 16:9. The window:
- Left: the wild creature on a stage, facing left, with its three numbers under it.
- Right: the place's name as the heading, distance and the creature's name, one line of
  explanation, "ITS PARTS" as part rows with tags, "AIM YOUR HITS AT" with option buttons
  ("Auto" selected), then the main button "Hunt · 1 move" and the plain button "Back [Esc]".

Redesign: the kit's window frame; the stage shows a strip of the habitat's ground behind the
creature; each part row uses the kit's part row; the tags are colour-coded (new: green, yours
grows: gold, you have it: grey). The day screen behind is dimmed to about a quarter.
```

### Screen 6: a fight (hunt or night)

**Attach:** `14-fight.png` **Save as:** `06-fight.png`

```text
Screen 6: a fight, played automatically. The player watches to learn why they win or lose.
Keep the attached layout and words. 16:9. The regions:
- The arena, the top two thirds: the player's creature on the left facing right, the opponent
  on the right facing left, both standing on one ground line. Across the top: the title "Night
  7 of 10", and for each fighter a name, "health / max health" and a long health bar (the
  opponent's bar fills from the right).
- On each creature: a short part-health bar beside every outer part (head, back, tail, legs),
  and small counters under the body showing the Blood, Toxin or Charge held there.
- Floating numbers: a white "-39" over the fighter that was just hit, and a red "cut off" where
  a part has just been severed and is spinning away, leaving a clean flat stump.
- Bottom third, three panels: "YOUR PARTS" (one row per part: name, level pips, part health or
  "cut off" in red); "THE FIGHT" (a log of short lines, the player's lines brighter); and on
  the right a large timer "3.4s", one muted line, and the buttons "Pause [P]", "1x [1]",
  "3x [3]", "Skip [Esc]".

Redesign:
- The arena backdrop is the habitat in side view (Tar Pits: tar pools, a rusted wreck and bones
  on the horizon, a dark amber sky) in flat hard-edged layers, darker than the creatures.
- The part-health bars and resource counters are small, crisp and identical in style; a
  resource counter is a tiny tag with the resource's icon and a number.
- Health bars use the kit's long bar with the name plate attached to it.
- The selected speed button has a gold outline.
```

### Screen 7: after a fight

**Attach:** `15-fight-result.png` **Save as:** `07-fight-result.png`

```text
Screen 7: the result of a fight, a window over the dimmed arena. Keep the attached layout and
words. 16:9. The window, top to bottom: the headline ("Victory" in green or "Defeat" in red, in
the heading typeface); one line saying who was beaten and in how many seconds; what grew; food
earned with its breakdown; parts cut off; parts lost (in red); how well each part was fed;
three hearts; and one main button.

Redesign: the kit's window. Each line gets a small icon at its start (a sprout for growth, a
drumstick for food, a blade for cut off, a cracked limb for lost, a drop for feeding). The
headline has a flat laurel of leaves and bones behind it for a win, a cracked shell for a loss.
Show the win version.
```

### Screen 8: pick a part

**Attach:** `08-pick-a-part.png` **Save as:** `08-pick-a-part.png`

```text
Screen 8: pick a part. A window over the dimmed day screen, used whenever the player may keep
one of several parts (a carcass, a trader, a beaten rival's remains). Keep the attached layout
and words, but show THREE cards side by side instead of one, all the same height:
- "Scorpion Tail" · Tail · Bug · "Eats 2 Toxin per attack: +9 damage that ignores armor" ·
  "+2 attack" · "Shell: wounds to it are cut to 70%" · under the card "Goes on your tail."
- "Gorilla Arms" · Limb · Beast · "Eats 2 Blood per attack: +18 damage" · "+3 attack, -10%
  attack speed" · "Rend: your hits wound enemy parts 20% harder for each Beast part you have"
  · under the card "Goes to your reserve."
- "Root Legs" · Limb · Plant · "Eats 1 Charge every second: heals 6" · "+30 health, -5% attack
  speed" · "Seed: as a gene it runs at full pace" · under the card "Goes to your reserve."
Title "The carcass: keep a part". Under each card the main button "Take". Bottom row: "Keep 1."
on the left, the plain button "Leave the rest" on the right. 16:9.

Redesign: the kit's part card, with each card's frame tinted in its kingdom's colour. The
middle card is hovered: gold outline, lifted a few pixels with a hard offset shadow.
```

### Screen 9: your creature (the builder)

**Attach:** `10-builder.png` **Save as:** `09-builder.png`

```text
Screen 9: your creature. Where the player decides which part sits in which socket so that the
parts feed each other. This is the most important screen of the game. Keep the attached layout
and words. 16:9. The regions:
- Top bar: the title, the stage tag, how many grafts are left, and the main button "Back to
  the day [Esc]".
- Left panel "RESERVE": spare parts as rows, grouped under Heads, Bodies, Limbs, Tails, Backs.
  Rows that fit the selected socket have a gold outline.
- Centre: the creature, large, on a dark stage. A ring on each of its six sockets with the
  socket's name (Head, Core, Front, Back, Hind, Tail); thin dashed lines between sockets that
  touch; solid coloured lines where one part really feeds another (red Blood, green Toxin,
  yellow Charge); under each ring, small dots for what the part there makes (filled) and eats
  (hollow). The selected ring is gold.
- Right panel: the selected socket's part (row, what it does, its kingdom trait, part health,
  buttons "Take off" and "Absorb into genome"), then "STATS", "FEEDING" (one entry per
  resource: its state, how much is made and eaten, and a red line where something goes hungry
  or spills), and "GENOME · 0 OF 3".

Redesign:
- The rings, labels and lines must be clear against the creature: rings with a dark backing,
  labels on small tags that never overlap each other or the rings. Draw the creature a little
  smaller than in the screenshot so everything has room.
- The reserve rows use the kit's part row. The group headings are small and quiet.
- The feeding section reads at a glance: a resource icon, a one-word state tag ("balanced" in
  green, "spills" in gold, "starved" in red), then the numbers.
- The genome is a row of three empty round slots.
```

### Screen 10: nurse

**Attach:** `11-nurse.png` **Save as:** `10-nurse.png`

```text
Screen 10: nurse a part. A small window over the dimmed day screen: spend food to give one
part 1 growth. Keep the attached layout and words: the title, one line of explanation, one row
per part (picture, name, "Level 2 · growth 3 of 5", a growth bar, and a button "Nurse · 2
food"), and "Back [Esc]". 16:9.

Redesign: the kit's window and part rows; growth bars with one notch per point of growth; level
pips next to each name; the first row hovered with a gold outline.
```

### Screen 11: splice

**Attach:** `12-splice.png` **Save as:** `11-splice.png`

```text
Screen 11: splice two parts into one hybrid: the body of one, the ability of the other. A
window over the dimmed day screen. Keep the attached layout and words: the title, the two
lines of explanation, three columns ("BODY FROM" as a list, "ABILITY FROM" as a list, "THE
HYBRID" as a part card), then the main button "Splice · 3 food" and "Back [Esc]". 16:9.

Redesign: each list entry is a slim part row with a small picture; the chosen entry in each
list has a gold outline; an entry that cannot be chosen is dim. Between the lists and the
hybrid card, two flat ribbons flow from the chosen entries into the card, so it is plain that
the two become one. The hybrid card is the kit's part card with both kingdoms' icons.
```

### Screen 12: tonight's rival

**Attach:** `13-night.png` **Save as:** `12-night.png`

```text
Screen 12: tonight's rival, shown before the night fight. A large window over the dimmed day
screen. Keep the attached layout and words: the title "Night 7 of 10"; the player's creature
on the left facing right and the rival on the right facing left, each on its own stage with
its name, its three numbers and its list of parts; "VS" between them; under the rival, "AIM
YOUR HITS AT" with option buttons; at the bottom one muted line, the main button "Fight
[Space]" and "Back [Esc]". 16:9.

Redesign: this is the tense moment before the fight. The two stages show the habitat at night
in flat shapes, the player's side slightly warm, the rival's slightly cool. "VS" in the heading
typeface on a horn plate. The rival's name plate carries a small tag "another player's
creature". Everything else from the kit.
```

### Screen 13: the end of a run

**Attach:** `16-run-end.png` **Save as:** `13-run-end.png`

```text
Screen 13: the end of a run. Keep the attached layout and words: the headline, the line with
nights won and the seed, ten night circles, the final creature large on a stage, its name and
stage, its parts with level pips, the main button "New run [Space]" and the plain button "Same
seed again". 16:9.

Redesign: the headline in the heading typeface, gold for a finished run. The creature stands
proudly on a low rock in its last habitat, drawn in flat shapes. The ten circles are larger
here, each on a small bone bead. Calm and final.
```

---

## Screens that are not built yet

No screenshot for these; the block describes the layout. Attach the approved kit instead.

### Screen 14: main menu

**Attach:** `00-kit.png` **Save as:** `14-main-menu.png`

```text
Screen 14: the main menu. No screenshot; use the kit. 16:9.
- Left quarter: the title "Patchwork Beasts" in the heading typeface, and under it a vertical
  list of menu buttons: "Continue", "New run", "Daily run", "Bestiary", "Saved creatures",
  "Run history", "Settings", "Quit". "Continue" is the main amber button with a small line
  under it: "Day 7 of 10 · Adult · Tar Pits". The others are plain buttons.
- The other three quarters: a wide dusk landscape in flat hard-edged layers, and on a rock one
  large creature facing right in near-silhouette, its parts plainly from different kingdoms
  (bear shoulders, a piston leg, mushroom caps along its back, a scorpion tail).
- Bottom left, small and muted: "Today's seed 0000G7K" and a version number.
```

### Screen 15: settings and pause

**Attach:** `00-kit.png` **Save as:** `15-settings.png`

```text
Screen 15: settings, a window (about 1000x680) over a dimmed game screen. No screenshot; use
the kit. 16:9.
- Left column of the window: categories as a vertical list: "Game", "Sound", "Display",
  "Accessibility", "Controls". "Sound" is selected (gold outline).
- Right: rows with a label on the left and a control on the right: sliders "Master", "Music",
  "Effects", "Interface" (each with a number 0 to 100); toggles "Mute when in background".
- Bottom right: the main button "Done" and the plain button "Back [Esc]".
- Also show, to the right of the window, the small pause menu as a second narrow window:
  "Resume [Esc]", "Settings", "Give up this run", "Main menu".
Design a slider, a toggle and a drop-down in the kit's style: these are new components.
```

### Screen 16: bestiary

**Attach:** `00-kit.png` **Save as:** `16-bestiary.png`

```text
Screen 16: the bestiary: every part the player has found, by kingdom. No screenshot; use the
kit. 16:9.
- Top bar: the title "Bestiary", "23 of 84 parts found", and the plain button "Back [Esc]".
- Left panel: the seven kingdoms as rows with icon, name and a count: "Beast 5 / 12",
  "Cold-blood 3 / 12", "Sea 4 / 12", "Bug 3 / 12", "Machine 4 / 12", "Fungus 2 / 12", "Plant
  2 / 12". "Sea" is selected.
- Centre: a grid of 12 square tiles, 4 by 3. Four found parts in colour with their names
  ("Anglerfish Head", "Eel Tail", "Lamprey Mouth", "Pistol Shrimp Claw") and a thin rarity
  frame (grey common, green uncommon, blue rare); eight unfound parts as dark silhouettes
  with "?"; one of them has a gold frame and the word "Mythic".
- Right panel: the hovered part as a full part card from the kit, and under it "Found on day
  3 · worn in 4 runs".
```

### Screen 17: saved creatures and run history

**Attach:** `00-kit.png` **Save as:** `17-saved-creatures.png`

```text
Screen 17: saved creatures: the player's own creatures that other players meet at night. No
screenshot; use the kit. 16:9.
- Top bar: the title "Saved creatures", two tabs "Creatures" (selected) and "Run history",
  and the plain button "Back [Esc]".
- Left panel: filters as option buttons: "All nights", "Nights 1-2", "3-5", "6-8", "9-10".
- Centre: a grid of 8 creature cards, 4 by 2. Each: a small creature on a stage, its name, a
  tag "Night 7", and a small mark: green "won 12" or red "lost 5".
- Right panel: the selected creature large on a stage, its name, stage and habitat, its parts
  as a list with level pips, and the line "Met 17 players · won 12".
```

---

## Sheets that go into the game as they are

These three are cut into pieces, so they must be clean: front-on, nothing overlapping, clear
space around every piece.

### Sheet 18: icons

**Attach:** `00-kit.png` **Save as:** `18-icons.png`

```text
Sheet 18: the icon set. One family of flat icons in the kit's style, each inside its own
square cell on the plain background #14161c, in a tidy grid with clear space between cells,
each icon one colour (white #e8eaf0 unless a colour is given), same line weight, same size,
no labels inside the cells; a small caption under each cell. Square 1:1 image.
Row 1, resources: Blood (red drop), Toxin (green bubble), Charge (yellow bolt).
Row 2, kingdoms: Beast (paw), Cold-blood (scales), Sea (wave), Bug (beetle), Machine (gear),
Fungus (mushroom), Plant (leaf), each in its kingdom colour.
Row 3, sockets: head, body, front legs, hind legs, tail, back, each as a small creature
outline with that part filled in.
Row 4, map places: den (burrow), prey (one paw print), pack (three paw prints), elder (skull
crown), carcass (ribcage), golden carcass (ribcage with a star), shelter (cave), rival's
ground (banner on a rock), unknown (question mark).
Row 5, the day: heart, empty heart, food (drumstick), move (footprint), sun, moon, seed.
Row 6, den actions: mend (bandage leaf), nurse (nest), splice (two parts joined), remains
(bone), trader (pack on a stick), your creature (paw in a ring), genome (helix).
Row 7, fight: hit, critical hit, dodge, stun, spill (splash), cut off (severed joint), grows
back (sprout), tired (drooping eye), wounded (cracked limb), level up (arrow).
Row 8, day events: calm, storm, blood moon, toxic bloom, migration, clear skies, moulting
season, wandering trader, plenty.
```

### Sheet 19: map grounds (one image per habitat)

**Attach:** your accepted `03-day.png` **Save as:** `19-map-<habitat>.png`

```text
Sheet 19: the map ground for the habitat "Tar Pits": black glossy tar pools, half-sunk
ribcages and rusted gears, cracked earth between them. Top-down view, the same style as the
map in the attached screen, but ONLY the ground: no medallions, no paths, no den, no
creatures, no words, no frame, no interface at all. Flat hard-edged shapes, dark and low in
contrast, interesting detail kept to the edges and corners, calmer in the middle where the
markers will sit. Landscape, about 3:2.
```

Send it once per habitat, swapping the name and the description:

| Habitat | Description to paste |
|---------|----------------------|
| Nest | a mossy hollow under great roots, ferns, soft earth, a few eggshells |
| Swamp | green standing water, reeds, rotting logs, lily pads, mud banks |
| Hunting Grounds | dry savanna, tall yellow grass, bare earth trails, scattered bones, one flat-topped tree seen from above |
| Storm Reef | a coral shore, tide pools, wet rock, foam lines, sea wrack |
| Tar Pits | black glossy tar pools, half-sunk ribcages and rusted gears, cracked earth between them |
| Boneyard | pale dust, giant skeletons lying across the ground, skull hollows |
| Overgrowth | dense jungle floor, thick vines linking everything, broad leaves, flowers |

### Sheet 20: arena backdrops (one image per habitat)

**Attach:** your accepted `06-fight.png` **Save as:** `20-arena-<habitat>.png`

```text
Sheet 20: the fight backdrop for the habitat "Tar Pits": tar pools in the middle distance, a
rusted machine wreck and great bones on the horizon, a dark amber sky. Side view, the same
style as the arena in the attached screen, but ONLY the backdrop: no creatures, no bars, no
numbers, no words, no interface. A flat, empty ground strip runs across the whole width and
fills the bottom sixth of the image; its top edge is one straight horizontal line. Three flat
hard-edged layers behind it (far, middle, near), darker and less saturated than a creature
would be, nothing tall in the middle third. Very wide landscape, about 21:9 or the widest you
can make.
```

Use the same table as for sheet 19, described from the side.

---

## If you want a different look

Replace the section "THE LOOK" in Part 1 with one of these, then make the kit again.

**Naturalist's cabinet** (lighter, more paper):

```text
=== THE LOOK: "A NATURALIST'S CABINET" ===
The interface is the working desk of someone who studies these creatures. Flat 2D vector, one
dark ink outline, hard-edged two-tone shading, no gradients, no blur, no photographic texture.
Panels are sheets of warm dark paper pinned to a dark wooden board; part cards are specimen
cards with a small brass pin; tags are handwritten-style labels (still easy to read); buttons
are brass plates, the main one polished gold; bars are glass tubes drawn flat. Headings in a
sturdy old-style serif, everything else in a clean sans-serif. Calm and readable; decoration on
frames and corners only.
```

**Field station** (cleaner, more modern):

```text
=== THE LOOK: "FIELD STATION" ===
The interface is the screen of a biologist's field instrument. Flat 2D vector, thin even
outlines, hard-edged two-tone shading, no gradients, no blur, no glass. Panels are plain dark
plates with a thin lighter rule and small corner ticks, like a measuring grid; part cards are
sample slides; tags are small stamped labels; buttons are flat keys, the main one amber; bars
are ruled gauges with tick marks. Headings in a condensed technical sans-serif, everything
else in a clean humanist sans-serif. Sparse and precise; no ornament.
```

---

## Notes

- The reference screenshots come from the build itself. To make them again after the game
  changes: `godot --path godot -- --refs=1004 --night=7`, then copy `godot/shots/ref/` to
  `design/ui-ref/`.
- If any generated image ships in the game (the kit, icons and backgrounds are the likely
  ones), Steam's content survey asks about AI-generated content. Keep the accepted files
  together in `design/ui-images/` so there is a record of which they are.
