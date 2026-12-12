class_name MapView
extends Control
## The day's map: the den on the left, places at three distances joined by paths.
## What a place holds is drawn only once it is in sight. Emits place_chosen when one is clicked.

signal place_chosen(id: String)
signal place_hovered(id: String)

const R := 40.0
const KIND_COL := {
	"prey": Color("7fa23c"), "pack": Color("c8743a"), "elder": Color("b06fd6"), "carcass": Color("c9b78f"),
	"rest": Color("3aa6b9"), "rival": Color("e0575b"), "den": Color("f5b942"),
}

var run: Run
var hover := ""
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
	var cols: Array = UI.HABITAT_COL.get(run.habitat if run.habitat != null else "nest", UI.HABITAT_COL.nest)
	var ground: Color = cols[1].darkened(0.35)
	draw_style_box(UI.box(ground, UI.BORDER, 10, 0), Rect2(Vector2.ZERO, size))
	# The land: soft patches, the same every time for the same day.
	var rnd := Rng.stream([run.seed_value, "paint", run.day])
	for i in 46:
		var c: Color = (cols[1] if i % 3 else cols[0]).lerp(ground, 0.55 + rnd.f() * 0.3)
		var at := Vector2(rnd.f() * size.x, rnd.f() * size.y)
		var rx := 60.0 + rnd.f() * 170.0
		draw_set_transform(at, rnd.f() * 3.0, Vector2(1.0, 0.45 + rnd.f() * 0.3))
		draw_circle(Vector2.ZERO, rx, c)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Distance bands.
	var font := get_theme_default_font()
	for col in 3:
		var x := size.x * (0.30 + col * 0.285)
		draw_string(font, Vector2(x - 100, 34), Run.DIST[col].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color(1, 1, 1, 0.45))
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
				draw_line(pa, pb, UI.GOLD, 5.0, true)
			elif open:
				draw_dashed_line(pa, pb, Color(1, 0.93, 0.7, 0.75 + 0.2 * sin(_t * 4.0)), 4.0, 12.0, true, true)
			else:
				draw_dashed_line(pa, pb, Color(1, 1, 1, 0.22), 3.0, 9.0, true, true)
	# The den and the places.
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
	var col: Color = KIND_COL.get(kind, UI.MUTED) if seen else Color("4a5060")
	if id != "den" and run.place_of(id).get("surprise") == "golden" and seen:
		col = UI.GOLD
	var r := R + (4.0 if hover == id else 0.0)
	if can:
		draw_circle(at, r + 9.0 + 3.0 * sin(_t * 4.0), Color(UI.GOLD, 0.28))
	draw_circle(at + Vector2(0, 4), r + 2.0, Color(0, 0, 0, 0.35))
	draw_circle(at, r + 3.0, UI.GOLD if here else (col.lightened(0.25) if can else Color("0e1015")))
	draw_circle(at, r, UI.PANEL if not done else UI.PANEL.darkened(0.2))
	draw_circle(at, r - 5.0, Color(col, 0.22 if not done else 0.08))
	var tex := Icons.texture(icon, 48)
	var isz := Vector2(44, 44)
	draw_texture_rect(tex, Rect2(at - isz / 2.0, isz), false, Color(col, 0.35) if done else col.lightened(0.25))
	if done and id != "den":
		draw_texture_rect(Icons.texture("check", 24), Rect2(at + Vector2(r - 26, -r - 2), Vector2(26, 26)), false, UI.GOOD)
	var font := get_theme_default_font()
	var label_col := UI.TEXT if seen else UI.MUTED
	if done:
		label_col = UI.MUTED
	draw_string_outline(font, at + Vector2(-110, r + 24), title, HORIZONTAL_ALIGNMENT_CENTER, 220, 16, 6, Color(0, 0, 0, 0.55))
	draw_string(font, at + Vector2(-110, r + 24), title, HORIZONTAL_ALIGNMENT_CENTER, 220, 16, label_col)
	if here:
		# You are here.
		var tip := at + Vector2(0, -r - 10 + 3.0 * sin(_t * 3.0))
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-11, -18), tip + Vector2(11, -18)]), UI.GOLD)
