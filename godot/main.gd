extends Control
## The game's root: holds the run and shows one screen at a time.
## For checking the screens without a person, run with user arguments after "--":
##   --tour[=seed]   plays a seeded run through every screen and saves a picture of each to shots/
##   --refs[=seed] --night=N   plays to day N like a careful player, then saves every screen of
##                   that day to shots/ref/ (the layouts the interface art is drawn over)
##   --clicks        drives the screens with the mouse and keyboard and prints what worked
##   --shot=<name>   saves one picture of the first screen (with --screen=<name>, and --egg=N to
##                   start the run with that egg)

const SCREENS := {
	"menu": "res://ui/screens/menu.gd",
	"egg": "res://ui/screens/egg.gd",
	"day": "res://ui/screens/day.gd",
	"battle": "res://ui/screens/battle.gd",
	"builder": "res://ui/screens/builder.gd",
	"habitat": "res://ui/screens/habitat.gd",
	"end": "res://ui/screens/end.gd",
	"sheet": "res://ui/screens/sheet.gd",
	"studio": "res://ui/screens/studio.gd",
}

var run: Run
var screen: Control
var args := {}
var fight_speed := 1.0


func _ready() -> void:
	theme = UI.theme()
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	run = Run.new()
	# Tips would cover the screens and catch clicks while the game drives itself.
	Guide.enabled = not (args.has("tour") or args.has("refs") or args.has("clicks") or args.has("shot"))
	if args.has("tips"):  # pictures of the tips: show them all, remember nothing
		Guide.enabled = true
		Guide.persist = false
	if args.has("tour"):
		await Tour.new(self).play(int(args.tour) if args.tour != "1" else 2024)
		get_tree().quit()
		return
	if args.has("refs"):
		await Tour.new(self).refs(int(args.refs) if args.refs != "1" else 1004, int(args.get("night", "7")))
		get_tree().quit()
		return
	if args.has("clicks"):
		await Tour.new(self).clicks()
		get_tree().quit()
		return
	run.new_run(Rng.parse_seed(args.seed) if args.has("seed") else -1, "entered" if args.has("seed") else "random")
	if args.has("egg"):
		run.pick_egg(int(args.egg))  # for pictures: start the run with this egg
	if not args.has("shot"):
		Settings.apply()
	fight_speed = Settings.fight_speed
	go(args.get("screen", "menu"))
	if args.has("shot"):
		await get_tree().create_timer(0.6).timeout
		await shot(args.shot)
		get_tree().quit()


func go(screen_name: String, with: Dictionary = {}) -> void:
	if screen != null:
		screen.queue_free()
	screen = Control.new()
	screen.set_script(load(SCREENS[screen_name]))
	screen.name = screen_name
	UI.fill(screen)
	add_child(screen)
	screen.call("setup", self, with)


## Saves what is on screen to shots/<name>.png.
func shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://shots/%s.png" % shot_name)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)


## Plays one day and night by itself and takes a picture of every screen on the way.
class Tour extends RefCounted:
	var main: Control
	var run: Run
	var n := 0

	func _init(m: Control) -> void:
		main = m
		run = m.run

	func snap(what: String, wait: float = 0.5) -> void:
		await main.get_tree().create_timer(wait).timeout
		n += 1
		await main.shot("%02d-%s" % [n, what])
		print("shot ", n, " ", what)

	func play(seed_value: int) -> void:
		run.new_run(seed_value, "entered")
		main.go("egg")
		await snap("egg")
		run.pick_egg(0)
		main.go("day")
		await snap("day-start")
		# Look at the first place with a creature in it, then hunt it.
		var first := ""
		for id: String in run.land.den:
			if run.place_of(id).has("pack") and first == "":
				first = id
		if first == "":
			first = run.land.den[0]
		main.screen.map.hover = first
		main.screen._on_hover(first)
		await snap("day-hover", 0.2)
		main.screen._on_place(first)
		await snap("place")
		if run.place_of(first).has("pack"):
			main.screen._go(first)
			await snap("hunt-fight", 1.6)
			main.screen._skip()
			await snap("hunt-result", 0.4)
			main.screen._leave()
		else:
			main.screen._go(first)
		await snap("day-after-hunt")
		if not run.offer.is_empty():
			while not run.offer.is_empty():
				run.pick(run.offer[0].id)
			main.go("day")
			await snap("day-after-offer")
		# Keep travelling while there are moves, taking what is offered.
		var guard := 0
		while run.moves > 0 and not run.hunt_over and guard < 6:
			guard += 1
			var next := ""
			for id: String in run.links_of(run.at):
				if id != "den" and run.can_go(id) and next == "":
					next = id
			if next == "":
				break
			if run.place_of(next).has("pack"):
				var h := run.start_hunt(next)
				run.end_hunt(next, h)
				run.phase = "day"
			else:
				run.walk_to(next)
			if not run.offer.is_empty() and guard == 1:
				main.go("day")
				await snap("offer")
			while not run.offer.is_empty():
				run.pick(run.offer[0].id)
		main.go("day")
		await snap("day-end")
		main.go("builder")
		await snap("builder")
		var open: Array = Rules.STAGES[run.stage].sockets
		main.screen.click_socket("head" if run.me.at.has("head") else open[0])
		await snap("builder-socket")
		main.go("day")
		if not run.nurseable().is_empty():
			main.screen._nurse_window()
			await snap("nurse")
			main.screen._close()
		main.screen._night_window()
		await snap("night")
		main.screen._fight()
		await snap("fight-start", 1.2)
		await snap("fight-mid", 2.5)
		main.screen._skip()
		await snap("fight-result", 0.4)
		main.screen._leave()
		await snap("next-day")
		# Run the rest without the screens to reach a metamorphosis and the end.
		var seen_habitat := false
		var steps := 0
		while run.phase != "over" and run.phase != "champion" and steps < 40:
			steps += 1
			if run.phase == "habitat":
				if not seen_habitat:
					seen_habitat = true
					main.go("habitat")
					await snap("habitat")
				run.pick_habitat(run.hab_offer[0])
			elif run.phase == "day":
				run.end_night(run.start_night())
			else:
				run.next_day()
		main.go("end")
		await snap("end")

	# ---- the same screens driven by the mouse and keyboard, to prove the input works ----

	func _mouse(at: Vector2, press: bool = false) -> void:
		var xf: Transform2D = main.get_viewport().get_final_transform()
		var move := InputEventMouseMotion.new()
		move.position = xf * at
		move.global_position = move.position
		Input.parse_input_event(move)
		await main.get_tree().process_frame
		await main.get_tree().process_frame
		if press:
			for down: bool in [true, false]:
				var b := InputEventMouseButton.new()
				b.button_index = MOUSE_BUTTON_LEFT
				b.pressed = down
				b.position = xf * at
				b.global_position = b.position
				Input.parse_input_event(b)
				await main.get_tree().process_frame
				await main.get_tree().process_frame

	func _key(code: Key) -> void:
		for down: bool in [true, false]:
			var e := InputEventKey.new()
			e.keycode = code
			e.physical_keycode = code
			e.pressed = down
			Input.parse_input_event(e)
			await main.get_tree().process_frame
			await main.get_tree().process_frame

	func _button(root: Node, starts: String) -> Button:
		for b: Node in root.find_children("*", "Button", true, false):
			if b.text.begins_with(starts) and b.is_visible_in_tree():
				return b
		return null

	func _check(what: String, ok: bool) -> void:
		print("ok   " if ok else "FAIL ", what)

	func clicks() -> void:
		run.new_run(2024, "entered")
		main.go("egg")
		await main.get_tree().create_timer(0.4).timeout
		var hatch := _button(main.screen, "Hatch this egg  [2]")
		await _mouse(hatch.global_position + hatch.size / 2.0, true)
		_check("clicking an egg starts day 1", main.screen.name == "day" and run.phase == "day")
		await main.get_tree().create_timer(0.3).timeout
		var day: Control = main.screen
		var first: String = run.land.den[0]
		for id: String in run.land.den:
			if run.place_of(id).has("pack"):
				first = id
				break
		var at: Vector2 = day.map.global_position + day.map.pos_of(first)
		await _mouse(at)
		_check("hovering a place shows its tooltip", day.tip != null and day.map.hover == first)
		await _mouse(at, true)
		_check("clicking a place opens its window", day.win != null and day.win_kind == "place")
		await _key(KEY_ESCAPE)
		_check("Esc closes the window", day.win == null)
		await _mouse(at, true)
		var go := _button(day, Run.GO[run.place_of(first).kind])
		var moves := run.moves
		await _mouse(go.global_position + go.size / 2.0, true)
		_check("the Hunt / Go button spends a move", run.moves == moves - 1)
		await main.get_tree().create_timer(0.5).timeout
		if main.screen.name == "battle":
			await _key(KEY_3)
			_check("3 sets the fight to triple speed", main.fight_speed == 3.0)
			await _key(KEY_ESCAPE)
			await main.get_tree().create_timer(0.3).timeout
			_check("Esc skips to the result", main.screen.done)
			await _key(KEY_SPACE)
			await main.get_tree().create_timer(0.3).timeout
			_check("Space returns to the map", main.screen.name == "day")
		while not run.offer.is_empty():
			var take := _button(main.screen, "Take")
			var left := run.offer.size()
			await _mouse(take.global_position + take.size / 2.0, true)
			await main.get_tree().create_timer(0.2).timeout
			_check("Take keeps a part", run.offer.size() < left)
		await _key(KEY_C)
		await main.get_tree().create_timer(0.3).timeout
		_check("C opens the builder", main.screen.name == "builder")
		await _mouse(main.screen.centre.global_position + main.screen.socket_at("core"), true)
		await main.get_tree().create_timer(0.2).timeout
		_check("clicking a socket ring selects it", main.screen.active == "core")
		await _key(KEY_ESCAPE)
		await main.get_tree().create_timer(0.3).timeout
		_check("Esc returns to the day", main.screen.name == "day")
		await _key(KEY_SPACE)
		_check("Space opens tonight's rival", main.screen.win_kind == "night")
		await _key(KEY_SPACE)
		await main.get_tree().create_timer(0.3).timeout
		_check("Space again starts the fight", main.screen.name == "battle" and main.screen.mode == "night")
		await _key(KEY_ESCAPE)
		await main.get_tree().create_timer(0.3).timeout
		await _key(KEY_SPACE)
		await main.get_tree().create_timer(0.3).timeout
		_check("after the night comes day 2", main.screen.name == "day" and run.rank == 1 and run.day == 2)
		_check("the run's books balance", run.check().is_empty())

	# ---- reference pictures of every screen, from the middle of a run ----

	## One step of a plain, sensible player. Returns false when the day is ready for its night.
	func _bot_step() -> bool:
		if not run.offer.is_empty():
			run.pick(run.offer[0].id)
			return true
		var goals: Array = run.links_of(run.at).filter(func(id: String) -> bool: return id != "den" and run.can_go(id) and not run.visited.has(id))
		if not goals.is_empty():
			var p: Dictionary = run.place_of(goals[0])
			if p.has("pack"):
				run.end_hunt(p.id, run.start_hunt(p.id))
				run.phase = "day"
			else:
				run.walk_to(p.id)
			return true
		if not run.wounds.is_empty() and run.food >= Run.COST.mend:
			run.mend()
		if not run.remains_left().is_empty() and run.food >= Run.COST.remains:
			run.visit_remains()
			return true
		return false

	func ref(what: String, wait: float = 0.5) -> void:
		await main.get_tree().create_timer(wait).timeout
		n += 1
		await main.shot("ref/%02d-%s" % [n, what])
		print("ref ", n, " ", what)

	func refs(seed_value: int, night: int) -> void:
		run.new_run(seed_value, "entered")
		main.go("egg")
		await ref("egg")
		run.pick_egg(0)
		var habitat_shown := false
		var guard := 0
		while guard < 400 and not (run.phase == "day" and run.rank == night - 1):
			guard += 1
			if run.phase == "over" or run.phase == "champion":
				print("the run ended on night ", run.rank + 1, ": try another seed")
				return
			if run.phase == "habitat":
				if not habitat_shown and run.stage >= 2:
					habitat_shown = true
					main.go("habitat")
					await ref("metamorphosis")
				run.pick_habitat(run.hab_offer[0])
			elif run.phase == "won" or run.phase == "lost":
				run.next_day()
			elif not _bot_step():
				run.end_night(run.start_night())
		# The day itself: the map, a place, a hunt and what it brings.
		main.go("day")
		await ref("day")
		var goal := ""
		for want: String in ["elder", "pack", "prey"]:
			for id: String in run.land.den:
				if goal == "" and run.place_of(id).kind == want:
					goal = id
		if goal != "":
			main.screen.map.hover = goal
			main.screen._on_hover(goal)
			await ref("day-tooltip", 0.2)
			main.screen._on_place(goal)
			await ref("place")
			main.screen._go(goal)
			await ref("hunt", 2.6)
			main.screen._skip()
			await ref("hunt-result", 0.4)
			main.screen._leave()
		var offered := false
		guard = 0
		while guard < 12:
			guard += 1
			if not run.offer.is_empty() and not offered:
				offered = true
				main.go("day")
				await ref("pick-a-part")
			if not _bot_step():
				break
		main.go("day")
		await ref("day-late")
		main.go("builder")
		main.screen.click_socket("head")
		await ref("builder")
		main.go("day")
		if not run.nurseable().is_empty():
			main.screen._nurse_window()
			await ref("nurse")
			main.screen._close()
		var ids := run.spliceable()
		for a: String in ids:
			for b: String in ids:
				if main.screen.splice_a == "" and Rules.can_splice(Rules.part(a), Rules.part(b)):
					main.screen.splice_a = a
					main.screen.splice_b = b
		if main.screen.splice_a != "":
			main.screen._splice_window()
			await ref("splice")
			main.screen._close()
		main.screen._night_window()
		await ref("night")
		main.screen._fight()
		await ref("fight", 3.4)
		main.screen._skip()
		await ref("fight-result", 0.4)
		main.screen._leave()
		if main.screen.name == "day":
			main.screen._pause_window()
			await ref("pause")
			main.screen._close()
			main.screen.win = Settings.window(main.screen, main, main.screen._close)
			await ref("settings")
			main.go("menu")
			await ref("main-menu")
		run.phase = "champion"
		main.go("end")
		await ref("run-end")
