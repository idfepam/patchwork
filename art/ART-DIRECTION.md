# Art direction brief: Patchwork Beasts

Status: **proposed, not yet approved.** Sections marked DONE describe what the game's drawing
code already does. Sections marked TO DO are rules no part follows yet. Nothing here is final
until the owner has looked at the art sheet (`index.html?sheet`) and said yes.

Update 2026-12-12: every outer part now has a drawing to this brief: the first four in `art/figma-export/redraw-1/`, the other 23 in `art/figma-export/redraw-2/` (four batches, also on their own boards in the Figma file). All are proposals until the owner approves them. The game checks them on every body with `godot --path godot -- --screen=studio`.


## Game frame

- Player fantasy: you grow one animal out of parts that were never meant to share a body, and
  it looks like it was born that way.
- Core verbs: attach a part, move a part, fuse two parts, watch it fight.
- Engine and renderer: plain web page, creatures drawn as SVG by code (`drawCreature` in
  `index.html`). No image files.
- Target platforms: desktop browser now; Steam on PC is the plan.
- Camera/view/facing: flat side view. Every creature is drawn facing right; the rival is
  mirrored.
- Native viewport and common display scale: 1920x1080, playable down to 1280x720.
- Typical asset size on screen: a whole creature is about 250x175 px in a fight. A single part
  is 40 to 90 px across. Every decision below is judged at that size.

## Visual system

### One animal, not six stickers (DONE)

These four rules are what make a mix read as one creature. They apply to every part.

1. **One outline.** No part has an outline of its own. One dark line is drawn around the whole
   silhouette, in the body's ink colour.
2. **One skin at the joints: a cuff, never a blend.** (Decided by the owner on 2026-12-11,
   who found the soft joins "blurry at the connections, not nice, not realistic".) Where a part
   meets the body, a flat flap of the body's skin, the cuff, laps over the part's root and ends
   in a hard edge. Nothing is blurred, faded or see-through: no colour fade up the part, no
   soft flesh fill, no gradient light, and far-side limbs are solid and darker. Each body
   brings its own cuff edge (Bear: fur teeth, Toad: smooth lip, Dynamo: bolted plate, Fungal
   Trunk: scalloped frill). Bodies have real anatomy (haunch, shoulder, belly), not an oval.
   Drafts: `art/figma-export/cuff-bodies/`. The game still draws the old soft joins
   (colour fade, flesh fill, 55% far limbs in `drawCreature`); that code is not yet changed.
3. **One light.** Light comes from above. It is applied once, over the finished animal, never
   painted into a part.
4. **One ground.** A single shadow under the whole animal; feet sit on the same line.

### The joint contract (DONE as geometry, TO DO as drawing)

Each socket has a fixed joint point and a mound size. A part is drawn so that its root, the
end that grows out of the body, sits on that point and is no wider than the mound.

Since 2026-12-11 a part sits only where it grows (limbs on either pair of legs), so a part needs a joint drawing for its own socket only, and a limb for two. The pictures of parts away from home are gone from the art sheet.

| Socket | Joint (x, y) | Mound (w, h) | Body skin runs up |
|--------|--------------|--------------|-------------------|
| head   | 168, 82      | 15 x 14      | 20 px |
| front  | 160, 98      | 13 x 13      | 24 px |
| hind   | 94, 98       | 13 x 13      | 24 px |
| tail   | 84, 93       | 14 x 11      | 28 px |
| back   | 125, 88      | 22 x 6       | 24 px |

Rules for redrawn parts:

- **Root first.** Every part starts with a neck, shoulder, hip or stalk at least 12 px long
  that is plain and tapers into the joint. The part's own character begins after the root.
  Faces, claws, eyes and markings never sit within 14 px of the joint.
- **A part must work in any outer socket.** A head on the tail socket hangs from its neck; a
  leg on the back stands up like a spine. So no part may rely on touching the ground or on
  being upright to make sense.
- **Size by weight.** A part's drawn area follows its health: the heaviest part is at most
  twice the area of the lightest in the same socket.

### A style for each kingdom (TO DO)

This is the answer to "each part needs its own designed look". A part is recognised by its
kingdom's material first and its animal second. Each kingdom gets one shape language, one
surface and one accent colour, so a player reads "that is a Machine tail" at a glance.

| Kingdom | Shape language | Surface cue | How it joins the body | Accent |
|---------|----------------|-------------|-----------------------|--------|
| Beast | heavy wedges, blunt curves | short fur ticks along the top edge | fur thins out into the body skin | warm rust `#c8743a` |
| Cold-blood | long S-curves, pointed ends | rows of scale dots, pale belly band | scales shrink to nothing at the root | moss `#7fa23c` |
| Sea | soft drops, trailing ribbons | wet highlight stripe, see-through fins | a smooth collar, like a gill fold | teal `#3aa6b9` |
| Bug | thin segments, sharp angles | hard plates with one bright edge | a ball joint between two plates | amber `#d9a21b` |
| Machine | straight edges, circles, rivets | flat metal, one seam line per part | a bolted ring; body skin grows over its edge | steel blue `#7d8a99` |
| Fungus | domes, stalks, gills | matte, spotted | root threads spread onto the body | bone `#d8c9a8` |
| Plant | leaves, tendrils, thorns | veins, a darker underside | a woody stem with bark at the root | leaf `#4f9a4a` |

Exact swatches are proposals; the body colours in the table below are the ones in the game.

- Value structure: creature mid-tones on a dark stage. The body is the middle value; parts may
  go one step lighter or darker, never both in one part.
- Palette roles: body skin (from the body part), kingdom accent (from the table), resource
  colours (Blood red, Toxin green, Charge yellow) are reserved for things that make or eat
  that resource, so the feeding rules can be read from the picture.
- Body skins in the game: Bear `#8a5a3b`, Toad `#6f8f3a`, Dynamo `#7d8a99`, Fungal Trunk
  `#d8c9a8`.
- Edge/line treatment: flat fills. The single outline is 1.6 px. Inside lines are 1 px, in the
  part's own darker shade, and at most five per part.
- Detail density: three levels only: silhouette, one inner shape, one accent. Nothing smaller
  than 2 px, because it vanishes at fight size.
- Motion character: weighty. Squash from the feet on a hit, lunge on an attack, a slow drop on
  death. No idle bobbing until parts are redrawn.
- Explicit exclusions: gradients inside a part, a part's own shadow or highlight, text or
  symbols on a part, gore, real brand or character likenesses, outlines per part.

## Technical contract

- Asset dimensions: each part is drawn in the 260x180 creature frame, around its joint point.
- Alpha/background: vector, no background.
- Anchor: the joint point of its home socket (table above). Bodies anchor at 125, 97.
- Filtering/compression: none (vector). If the game moves to an engine, export each part at
  4x (1040x720 frame) with the joint point recorded in the manifest.
- Naming: the part id from `game.js` (`wolf_head`). One entry per part in
  `art/asset-manifest.json`.
- Source record: every part so far was written as SVG code by an AI assistant in this project,
  with no image generator and no outside source. That is recorded per part because Steam's
  content survey asks about AI-made content that ships with the game.

## Visual target

- Approved seed: **none yet.** Proposed first target: Bear Body with Wolf Head (Beast on
  Beast, the easy case) and with Scorpion Tail and Piston Legs (the hard case: three
  kingdoms). Redraw those four parts to this brief, judge them on the art sheet, then do the
  other 26.
- Do / don't: do let the body's skin climb the part; don't draw a part that looks finished on
  its own white background.
- Native-scale check: `index.html?sheet` shows every part on every body, parts in the wrong
  socket, and twelve mixes, all at fight size.
- Approval owner/date: the project owner, pending.
