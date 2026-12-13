class_name Icons
extends RefCounted
## Small one-colour icons, drawn here as SVG (24x24) and tinted when used.

const PAW := '<ellipse cx="12" cy="15.5" rx="5" ry="4.2"/><circle cx="5.5" cy="10" r="2.3"/><circle cx="9.7" cy="6" r="2.4"/><circle cx="14.3" cy="6" r="2.4"/><circle cx="18.5" cy="10" r="2.3"/>'
const SVG := {
	"paw": PAW,
	"prey": PAW,
	"move": PAW,
	"pack": '<g transform="translate(1 8) scale(.6)">' + PAW + '</g><g transform="translate(9.5 1) scale(.6)">' + PAW + '</g><g transform="translate(10 11.5) scale(.6)">' + PAW + '</g>',
	"elder": '<path d="M2.5 19l2-11 4.5 5L12 4l3 9 4.5-5 2 11z"/><rect x="3" y="19.5" width="18" height="2.5" rx="1"/>',
	"carcass": '<g transform="rotate(-35 12 12)"><rect x="5" y="10.3" width="14" height="3.4" rx="1.2"/><circle cx="4.6" cy="9.6" r="2.6"/><circle cx="4.6" cy="14.4" r="2.6"/><circle cx="19.4" cy="9.6" r="2.6"/><circle cx="19.4" cy="14.4" r="2.6"/></g>',
	"golden": '<path d="M12 2l2.9 6.3 6.9.8-5.1 4.7 1.4 6.8L12 17.2l-6.1 3.4 1.4-6.8L2.2 9.1l6.9-.8z"/>',
	"rest": '<path d="M2 20L12 4l10 16h-7l-3-6-3 6z"/>',
	"rival": '<rect x="4.5" y="2.5" width="2.4" height="19.5" rx="1"/><path d="M7.5 4h13l-3.6 4.5 3.6 4.5h-13z"/>',
	"den": '<path d="M2.5 21V12a9.5 9.5 0 0 1 19 0v9h-6v-6a3.5 3.5 0 0 0-7 0v6z"/>',
	"fog": '<path d="M8 9a4.2 4.2 0 1 1 6.6 3.4c-1.1.8-1.6 1.4-1.6 2.9h-2.4c0-2.4.9-3.5 2.4-4.6a1.9 1.9 0 1 0-2.9-1.7z"/><circle cx="11.8" cy="18.6" r="1.6"/>',
	"food": '<path d="M9 3.5c4.5-1.6 9.5 2 9 7-.4 3.6-3.6 6-7 5.6l-3.3 3.3a1.8 1.8 0 1 1-2-.3 1.8 1.8 0 1 1-.4-2.1l3.2-3.2C7.4 9.800 6.500 4.4 9 3.5z"/>',
	"heart": '<path d="M12 21s-8-5-9.6-10.200C1.300 6.800 4 3.500 7.400 3.500c1.900 0 3.600 1 4.600 2.600 1-1.600 2.700-2.600 4.600-2.600 3.400 0 6.100 3.300 5 7.300C20 16 12 21 12 21z"/>',
	"blood": '<path d="M12 2.500c4.200 5.200 6.500 8.700 6.500 12a6.500 6.500 0 0 1-13 0c0-3.300 2.300-6.800 6.500-12z"/>',
	"toxin": '<circle cx="10" cy="14" r="6.500"/><circle cx="17.500" cy="6.500" r="3.200"/>',
	"charge": '<path d="M13.500 1.500L4.500 13.500h5.500l-1.500 9 9-12.500h-5.500z"/>',
	"wound": '<path d="M5 3l3 0 -4 18 -3 0zM11 3l3 0 -4 18 -3 0zM17 3l3 0 -4 18 -3 0z"/>',
	"moon": '<path d="M20 14.500A9 9 0 1 1 9.500 4a7 7 0 0 0 10.500 10.500z"/>',
	"sun": '<circle cx="12" cy="12" r="5"/><path d="M12 1v3.500M12 19.500V23M1 12h3.500M19.500 12H23M4.200 4.200l2.500 2.500M17.300 17.300l2.500 2.500M4.200 19.800l2.500-2.500M17.300 6.700l2.500-2.500" stroke="#fff" stroke-width="2" stroke-linecap="round"/>',
	"check": '<path d="M4 12.500l5 5L20 6.500" fill="none" stroke="#fff" stroke-width="3.200" stroke-linecap="round" stroke-linejoin="round"/>',
	"Beast": PAW,
	"Cold-blood": '<path d="M12 2l5 5-5 5-5-5zM6 9l5 5-5 5-5-5zM18 9l5 5-5 5-5-5zM12 14l4.500 4.500L12 23l-4.500-4.500z"/>',
	"Sea": '<path d="M1 9c3-4 5.500-4 8 0s5 4 7 0 5-4 7 0v3c-2-4-5-4-7 0s-5 4-7 0-5-4-8 0zM1 16c3-4 5.500-4 8 0s5 4 7 0 5-4 7 0v3c-2-4-5-4-7 0s-5 4-7 0-5-4-8 0z"/>',
	"Bug": '<ellipse cx="12" cy="14" rx="5.500" ry="7"/><circle cx="12" cy="5" r="3"/><path d="M6.500 11L2 8M6.500 15H2M7 18.500L3 22M17.500 11L22 8M17.500 15H22M17 18.500l4 3.500" stroke="#fff" stroke-width="1.800" stroke-linecap="round" fill="none"/>',
	"Machine": '<path d="M10.300 1.500h3.400l.6 3 2.200.9 2.500-1.700 2.400 2.400-1.700 2.500.9 2.200 3 .6v3.400l-3 .6-.9 2.200 1.700 2.500-2.400 2.400-2.500-1.700-2.200.9-.6 3h-3.400l-.6-3-2.200-.9-2.500 1.700-2.400-2.400 1.700-2.500-.9-2.200-3-.6v-3.400l3-.6.9-2.200L4.600 6.100 7 3.700l2.500 1.700 2.200-.9zM12 8.500a3.500 3.500 0 1 0 0 7 3.500 3.500 0 0 0 0-7z" fill-rule="evenodd"/>',
	"Fungus": '<path d="M2 12.500C2 6.500 6.500 2.500 12 2.500s10 4 10 10z"/><rect x="9" y="12.500" width="6" height="9.500" rx="2.500"/>',
	"Plant": '<path d="M4 20C3 10 9 3 21 3c0 12-7 18-17 17z"/><path d="M4 21L14 10" stroke="#000" stroke-opacity=".35" stroke-width="1.500" fill="none"/>',
}

static var _cache := {}
static var _cut: Dictionary = {}
static var _cut_read := false


## The icons cut from the approved icon sheet (tools/cut_ui.py): name -> { mono }.
static func cut() -> Dictionary:
	if not _cut_read:
		_cut_read = true
		var f := FileAccess.open("res://art/ui/icons.json", FileAccess.READ)
		if f != null:
			_cut = JSON.parse_string(f.get_as_text())
	return _cut


## True when an icon keeps its own colours (the game must not tint it).
static func coloured(icon: String) -> bool:
	return cut().has(icon) and not cut()[icon].mono


static func texture(icon: String, px: int = 24) -> Texture2D:
	if cut().has(icon):
		if not _cache.has(icon):
			_cache[icon] = load("res://art/ui/icons/%s.png" % icon)
		return _cache[icon]
	var key := "%s|%d" % [icon, px]
	if not _cache.has(key):
		var img := Image.new()
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24" fill="#fff">%s</svg>' % SVG.get(icon, SVG.fog)
		img.load_svg_from_string(svg, px / 24.0 * 2.0)
		img.generate_mipmaps()
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## The colour to draw an icon with: its tint, or for an icon with colours of its own, white
## (dimmed when the tint asked for is a dark one, as for a spent move).
static func tint(icon: String, color: Color) -> Color:
	if not coloured(icon):
		return color
	return Color.WHITE if color.v > 0.5 else Color(0.3, 0.32, 0.4)


static func rect(icon: String, px: int = 24, color: Color = Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = texture(icon, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.modulate = tint(icon, color)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return t
