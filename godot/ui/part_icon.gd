class_name PartIcon
extends Control
## One part on its own, with the ink outline, for cards and lists.

var _group: CanvasGroup
var _sprite: Sprite2D
var _box: Rect2
var _mat: ShaderMaterial


func _init(p: Dictionary = {}, px: float = 56.0) -> void:
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if p.is_empty():
		return
	_box = CreatureArt.icon_box(p)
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
	_sprite.texture = CreatureArt.texture(CreatureArt.icon_svg(p), _box, 2.0)
	_sprite.centered = false
	_group.add_child(_sprite)
	resized.connect(_place)
	_place()


func _place() -> void:
	if _sprite == null:
		return
	var s: float = minf(size.x / _box.size.x, size.y / _box.size.y) * 0.92
	_sprite.scale = Vector2(s, s) / 2.0
	_sprite.position = (size - _box.size * s) / 2.0


func _process(_d: float) -> void:
	if _mat != null:
		var px: float = absf((get_viewport().get_final_transform() * get_global_transform_with_canvas()).get_scale().y)
		_mat.set_shader_parameter("width", clampf(1.6 * px * size.y / _box.size.y, 1.0, 3.0))
