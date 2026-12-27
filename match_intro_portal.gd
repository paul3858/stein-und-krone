extends CanvasLayer
## A single captured menu frame surrounds the live scene while the aperture opens.

signal opening_finished

const PORTAL_SHADER := preload("res://match_intro_portal.gdshader")
const STYLES := {"stone": 0, "forest": 1, "forge": 2, "winter": 3, "clockwork": 4,
	"coral": 5, "astral": 6, "porcelain": 7, "jade": 8, "aurora": 9}
var cover: ColorRect
var material: ShaderMaterial
var animation: Tween
var captured := false
var opening := false
var intense_lights := true

func _ready() -> void:
	layer = 110
	hide()
	cover = ColorRect.new()
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	material = ShaderMaterial.new()
	material.shader = PORTAL_SHADER
	cover.material = material
	add_child(cover)
	get_viewport().size_changed.connect(_resize)
	_resize()

func set_intensity(enabled: bool) -> void:
	intense_lights = enabled
	if material != null:
		material.set_shader_parameter("intensity", 1.0 if enabled else 0.20)

func _resize() -> void:
	if material == null:
		return
	var size := get_viewport().get_visible_rect().size
	material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))

## Call before displaying the loading dialog. Never read the viewport in headless mode.
func capture() -> void:
	captured = false
	if DisplayServer.get_name() == "headless" or material == null or not is_inside_tree():
		return
	var texture := get_viewport().get_texture()
	if texture == null:
		return
	var image := texture.get_image()
	if image == null or image.is_empty():
		return
	material.set_shader_parameter("previous_frame", ImageTexture.create_from_image(image))
	material.set_shader_parameter("progress", 0.0)
	captured = true

## close() also resumes any caller awaiting open().
func open(accent: Color, secondary: Color, duration: float, skin_id: String = "stone") -> void:
	if not captured or duration <= 0.0:
		return
	material.set_shader_parameter("accent", accent)
	material.set_shader_parameter("secondary", secondary)
	material.set_shader_parameter("style", STYLES.get(skin_id, 0))
	material.set_shader_parameter("intensity", 1.0 if intense_lights else 0.20)
	material.set_shader_parameter("progress", 0.0)
	show()
	opening = true
	# A slow opening, accelerating centre and a soft, film-like release.
	animation = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	animation.tween_method(_set_progress, 0.0, 1.0, duration)
	animation.finished.connect(_complete)
	await opening_finished

func _set_progress(value: float) -> void:
	material.set_shader_parameter("progress", value)

func _complete() -> void:
	if not opening:
		return
	opening = false
	animation = null
	hide()
	opening_finished.emit()

func close() -> void:
	if animation != null:
		animation.kill()
		animation = null
	if opening:
		_complete()
	else:
		hide()
