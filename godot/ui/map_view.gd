class_name MapView
extends Control
## The day's map: the den on the left, places at three distances joined by paths.
## What a place holds is drawn only once it is in sight. Emits place_chosen when one is clicked.

signal place_chosen(id: String)
signal place_hovered(id: String)

const R := 42.0
const KIND_COL := {
	"prey": Color("7fa23c"), "pack": Color("c8743a"), "elder": Color("b06fd6"), "carcass": Color("c9b78f"),
	"rest": Color("3aa6b9"), "rival": Color("e0575b"), "den": Color("f5b942"),
}

var run: Run
var hover := ""
var _ground: W.Backdrop
var _edge := UI.box(Color(0, 0, 0, 0), UI.INK, 0, 0, 4)
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func pos_of(id: String) -> Vector2:
	if id == "den":
		return Vector2(size.x * 0.085, size.y * 0.5)
	var p: Variant = run.place_of(id)
	if p == null:
		return Vector2.ZERO
	return Vector2(size.x * (p.x + 0.02), 70.0 + (size.y - 150.0) * p.y)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _place_at(at: Vector2) -> String:
	if run.land == null:
		return ""
	for p: Dictionary in run.land.places:
		if pos_of(p.id).distance_to(at) <= R + 6.0:
			return p.id
	if pos_of("den").distance_to(at) <= R + 10.0:
		return "den"
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var id := _place_at(e.position)
		if id != hover:
			hover = id
			place_hovered.emit(id)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if id != "" else Control.CURSOR_ARROW
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var id := _place_at(e.position)
		if id != "":
			place_chosen.emit(id)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and hover != "":
		hover = ""
		place_hovered.emit("")


func _draw() -> void:
	if run == null or run.land == null:
		return
	if _ground == null:
		_ground = W.Backdrop.new("ground", run.habitat)
		_ground.whole = true
		_ground.patch_seed = run.seed_value + run.day
		_ground.show_behind_parent = true
		add_child(UI.fill(_ground))
	# Distance bands.
	var font: Font = UI._font(600)
	var layers: int = int(run.land.get("layers", 3))
	for col in layers:
		var xs: Array = run.land.places.filter(func(p: Dictionary) -> bool: return int(p.col) == col).map(func(p: Dictionary) -> float: return p.x)
		if xs.is_empty():
			continue
		var mean := 0.0
		for v: float in xs:
			mean += v
		var x := size.x * (mean / xs.size() + 0.02)
		var name: String = (Run.DIST4 if layers == 4 else Run.DIST)[col]
		draw_string_outline(font, Vector2(x - 120, 38), name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 240, 16, 6, Color(0, 0, 0, 0.5))
		draw_string(font, Vector2(x - 120, 38), name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 240, 16, Color(1, 1, 1, 0.7))
	# Paths.
	var drawn := {}
	var all: Array = ["den"] + run.land.places.map(func(p: Dictionary) -> String: return p.id)
	for a: String in all:
		for b: String in run.links_of(a):
			var key := a + ">" + b if a < b else b + ">" + a
			if drawn.has(key):
				continue
			drawn[key] = true
			var walked := false
			for i in run.steps.size() - 1:
				if (run.steps[i] == a and run.steps[i + 1] == b) or (run.steps[i] == b and run.steps[i + 1] == a):
					walked = true
			var open: bool = (a == run.at and run.can_go(b)) or (b == run.at and run.can_go(a))
			var pa := pos_of(a)
			var pb := pos_of(b)
			if walked:
				draw_line(pa, pb, UI.INK, 10.0, true)
				draw_line(pa, pb, UI.GOLD.darkened(0.15), 6.0, true)
			elif open:
				draw_dashed_line(pa, pb, UI.INK, 9.0, 16.0, true, true)
				draw_dashed_line(pa, pb, Color(1.0, 0.88, 0.3).lerp(Color(1, 0.97, 0.8), 0.5 + 0.5 * sin(_t * 4.0)), 5.0, 16.0, true, true)
			else:
				draw_dashed_line(pa, pb, Color(0.72, 0.74, 0.8, 0.5), 3.5, 11.0, true, true)
	# The den and the places.
	draw_style_box(_edge, Rect2(Vector2.ZERO, size))
	_medallion("den", "den", "Your den", true, false)
	for p: Dictionary in run.land.places:
		var seen := run.in_sight(p.id)
		var icon: String = p.kind
		if p.get("surprise") == "golden":
			icon = "golden"
		_medallion(p.id, icon if seen else "fog", run.place_name(p) if seen else "Unknown", seen, run.visited.has(p.id))


func _medallion(id: String, icon: String, title: String, seen: bool, done: bool) -> void:
	var at := pos_of(id)
	var here := run.at == id
	var can := run.can_go(id)
	var kind: String = "den" if id == "den" else run.place_of(id).kind
	var col: Color = KIND_COL.get(kind, UI.MUTED) if seen else Color("59627a")
	if id != "den" and run.place_of(id).get("surprise") == "golden" and seen:
		col = UI.GOLD
	var r := R + (4.0 if hover == id else 0.0)
	if can:
		draw_circle(at, r + 12.0 + 3.0 * sin(_t * 4.0), Color(UI.GOLD, 0.3))
	# Ink, a ring, ink again, then the face.
	var ring: Color = UI.GOLD if (here or can) else (col.darkened(0.2) if seen and not done else Color("3a4257"))
	var face: Color = col.darkened(0.68) if seen else Color("1c2030")
	if done:
		face = Color("232838")
	draw_circle(at + Vector2(0, 5), r + 6.0, Color(0, 0, 0, 0.45))
	draw_circle(at, r + 6.0, UI.INK)
	draw_circle(at, r + 3.0, ring)
	draw_circle(at, r - 2.0, UI.INK)
	draw_circle(at, r - 4.5, face)
	draw_arc(at, r - 9.0, PI * 1.05, PI * 1.6, 16, Color(1, 1, 1, 0.1), 3.0, true)
	var isz := Vector2(46, 46)
	if done and id != "den":
		draw_texture_rect(Icons.texture("check", 48), Rect2(at - isz / 2.0, isz), false, Color("8b94aa"))
	else:
		var tint: Color = col.lightened(0.3) if seen else Color("8b94aa")
		draw_texture_rect(Icons.texture(icon, 48), Rect2(at - isz / 2.0, isz), false, Icons.tint(icon, tint))
	var font: Font = UI._font(600)
	var label_col := UI.TEXT if seen else Color("b4bacb")
	if done:
		label_col = UI.MUTED
	draw_string_outline(font, at + Vector2(-110, r + 30), title, HORIZONTAL_ALIGNMENT_CENTER, 220, 18, 7, Color(0, 0, 0, 0.7))
	draw_string(font, at + Vector2(-110, r + 30), title, HORIZONTAL_ALIGNMENT_CENTER, 220, 18, label_col)
	if here:
		# You are here.
		var tip := at + Vector2(0, -r - 12 + 3.0 * sin(_t * 3.0))
		draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 3), tip + Vector2(-15, -22), tip + Vector2(15, -22)]), UI.INK)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-11, -18), tip + Vector2(11, -18)]), UI.GOLD)
