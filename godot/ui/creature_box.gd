class_name CreatureBox
extends Control
## A creature fitted into a rectangle of the interface, standing on its bottom edge.

var view: CreatureView
var fit := 1.0          # 1: the whole 260x180 frame fits the box
var _c: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	view = CreatureView.new()
	add_child(view)
	resized.connect(_place)


func show_creature(c: Dictionary, gone: Dictionary = {}, flipped: bool = false) -> void:
	_c = c
	view.show_creature(c, gone, flipped)
	_place()


func _place() -> void:
	var zoom: float = [1.3, 1.15, 1.0, 0.95][int(_c.get("stage", 2))] if not _c.is_empty() else 1.0
	var s: float = minf(size.x / 260.0, size.y / 180.0) * fit * zoom
	view.scale = Vector2(s, s)
	view.position = Vector2(size.x / 2.0, size.y - 14.0 * s)
