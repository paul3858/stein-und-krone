extends RefCounted
## Kleine, skalierbare UI-Symbole ohne Abhängigkeit von Systemschriftarten.

const BODY := {
	"k": '<path d="M28 6h8v6h6v7h-6v5c8-4 14 0 14 7 0 5-4 10-9 14l-2 6H21l-2-6c-5-4-9-9-9-14 0-7 6-11 14-7v-5h-6v-7h10z"/>',
	"q": '<path d="M12 19l10 9 3-13 7 12 7-12 3 13 10-9-6 24-4 8H22l-4-8z"/><circle cx="12" cy="16" r="3.5"/><circle cx="25" cy="12" r="3.5"/><circle cx="39" cy="12" r="3.5"/><circle cx="52" cy="16" r="3.5"/>',
	"r": '<path d="M14 11h8v7h6v-7h8v7h6v-7h8v17l-6 5-2 18H22l-2-18-6-5z"/>',
	"b": '<path d="M32 6c-4 5-14 12-14 21 0 6 4 10 9 13l-6 11h22l-6-11c5-3 9-7 9-13 0-9-10-16-14-21z"/>',
	"n": '<path d="M20 50l3-12-9 1-5-6 10-10 4-10 7 3 5-9 7 8c9 4 13 13 12 23-1 5-4 9-7 12z"/>',
	"p": '<path d="M25 29c-4-3-7-7-7-12a14 14 0 1 1 28 0c0 5-3 9-7 12l2 9 4 12H19l4-12z"/>',
}
const DETAIL := {
	"k": '<path d="M21 39h22M25 44h14"/>',
	"q": '<path d="M19 39h26M24 45h16"/>',
	"r": '<path d="M17 25h30M22 35h20M23 45h18"/>',
	"b": '<path d="M34 14l-8 14M23 39h18M25 45h14"/>',
	"n": '<path d="M25 22l3 1M15 31l5 2M29 43c2-9 8-14 13-17"/><circle cx="29" cy="22" r="1.7"/>',
	"p": '<path d="M23 34h18M22 44h20"/>',
}
const BASE := '<path d="M20 49h24l4 4v5H16v-5z"/>'
static var textures: Dictionary[String, Texture2D] = {}


static func piece(symbol: String) -> Texture2D:
	var kind := symbol.to_lower()
	if not BODY.has(kind):
		return null
	var light := symbol == symbol.to_upper()
	var key := kind + ("_light" if light else "_dark")
	if textures.has(key):
		return textures[key]
	var fill := "#f2dfb6" if light else "#24343d"
	var outline := "#26343b" if light else "#d7b57b"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 64 64">'
	svg += '<g fill="%s" stroke="%s" stroke-width="2.8" stroke-linejoin="round" stroke-linecap="round">' % [fill, outline]
	svg += BODY[kind] + BASE
	svg += '</g><g fill="none" stroke="%s" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round">' % outline
	svg += DETAIL[kind] + '</g></svg>'
	textures[key] = _texture(svg)
	return textures[key]


static func pause() -> Texture2D:
	if not textures.has("pause"):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24">'
		svg += '<g fill="#dcb982" stroke="#f6db9e" stroke-width="1"><rect x="5" y="4" width="5" height="16" rx="1"/><rect x="14" y="4" width="5" height="16" rx="1"/></g></svg>'
		textures["pause"] = _texture(svg)
	return textures["pause"]


static func _texture(svg: String) -> Texture2D:
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		push_error("Schachsymbole konnten nicht gezeichnet werden.")
		return null
	return ImageTexture.create_from_image(image)


static func rect(texture: Texture2D, extent: Vector2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = extent
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon
