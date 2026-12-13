extends Control
## Art studio: the parts of the batch being drawn, worn by every body, on the game's dark stage.
## Run: godot --path godot -- --screen=studio --shot=studio   (add --zoom=1 for close-ups)

const BODIES := ["pitcher_body", "fungal_trunk", "bear_body", "dynamo_core"]
## Each row is one creature, worn by each of the four bodies in turn.
const SETS := [
	{"head": "chili_head", "front": "nettle_arms", "hind": "mangrove_roots", "tail": "dandelion_tail", "back": "rose_thorns"},
	{"head": "death_cap_head", "front": "ivy_arms", "hind": "coral_fungus_legs", "tail": "turkey_tail", "back": "lions_mane"},
	{"head": "chili_head", "front": "chicken_fungus_arms", "hind": "coral_fungus_legs", "tail": "stinkhorn_tail", "back": "lions_mane"},
]


func setup(m: Control, _with: Dictionary) -> void:
	var zoom: bool = m.args.has("zoom")
	var bg := ColorRect.new()
	bg.color = UI.BG
	add_child(UI.fill(bg))
	var grid := GridContainer.new()
	grid.columns = 2 if zoom else 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(UI.fill(grid))
	var rows: Array = SETS.slice(0, 2) if zoom else SETS.slice(int(m.args.get("from", "0")), int(m.args.get("from", "0")) + 3)
	var cols: Array = BODIES.slice(0, 2) if zoom else BODIES
	for sel: Dictionary in rows:
		for body: String in cols:
			var s: Dictionary = sel.duplicate()
			s["core"] = body
			var c := Rules.build(s, {"stage": 3})
			grid.add_child(W.creature_stage(c, Vector2(948, 526) if zoom else Vector2(468, 350), "ground", "tar"))
