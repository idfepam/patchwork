class_name CreatureView
extends Node2D
## Draws one creature from its parts. The node's origin is the point the creature stands on.
## Layers, back to front: far legs (darker), tail, body, back part, near legs, head, then the
## body's cuffs over each joint. One ink outline goes around the whole animal (a CanvasGroup
## with ui/outline.gdshader), so it reads as one creature and not as stickers.

const FAR := ["hind", "front"]
const NEAR := ["tail", "core", "back", "hind", "front", "head"]
const CUFFED := ["head", "hind", "front"]

var c: Dictionary = {}
var gone := {}
var flip := false
var k := 1.0                       # size for the life stage
var _root: Node2D
var _group: CanvasGroup
var _mat: ShaderMaterial
var _pieces := {}                  # socket -> [sprites that belong to that part]
var _stumps := {}
var _last_px := -1.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## gone_set: sockets whose part is cut off (drawn as a stump).
func show_creature(creature: Dictionary, gone_set: Dictionary = {}, flipped: bool = false) -> void:
	c = creature
	gone = gone_set.duplicate()
	flip = flipped
	_build()


func _build() -> void:
	if _root != null:
		_root.queue_free()
	_pieces = {}
	_stumps = {}
	_last_px = -1.0
	if c.is_empty():
		return
	var A := CreatureArt.A
	k = A.size[c.stage]
	var stand := CreatureArt.pt(A.stand)
	_root = Node2D.new()
	_root.scale = Vector2(-k if flip else k, k)
	add_child(_root)
	_group = CanvasGroup.new()
	_group.position = -stand
	_group.fit_margin = 16.0
	_group.clear_margin = 16.0
	var body_id: Variant = CreatureArt.look(c.at.core) if c.at.has("core") else null
	_mat = CreatureArt.outline_material(CreatureArt.ink(body_id))
	_group.material = _mat
	_root.add_child(_group)
	var open: Array = Rules.STAGES[c.stage].sockets

	for s: String in FAR:
		if open.has(s):
			var svg := _socket_svg(s)
			if svg != "":
				var far := _sprite(svg, s, false, CreatureArt.pt(A.far.shift))
				far.modulate = Color(A.far.tint[0], A.far.tint[1], A.far.tint[2])
	for s: String in NEAR:
		if s == "core":
			_sprite(CreatureArt.body_svg(body_id) if body_id != null else A.blank.body, "core")
		elif open.has(s):
			var svg := _socket_svg(s)
			if svg != "":
				_sprite(svg, s)
	if body_id != null:
		for s: String in CUFFED:
			# A cuff suits only the parts drawn to the new brief; the old placeholder art has its own joins.
			if c.at.has(s) and open.has(s) and CreatureArt.A.parts.get(CreatureArt.look(c.at[s]), {}).get("redrawn", false):
				var cuff := CreatureArt.cuff_svg(body_id, s)
				if cuff != "":
					_sprite(cuff, s, true)
	for s: String in gone:
		_set_gone(s, true)
	queue_redraw()


func _socket_svg(s: String) -> String:
	if c.at.has(s):
		return CreatureArt.part_svg(c.at[s], s)
	return CreatureArt.blank_svg(s)


## A full-frame sprite that turns around its socket's joint.
func _sprite(svg: String, socket: String, is_cuff: bool = false, shift: Vector2 = Vector2.ZERO) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = CreatureArt.texture(svg)
	sp.centered = false
	var pivot := CreatureArt.pt(CreatureArt.A.at[socket])
	sp.position = pivot + shift
	sp.offset = -(pivot + Vector2(CreatureArt.MARGIN, CreatureArt.MARGIN)) * CreatureArt.RASTER
	sp.scale = Vector2.ONE / CreatureArt.RASTER
	sp.set_meta("home", sp.position)
	sp.set_meta("cuff", is_cuff)
	_group.add_child(sp)
	if not _pieces.has(socket):
		_pieces[socket] = []
	_pieces[socket].append(sp)
	return sp


func _set_gone(socket: String, is_gone: bool) -> void:
	for sp: Sprite2D in _pieces.get(socket, []):
		sp.visible = not is_gone
		sp.rotation = 0.0
		sp.self_modulate.a = 1.0
		sp.position = sp.get_meta("home")
	if is_gone:
		gone[socket] = true
	else:
		gone.erase(socket)
	_stump(socket, is_gone)
	queue_redraw()


## A clean stump where a part was cut off: a flat disc of darker skin, no gore.
func _stump(socket: String, on: bool) -> void:
	if _stumps.has(socket):
		_stumps[socket].queue_free()
		_stumps.erase(socket)
	if not on or socket == "core" or not c.at.has(socket):
		return
	var j: Array = CreatureArt.A.joint[socket]
	var body_id: Variant = CreatureArt.look(c.at.core) if c.at.has("core") else null
	var col := CreatureArt.skin(body_id).darkened(0.4)
	var sp := Sprite2D.new()
	sp.texture = CreatureArt.texture('<circle cx="%s" cy="%s" r="6" fill="#%s"/>' % [j[0], j[1], col.to_html(false)])
	sp.centered = false
	sp.position = -Vector2(CreatureArt.MARGIN, CreatureArt.MARGIN)
	sp.scale = Vector2.ONE / CreatureArt.RASTER
	_group.add_child(sp)
	_stumps[socket] = sp


## Where a socket is, in this node's own coordinates (for bars and floating numbers).
func socket_pos(socket: String) -> Vector2:
	var A := CreatureArt.A
	var p := (CreatureArt.pt(A.at[socket]) - CreatureArt.pt(A.stand)) * k
	return Vector2(-p.x if flip else p.x, p.y)


## The middle of the animal, in this node's coordinates.
func centre() -> Vector2:
	return Vector2(0, -62.0 * k)


func _process(_delta: float) -> void:
	if _mat == null:
		return
	# The outline is 1.6 frame units wide whatever size the creature is shown at.
	var px: float = absf((get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().y) * k
	if not is_equal_approx(px, _last_px):
		_last_px = px
		_mat.set_shader_parameter("width", maxf(1.0, 1.6 * px))


func _draw() -> void:
	if c.is_empty():
		return
	# One shadow under the whole animal.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 7.0 / 82.0))
	draw_circle(Vector2.ZERO, 82.0 * k, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if c.apex != null and not gone.has(c.apex):
		draw_circle(socket_pos(c.apex), 30.0 * k, Color(0.76, 0.61, 1.0, 0.35))


# ---------- motion ----------

func lunge() -> void:
	if _root == null:
		return
	var dir := -1.0 if flip else 1.0
	var tw := create_tween()
	tw.tween_property(_root, "position:x", 26.0 * dir, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_root, "position:x", 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


## Squash from the feet and a flash: the creature was hit.
func hit(strong: bool = false, color: Color = Color.WHITE) -> void:
	if _root == null:
		return
	var sx := -k if flip else k
	var tw := create_tween().set_parallel(true)
	_root.scale = Vector2(sx * 1.06, k * (0.9 if strong else 0.95))
	tw.tween_property(_root, "scale", Vector2(sx, k), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_mat.set_shader_parameter("flash_color", color)
	tw.tween_method(func(v: float) -> void: _mat.set_shader_parameter("flash", v), 0.7 if strong else 0.45, 0.0, 0.2)


## A part is cut off: it spins away and leaves a clean stump.
func sever(socket: String) -> void:
	gone[socket] = true
	_stump(socket, true)
	queue_redraw()
	for sp: Sprite2D in _pieces.get(socket, []):
		if sp.get_meta("cuff"):
			sp.visible = false
			continue
		var tw := create_tween().set_parallel(true)
		var away := Vector2(randf_range(-30, 30), -70)
		tw.tween_property(sp, "position", sp.position + away, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "rotation", randf_range(-2.5, 2.5), 0.5)
		tw.tween_property(sp, "self_modulate:a", 0.0, 0.5).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(func() -> void: sp.visible = false)


func regrow(socket: String) -> void:
	_set_gone(socket, false)
	for sp: Sprite2D in _pieces.get(socket, []):
		sp.scale = Vector2.ONE / CreatureArt.RASTER * 0.3
		create_tween().tween_property(sp, "scale", Vector2.ONE / CreatureArt.RASTER, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The loser of a fight goes down.
func fall() -> void:
	if _root == null:
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_root, "rotation", deg_to_rad(-9.0 if not flip else 9.0), 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(_root, "position:y", 8.0, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "modulate:a", 0.55, 0.45)
