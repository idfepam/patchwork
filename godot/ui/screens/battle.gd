extends Control
## A fight, played back from its recorded events: a night's fight, or a hunt against each
## member of a pack in turn. The result was decided before this screen opened.

const GROUND_Y := 610.0
const ME_X := 560.0
const FOE_X := 1360.0
const SCALE := 3.0

var main: Control
var run: Run
var mode := "night"          # night | hunt
var me: Dictionary
var foes: Array = []
var fights: Array = []
var place := ""
var hunt_result: Dictionary = {}
var from: Dictionary = {}
var k := 0                   # which fight of the hunt
var t := 0.0
var idx := 0
var speed := 1.0
var paused := false
var playing := false
var quiet := false           # skipping: no motion, no floaters
var views: Array = []
var hp: Array = [0.0, 0.0]
var store: Array = [{}, {}]
var limb: Array = [{}, {}]
var arena: Control
var overlay: Control
var hp_bars: Array = []
var hp_labels: Array = []
var name_labels: Array = []
var log_box: RichTextLabel
var parts_box: VBoxContainer
var part_state := {}   # socket -> the label that says how much of the part is left
var timer_label: Label
var title: Label
var pause_btn: Button
var speed_btns: Array = []
var done := false


func setup(m: Control, with: Dictionary) -> void:
	main = m
	run = m.run
	mode = with.mode
	me = with.me
	from = with.from
	if mode == "night":
		foes = [with.foe]
		fights = [with.res]
	else:
		place = with.place
		hunt_result = with.h
		foes = run.place_of(place).pack
		fights = hunt_result.fights
	speed = float(main.args.get("speed", main.fight_speed))
	_build()
	_start_fight(0)
	Guide.tip(self, "battle")


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = UI.BG
	add_child(UI.fill(bg))
	arena = Arena.new(run.habitat)
	arena.position = Vector2(16, 16)
	arena.size = Vector2(1888, 696)
	add_child(arena)
	for i in 2:
		var v := CreatureView.new()
		v.position = Vector2(ME_X if i == 0 else FOE_X, GROUND_Y)
		v.scale = Vector2(SCALE, SCALE)
		arena.add_child(v)
		views.append(v)
	overlay = Overlay.new(self)
	arena.add_child(UI.fill(overlay))
	# The bone-capped frame round the arena.
	var rim := Panel.new()
	rim.add_theme_stylebox_override("panel", Kit.rim())
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim.position = arena.position - Vector2(4, 4)
	rim.size = arena.size + Vector2(8, 8)
	add_child(rim)
	title = UI.strong("", 32, UI.CREAM)
	title.position = Vector2(0, 14)
	title.size = Vector2(1888, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_outline_color", UI.INK)
	title.add_theme_constant_override("outline_size", 8)
	arena.add_child(title)
	for i in 2:
		var box := UI.vbox(0)
		box.position = Vector2(90 if i == 0 else 1888 - 90 - 660, 50)
		box.size = Vector2(660, 80)
		var top := UI.hbox()
		var plate := PanelContainer.new()
		var psb := UI.box(UI.PANEL, UI.INK, 9, 0, 3)
		psb.content_margin_left = 18
		psb.content_margin_right = 18
		psb.content_margin_top = 2
		psb.content_margin_bottom = 4
		psb.corner_radius_bottom_left = 0
		psb.corner_radius_bottom_right = 0
		plate.add_theme_stylebox_override("panel", psb)
		var nl := UI.strong("", 28, UI.CREAM)
		plate.add_child(nl)
		var hl := UI.label("", 24, UI.TEXT)
		hl.add_theme_color_override("font_outline_color", UI.INK)
		hl.add_theme_constant_override("outline_size", 6)
		hl.size_flags_vertical = Control.SIZE_SHRINK_END
		if i == 0:
			top.add_child(plate)
			top.add_child(UI.spacer())
			top.add_child(hl)
		else:
			top.add_child(hl)
			top.add_child(UI.spacer())
			top.add_child(plate)
		box.add_child(top)
		var bar := W.bar(1, 1, UI.GOOD, Vector2(660, 30), 8)
		bar.from_right = i == 1
		box.add_child(bar)
		arena.add_child(box)
		name_labels.append(nl)
		hp_labels.append(hl)
		hp_bars.append(bar)

	var bottom := UI.hbox(12)
	bottom.position = Vector2(16, 728)
	bottom.size = Vector2(1888, 336)
	add_child(bottom)
	var left := UI.frame(18)
	left.custom_minimum_size = Vector2(500, 0)
	var lv := UI.vbox(6)
	left.add_child(lv)
	lv.add_child(UI.heading("Your parts"))
	parts_box = UI.vbox(3)
	lv.add_child(parts_box)
	bottom.add_child(left)
	var mid := UI.frame(18)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mv := UI.vbox(6)
	mid.add_child(mv)
	mv.add_child(UI.heading("The fight"))
	log_box = RichTextLabel.new()
	log_box.bbcode_enabled = true
	log_box.scroll_following = true
	log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_box.add_theme_font_size_override("normal_font_size", 18)
	log_box.add_theme_font_size_override("bold_font_size", 18)
	log_box.add_theme_color_override("default_color", UI.MUTED)
	mv.add_child(log_box)
	bottom.add_child(mid)
	var right := UI.frame(18)
	right.custom_minimum_size = Vector2(390, 0)
	var rv := UI.vbox(10)
	right.add_child(rv)
	timer_label = UI.strong("0.0s", 46, UI.CREAM)
	rv.add_child(timer_label)
	rv.add_child(UI.wrap("After 25 seconds both fighters tire and take growing damage.", 15))
	rv.add_child(UI.spacer())
	var row := UI.hbox(8)
	pause_btn = UI.button("Pause  [P]")
	pause_btn.custom_minimum_size = Vector2(0, 48)
	pause_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_btn.pressed.connect(_toggle_pause)
	row.add_child(pause_btn)
	for s: float in [1.0, 3.0]:
		var b := UI.button("%dx  [%d]" % [int(s), 1 if s == 1.0 else 3])
		b.custom_minimum_size = Vector2(84, 48)
		b.pressed.connect(func() -> void: _set_speed(s))
		row.add_child(b)
		speed_btns.append(b)
	rv.add_child(row)
	var skip := UI.button("Skip  [Esc]")
	skip.custom_minimum_size = Vector2(0, 48)
	skip.pressed.connect(_skip)
	rv.add_child(skip)
	bottom.add_child(right)
	_set_speed(speed)


func _set_speed(s: float) -> void:
	speed = s
	main.fight_speed = s
	for i in speed_btns.size():
		var on := (i == 0) == (s == 1.0)
		var b: Button = speed_btns[i]
		for state: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, Kit.button("chosen" if on else "plain", state))
		b.add_theme_color_override("font_color", UI.GOLD if on else UI.TEXT)
		b.add_theme_color_override("font_hover_color", UI.GOLD if on else Color.WHITE)


func _toggle_pause() -> void:
	paused = not paused
	pause_btn.text = "Resume  [P]" if paused else "Pause  [P]"


func _who(i: int) -> String:
	return "You" if i == 0 else Rules.name_of(foes[k])


# ---------- playback ----------

func _start_fight(n: int) -> void:
	k = n
	var foe: Dictionary = foes[k]
	var res: Dictionary = fights[k]
	var mine := {}
	var my_hp: float = me.stats.hp
	if k == 0:
		mine = me.limb.duplicate()
		mine.merge(from, true)
	else:
		mine = fights[k - 1].limb[0]
		my_hp = fights[k - 1].hp[0]
	hp = [my_hp, foe.stats.hp]
	limb = [mine.duplicate(), foe.limb.duplicate()]
	store = [{}, {}]
	var gone := {}
	for s: String in Rules.OUTER:
		if me.limb.has(s) and mine.get(s, 0.0) <= 0:
			gone[s] = true
	views[0].modulate.a = 1.0
	views[1].modulate.a = 1.0
	views[0].show_creature(me, gone, false)
	views[1].show_creature(foe, {}, true)
	name_labels[0].text = Rules.name_of(me)
	name_labels[1].text = Rules.name_of(foe)
	if mode == "night":
		title.text = "Night %d of %d" % [run.rank + 1, run.nights()]
	else:
		var p: Dictionary = run.place_of(place)
		title.text = run.place_name(p) + ("  ·  %d of %d" % [k + 1, foes.size()] if foes.size() > 1 else "")
	t = 0.0
	idx = 0
	playing = true
	_refresh()
	if k == 0:
		_log("[b]%s[/b] against [b]%s[/b]." % [Rules.name_of(me), Rules.name_of(foe)])
	else:
		_log("[b]The next one closes in: %s.[/b]" % Rules.name_of(foe))
	if not res.events.is_empty() and quiet:
		_drain()


func _process(delta: float) -> void:
	if not playing or paused or Guide.showing():
		return
	t += delta * speed
	var events: Array = fights[k].events
	while idx < events.size() and events[idx].t <= t:
		_show(events[idx])
		idx += 1
	timer_label.text = "%.1fs" % minf(t, fights[k].time)
	if idx >= events.size():
		_fight_over()


## Show everything that is left at once (Skip).
func _drain() -> void:
	var events: Array = fights[k].events
	while idx < events.size():
		_show(events[idx])
		idx += 1
	timer_label.text = "%.1fs" % fights[k].time
	_fight_over()


func _skip() -> void:
	if done:
		return
	quiet = true
	if playing:
		_drain()


func _fight_over() -> void:
	playing = false
	var res: Dictionary = fights[k]
	if k + 1 < fights.size():
		_log("[b]%s is down.[/b]" % Rules.name_of(foes[k]))
		if quiet:
			_start_fight(k + 1)
		else:
			views[1].fall()
			await get_tree().create_timer(0.9 / speed).timeout
			_start_fight(k + 1)
		return
	done = true
	var loser := 1 if res.winner == 0 else 0
	views[loser].fall()
	if res.winner == -1:
		_log("[b]A draw: it counts as a loss.[/b]")
	if not quiet:
		await get_tree().create_timer(0.9).timeout
	_result()


func _show(e: Dictionary) -> void:
	var who: int = int(e.get("who", 0))
	match e.type:
		"hit":
			_log("%s for [b]%d[/b]%s%s" % ["You hit" if who == 0 else _who(1) + " hits", int(e.dmg), " — a critical hit" if e.crit else "", ", and stuns" if e.stun else ""], who)
			if not quiet:
				views[who].lunge()
				views[1 - who].hit(e.crit)
				_float(1 - who, "-%d" % int(e.dmg), UI.GOLD if e.crit else Color.WHITE, 44 if e.crit else 32, e.get("at"))
		"miss":
			_log("%s" % ("You miss" if who == 0 else _who(1) + " misses"), who)
			if not quiet:
				views[who].lunge()
				_float(1 - who, "dodged", UI.MUTED, 24)
		"spill":
			_log("[color=#%s]%s %s spills from %s %s: -%d[/color]" % [UI.RES_COL[e.res].to_html(false), "Your" if who == 0 else "Its", Rules.RES[e.res], "your" if who == 0 else "its", Rules.SOCKET_NAME[e.socket].to_lower(), int(e.dmg)], who)
			if not quiet:
				views[who].hit(false, UI.RES_COL[e.res])
				_float(who, "spill -%d" % int(e.dmg), UI.RES_COL[e.res], 24, e.socket)
		"sever":
			_log("[b]%s %s is cut off%s[/b]" % ["Your" if who == 0 else _who(1) + "'s", e.part, " (it grows back)" if e.regrows else "!"], who)
			if quiet:
				views[who].gone[e.socket] = true
			else:
				views[who].sever(e.socket)
				_float(who, "cut off", UI.BAD, 28, e.socket)
		"regrow":
			_log("%s %s grows back" % ["Your" if who == 0 else _who(1) + "'s", e.part], who)
			if quiet:
				views[who].gone.erase(e.socket)
			else:
				views[who].regrow(e.socket)
		"reflect":
			_log("%s %d back" % ["You take" if who == 0 else _who(1) + " takes", int(e.dmg)], who)
			if not quiet:
				_float(who, "-%d" % int(e.dmg), UI.BAD, 24)
		"bleed":
			_log("[color=#%s]%s bleeds for %d[/color]" % [UI.ARCH_COL.bleed.to_html(false), "You" if who == 0 else _who(1), int(e.dmg)], who)
			if not quiet:
				_float(who, "bleed -%d" % int(e.dmg), UI.ARCH_COL.bleed, 22)
		"shock":
			_log("[color=#%s]%s shocked for %d by Charge in the core[/color]" % [UI.ARCH_COL.storm.to_html(false), "You are" if who == 0 else _who(1) + " is", int(e.dmg)], who)
			if not quiet:
				_float(who, "shock -%d" % int(e.dmg), UI.ARCH_COL.storm, 22)
		"fatigue":
			if not quiet:
				_float(who, "tired -%d" % int(e.dmg), UI.MUTED, 22)
	hp = e.hp
	store = e.store
	limb = e.limb
	_refresh()


func _refresh() -> void:
	var maxes: Array = [me.stats.hp, foes[k].stats.hp]
	for i in 2:
		hp_bars[i].max_value = maxes[i]
		hp_bars[i].value = maxf(0.0, hp[i])
		var share: float = hp[i] / maxes[i]
		var col: Color = UI.GOOD if share > 0.5 else (UI.GOLD if share > 0.25 else UI.BAD)
		hp_bars[i].col = col
		hp_labels[i].text = "%d / %d" % [int(maxf(0.0, hp[i])), int(maxes[i])]
	if parts_box.get_child_count() == 0:
		for s: String in Rules.SOCKET_IDS:
			if not me.at.has(s):
				continue
			var p: Dictionary = me.at[s]
			var row := UI.hbox(12)
			var nl := UI.label(p.name, 19)
			nl.custom_minimum_size = Vector2(210, 0)
			nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(nl)
			row.add_child(W.Pips.new(int(p.get("level", 1)), 5.5))
			var st := UI.label("", 19, UI.MUTED)
			row.add_child(st)
			part_state[s] = st
			parts_box.add_child(row)
	for s: String in part_state:
		var st: Label = part_state[s]
		if s == "core":
			st.text = ""
			continue
		var left: float = limb[0].get(s, 0.0)
		st.text = "cut off" if left <= 0 else str(int(left))
		st.add_theme_color_override("font_color", UI.BAD if left <= 0 else UI.MUTED)
	overlay.queue_redraw()


func _log(line: String, who: int = -1) -> void:
	var col := UI.TEXT if who == 0 else UI.MUTED
	log_box.append_text("[color=#%s]%s[/color]\n" % [col.to_html(false), UI.tint(line)])


## A number or word that floats up from a fighter (from one of its sockets, if given).
func _float(i: int, text: String, col: Color, px: int, socket: Variant = null) -> void:
	var v: CreatureView = views[i]
	var at: Vector2 = v.position + (v.socket_pos(socket) if socket != null else v.centre()) * SCALE
	var l := UI.strong(text, px + 4, col)
	l.add_theme_color_override("font_outline_color", UI.INK)
	l.add_theme_constant_override("outline_size", 10)
	l.position = at + Vector2(randf_range(-30, 30) - 40, -50)
	arena.add_child(l)
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.8 / speed).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(l, "modulate:a", 0.0, 0.8 / speed).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(l.queue_free)


# ---------- the result ----------

## One line of a result: a picture, then words.
func _line(win: VBoxContainer, icon: String, col: Color, bbcode: String, text_col: Color = UI.TEXT) -> void:
	var row := UI.hbox(18)
	var pic := Icons.rect(icon, 34, col)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pic)
	row.add_child(UI.rich(bbcode, 19, text_col))
	win.add_child(row)


func _result() -> void:
	var win: VBoxContainer
	var button := "Back to the map  [Space]"
	var res: Dictionary = fights[fights.size() - 1]
	if mode == "night":
		run.end_night(fights[0])
		var f: Dictionary = run.last_fight
		win = W.window(self, "", 1000.0)
		var head := UI.strong("Victory" if f.won else ("A draw: it counts as a loss" if f.draw else "Defeat"), 60, UI.GOOD if f.won else UI.BAD)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		win.add_child(head)
		var sub := UI.label("%s %s in %.1f seconds." % ["You beat" if f.won else "You lost to", f.rival, f.time], 21, UI.TEXT)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		win.add_child(sub)
		win.add_child(W.rule())
		if run.grew_line != "":
			_line(win, "regrow", UI.GOOD, run.grew_line)
		if run.income != "":
			_line(win, "food", UI.GOLD, run.income)
		var cut: Array = []
		for s: String in fights[0].severed[1]:
			if not cut.has(foes[0].at[s].name):
				cut.append(foes[0].at[s].name)
		if not cut.is_empty():
			_line(win, "cut", UI.BONE, "You cut off: " + ", ".join(cut) + ".")
		if not f.lost.is_empty():
			_line(win, "wound", UI.BAD, "You lost: " + ", ".join(f.lost) + ". A night's rest heals them.", UI.BAD)
		if f.spilled > 0:
			_line(win, "spill", UI.BAD, "%d of your %d health went to your own spills." % [int(f.spilled), int(f.hp)], UI.BAD)
		var fed: PackedStringArray = []
		for x: Dictionary in fights[0].fed[0]:
			fed.append("[color=#%s]%s fed %d of %d[/color]" % [(UI.GOOD if x.times * 2 >= x.tried else UI.BAD).to_html(false), x.part, x.times, x.tried])
		if not fed.is_empty():
			_line(win, "blood", UI.BAD, " · ".join(fed))
		if f.won and not run.remains.is_empty() and run.phase == "won":
			_line(win, "remains", UI.BONE, "The rival's remains wait at your den tomorrow: one of its parts for 1 food.")
		if run.phase == "over":
			win.add_child(UI.wrap("That was your last life. The run is over.", 20, UI.BAD))
			button = "See the run  [Space]"
		elif run.phase == "champion":
			win.add_child(UI.wrap("That was the last night. The run is finished.", 20, UI.GOLD))
			button = "See the run  [Space]"
		else:
			var lives := UI.hbox(6)
			for i in Run.START_LIVES:
				lives.add_child(Icons.rect("heart", 34, UI.BAD if i < run.lives else Color("3a3f4d")))
			win.add_child(lives)
			button = "Next day  [Space]"
	else:
		run.end_hunt(place, hunt_result)
		win = W.window(self, "", 900.0)
		var head := UI.strong("The hunt is won" if hunt_result.won else "Beaten", 56, UI.GOOD if hunt_result.won else UI.BAD)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		win.add_child(head)
		win.add_child(W.rule())
		_line(win, "regrow" if hunt_result.won else "wound", UI.GOOD if hunt_result.won else UI.BAD, run.spoils)
		_line(win, "move", UI.BONE, "%.1f seconds. You have %d move%s left today." % [res.time, run.moves, "" if run.moves == 1 else "s"], UI.MUTED)
	var b := UI.button(button, true, 26)
	b.custom_minimum_size = Vector2(0, 70)
	b.pressed.connect(_leave)
	win.add_child(b)


func _leave() -> void:
	if not done:
		return
	if mode == "night":
		if run.phase == "over" or run.phase == "champion":
			main.go("end")
			return
		run.next_day()
		main.go("habitat" if run.phase == "habitat" else "day")
	else:
		main.go("day")


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	if Guide.showing() and e.keycode in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
		Guide.close()
		get_viewport().set_input_as_handled()
		return
	match e.keycode:
		KEY_SPACE, KEY_ENTER:
			if done:
				_leave()
			else:
				_toggle_pause()
		KEY_P: _toggle_pause()
		KEY_1: _set_speed(1.0)
		KEY_2, KEY_3: _set_speed(3.0)
		KEY_ESCAPE: _skip()
		_: return
	get_viewport().set_input_as_handled()


## The backdrop: the habitat's painted arena when there is one, else flat bands in its colours.
class Arena extends Control:
	static var _pictures := {}
	var cols: Array
	var picture: Texture2D

	func _init(habitat: Variant) -> void:
		var id: String = habitat if habitat != null else "nest"
		cols = UI.HABITAT_COL.get(id, UI.HABITAT_COL.nest)
		var path := "res://art/ui/arena_%s.png" % id
		if not _pictures.has(path):
			_pictures[path] = load(path) if ResourceLoader.exists(path) else null
		picture = _pictures[path]
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		if picture != null:
			var ts := picture.get_size()
			var k := maxf(size.x / ts.x, size.y / ts.y)
			draw_texture_rect_region(picture, Rect2(Vector2.ZERO, size), Rect2((ts - size / k) / 2.0, size / k))
			return
		var sky: Color = cols[0].darkened(0.5)
		var land: Color = cols[1].darkened(0.3)
		draw_rect(Rect2(Vector2.ZERO, size), sky)
		draw_rect(Rect2(0, size.y * 0.34, size.x, size.y * 0.4), sky.lightened(0.05))
		# Far hills, then the ground with a few flat stones and pools.
		var rnd := Rng.new(7)
		for layer in 2:
			var pts := PackedVector2Array([Vector2(0, size.y)])
			var base := size.y * (0.6 + layer * 0.1)
			var x := 0.0
			while x <= size.x + 120.0:
				pts.append(Vector2(x, base - rnd.f() * (120.0 - layer * 60.0)))
				x += 120.0 + rnd.f() * 120.0
			pts.append(Vector2(size.x, size.y))
			draw_colored_polygon(pts, land.darkened(0.5 - layer * 0.15))
		var top := GROUND_Y - 44.0
		draw_rect(Rect2(0, top, size.x, size.y - top), land)
		draw_rect(Rect2(0, top, size.x, 5), land.lightened(0.1))
		for i in 9:
			var at := Vector2(rnd.f() * size.x, top + 40.0 + rnd.f() * (size.y - top - 50.0))
			draw_set_transform(at, 0.0, Vector2(1.0, 0.25))
			draw_circle(Vector2.ZERO, 50.0 + rnd.f() * 110.0, land.darkened(0.28) if i % 2 else land.lightened(0.05))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Part health and what each socket holds, drawn over the fighters.
class Overlay extends Control:
	const W_BAR := 64.0
	## Where a socket's bar sits, from the socket, in creature-frame units. Legs and the body
	## are lined up under the feet instead.
	const OFF := {"head": Vector2(10, -34), "back": Vector2(0, -46), "tail": Vector2(-26, -22)}

	var screen: Control

	func _init(owner_screen: Control) -> void:
		screen = owner_screen
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		if screen.views.size() < 2 or screen.foes.is_empty():
			return
		var font: Font = UI._font(700)
		var cs: Array = [screen.me, screen.foes[screen.k]]
		for i in 2:
			var c: Dictionary = cs[i]
			var v: CreatureView = screen.views[i]
			var side := -1.0 if v.flip else 1.0
			for s: String in Rules.SOCKET_IDS:
				if not c.at.has(s):
					continue
				var at: Vector2 = v.position + v.socket_pos(s) * SCALE
				if OFF.has(s):
					at += Vector2(OFF[s].x * side, OFF[s].y) * v.k * SCALE
				else:
					at.y = v.position.y + 22.0
				if s != "core":
					var full: float = maxf(1.0, c.limb.get(s, 1.0))
					var left: float = screen.limb[i].get(s, 0.0)
					draw_style_box(UI.box(UI.INK, UI.INK, 6, 0, 0), Rect2(at + Vector2(-W_BAR / 2 - 3, -3), Vector2(W_BAR + 6, 13)))
					if left > 0:
						draw_style_box(UI.box(Color("e3e6ee"), Color("e3e6ee"), 3, 0, 0), Rect2(at + Vector2(-W_BAR / 2, 0), Vector2(maxf(7.0, W_BAR * clampf(left / full, 0.0, 1.0)), 7)))
				# What the socket holds: a count in the resource's colour, white when it is full.
				var held: Dictionary = screen.store[i].get(s, {})
				var shown: Array = Rules.RES_IDS.filter(func(res: String) -> bool: return held.get(res, 0.0) > 0)
				var x := -shown.size() * 33.0 + 3.0
				for res: String in shown:
					var n: float = held[res]
					var col: Color = UI.RES_COL[res]
					var r := Rect2(at + Vector2(x, 16), Vector2(60, 32))
					draw_style_box(UI.box(Color("12141b"), UI.INK, 8, 0, 0), r.grow(3))
					draw_style_box(UI.box(Color("12141b"), col, 6, 0, 2), r)
					draw_texture_rect(Icons.texture(res), Rect2(r.position + Vector2(6, 5), Vector2(22, 22)), false, Icons.tint(res, col))
					draw_string(font, r.position + Vector2(28, 24), str(int(n)), HORIZONTAL_ALIGNMENT_CENTER, 28, 20, Color.WHITE if n >= c.cap[s] else col)
					x += 66.0
