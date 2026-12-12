extends Control
## Art sheet: every body with a spread of parts, to judge the creature drawing on its own.


func setup(_main: Control, _with: Dictionary) -> void:
	var bg := ColorRect.new()
	bg.color = Color("bcd0e0")
	add_child(UI.fill(bg))
	var grid := GridContainer.new()
	grid.columns = 4
	add_child(UI.fill(grid))
	var bodies := ["bear_body", "toad_body", "dynamo_core", "fungal_trunk"]
	var sets := [
		{"head": "wolf_head", "front": "piston_legs", "hind": "piston_legs", "tail": "scorpion_tail"},
		{"head": "cobra_head", "front": "tiger_claws", "hind": "frog_legs", "tail": "eel_tail", "back": "eagle_wings"},
		{"head": "angler_head", "front": "shrimp_claw", "hind": "spider_legs", "tail": "croc_tail", "back": "turtle_shell"},
		{"head": "flytrap_head", "front": "gorilla_arms", "hind": "elephant_legs", "tail": "lizard_tail", "back": "tesla_spines"},
	]
	for row in 4:
		for col in 4:
			var sel: Dictionary = sets[row].duplicate()
			if sel.get("front") == sel.get("hind"):
			sel["core"] = bodies[col]
			var stage := 3 if row > 0 else 2
			var box := CreatureBox.new()
			box.custom_minimum_size = Vector2(470, 262)
			grid.add_child(box)
			var c := Rules.build(sel, {"stage": stage, "apex": "head" if row == 3 else null})
			box.show_creature(c, {"tail": true} if row == 2 and col == 1 else {}, col == 3 and row == 1)
