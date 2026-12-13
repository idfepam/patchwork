class_name PartIcon
extends Control
## One part on its own, with the ink outline, for cards and lists.

var _group: CanvasGroup
var _sprite: Sprite2D
var _box: Rect2
var _mat: ShaderMaterial


static var _used := {}


func _init(p: Dictionary = {}, px: float = 56.0) -> void:
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if p.is_empty():
		return
	var frame := CreatureArt.icon_box(p)
	var svg := CreatureArt.icon_svg(p)
	var tex := CreatureArt.texture(svg, frame, 2.0)
	# Only the part of the frame the picture fills, so every part is as big as its box allows.
	var key := "%s|%s" % [svg.hash(), frame]
	if not _used.has(key):
		var used := Rect2(tex.get_image().get_used_rect())
		_used[key] = used if used.size.x > 2.0 and used.size.y > 2.0 else Rect2(Vector2.ZERO, tex.get_size())
	_box = _used[key]
	_group = CanvasGroup.new()
	_group.fit_margin = 8.0
	_group.clear_margin = 8.0
	var ink := Color("2a2f3a")
	if p.home == "core":
		ink = CreatureArt.ink(CreatureArt.look(p))
	_mat = CreatureArt.outline_material(ink)
	_group.material = _mat
	add_child(_group)
	_sprite = Sprite2D.new()
	_sprite.texture = tex
	_sprite.centered = false
	_sprite.region_enabled = true
	_sprite.region_rect = _box
	_group.add_child(_sprite)
	resized.connect(_place)
	_place()


func _place() -> void:
	if _sprite == null:
		return
	var s: float = minf(size.x / _box.size.x, size.y / _box.size.y) * 0.84
	_sprite.scale = Vector2(s, s)
	_sprite.position = (size - _box.size * s) / 2.0


func _process(_d: float) -> void:
	if _mat != null:
		var px: float = absf((get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().y)
		_mat.set_shader_parameter("width", clampf(px * size.y / 26.0, 1.0, 3.2))
