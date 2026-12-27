extends CanvasLayer
## Presents a self-contained 3D film over the game. It never owns game state.

signal film_prepared
signal preparation_failed

const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENT_SECONDS := {"castle": 12.0, "promotion": 15.0, "mate": 19.0, "capture_rook": 13.0, "capture_queen": 16.0}
const TINTS := {
	"stone": Color("#e6bc7e"), "forest": Color("#9fc995"), "forge": Color("#f79451"),
	"winter": Color("#a3d8e6"), "clockwork": Color("#ddb574"), "coral": Color("#ef9e9a"),
	"astral": Color("#b5a2ed"), "porcelain": Color("#e6d9ba"), "jade": Color("#6fcca4"),
	"aurora": Color("#94e4d3"),
}
const AUDIO_PATH := "res://cinematics/film_audio.gd"
const FilmAudio := preload("res://cinematics/film_audio.gd")
const FilmFoley := preload("res://cinematics/film_foley.gd")
const FilmCaption := preload("res://cinematics/film_caption.gd")
const TRANSITION_SHADER := """
shader_type canvas_item;
uniform float reveal = 0.0;
uniform float aspect = 1.6;
uniform int pattern = 0;
uniform vec4 tint : source_color = vec4(1.0);
uniform float edge_light = 1.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1.0,0.0)),f.x),
		mix(hash(i+vec2(0.0,1.0)),hash(i+vec2(1.0)),f.x),f.y);
}
float world_mask(vec2 q) {
	vec2 c = q - vec2(aspect * 0.5, 0.5);
	float a = atan(c.y, c.x + 0.0001);
	float r = length(c);
	if (pattern == 0) {
		// Offset sedimentary beds break along stepped faults.
		float fault = floor(q.x * 3.0) * 0.37;
		float bed = floor(q.y * 9.0 + noise(q * 2.0) * 0.55 + fault);
		return fract(bed * 0.381966);
	}
	if (pattern == 1) {
		// Uneven trunks divide into alternating branches.
		float cell = floor(q.x * 2.8);
		float x = fract(q.x * 2.8) - 0.5;
		float stem = x + 0.055 * sin(q.y * 6.0 + cell * 2.3);
		float branch = 1.0 - smoothstep(0.012, 0.11, abs(stem));
		for (int i = 0; i < 3; i++) {
			float n = float(i);
			float y = q.y - (0.12 + n * 0.27 + 0.035 * sin(cell * 3.1 + n));
			float side = mod(cell + n, 2.0) < 1.0 ? 1.0 : -1.0;
			float twig = abs(stem - side * (y * 1.65 + 0.045 * sin(y * 9.0)));
			float length_mask = smoothstep(-0.02, 0.03, y) * (1.0 - smoothstep(0.20, 0.30, y));
			branch = max(branch, (1.0 - smoothstep(0.008, 0.074, twig)) * length_mask);
		}
		return mix(noise(q * 3.5), 1.0 - branch, 0.68);
	}
	if (pattern == 2) {
		// Molten channels flow upward as the surface dissolves.
		vec2 flow = q * 2.8 + vec2(noise(q * 3.0) * 0.85, reveal * 0.65);
		return smoothstep(0.12, 0.88, noise(flow));
	}
	if (pattern == 3) {
		// Intersecting crystalline planes.
		float x = abs(sin((q.x + q.y * 0.58) * 24.0));
		float y = abs(sin((q.x - q.y * 0.58) * 24.0));
		return mix(min(x, y), noise(q * 4.0), 0.24);
	}
	if (pattern == 4) {
		// One toothed iris opens from the centre of the clockwork frame.
		float teeth = 0.025 * cos(a * 12.0) + 0.008 * cos(a * 24.0);
		return clamp((r + teeth) / length(vec2(aspect * 0.5, 0.5)), 0.0, 1.0);
	}
	if (pattern == 5) {
		// A wave travels out from the lower left.
		float wave = length(q - vec2(0.0, 1.15));
		return 0.5 + 0.5 * sin(wave * 31.0 + noise(q * 4.0) * 2.0);
	}
	if (pattern == 6) {
		// Spiral orbits around the centre of the frame.
		return 0.5 + 0.5 * cos(r * 27.0 - a * 4.0);
	}
	if (pattern == 7) {
		// Pools of ink follow a broad, uneven wash.
		float ink = noise(q * 2.7 + vec2(noise(q * 4.0), 0.0) * 0.34);
		return smoothstep(0.13, 0.87, ink);
	}
	if (pattern == 8) {
		// Diamond seals expand from the centre.
		float diamond = abs(c.x) + abs(c.y);
		return 0.5 + 0.5 * cos(diamond * 29.0);
	}
	// Parallel aurora curtains bend across the sky.
	return 0.5 + 0.5 * sin(q.x * 26.0 + sin(q.y * 8.0) * 3.2 + q.y * 5.0);
}
void fragment() {
	if (reveal <= 0.0) {
		COLOR = vec4(0.0);
	} else if (reveal >= 1.0) {
		COLOR = texture(TEXTURE, UV);
	} else {
		vec2 q = UV * vec2(aspect, 1.0);
		float n = world_mask(q);
		if (pattern != 4) {
			n = mix(n, noise(q * 17.0), 0.10);
		}
		float threshold = mix(-0.15, 1.15, reveal);
		float feather = pattern == 4 ? 0.018 : 0.085;
		float a = smoothstep(n-feather, n+feather, threshold);
		float rim = (1.0-smoothstep(0.0, feather, abs(threshold-n))) * edge_light;
		vec4 scene = texture(TEXTURE, UV);
		scene.rgb += tint.rgb * rim * 0.16;
		COLOR = vec4(scene.rgb, a);
	}
}
"""

var viewport: SubViewport
var surface: TextureRect
var caption: FilmCaption
var world: Node3D
var player: AudioStreamPlayer
var spatial_hit: AudioStreamPlayer2D
var foley: FilmFoley
var transition: ShaderMaterial
var active := false
var progress := 0.0
var reveal := 0.0
var is_prepared := false
var _preparation: Node
var _request_key := ""
var _context: Dictionary
var _effects_level := 0.0
var _duration := 0.0
var _waiting := false
var _indicator: Line2D
var _last_audio_sample := 0.0
var _last_spatial_sample := -1.0
var _originals: Array = []
var originals_returned := false
var _background_level := 0
var _slow_seconds := 0.0
var _fast_seconds := 0.0
var _frame_seconds := 0.0
var _quality_warmup := 0.0
static var shared_transition_shader: Shader

static func _transition_shader() -> Shader:
	if shared_transition_shader == null:
		shared_transition_shader = Shader.new()
		shared_transition_shader.code = TRANSITION_SHADER
	return shared_transition_shader

static func classify(capture: String, promotion: String, castle: bool, mate: bool) -> String:
	if mate:
		return "mate"
	if not promotion.is_empty():
		return "promotion"
	if castle:
		return "castle"
	match capture.to_lower():
		"q": return "capture_queen"
		"r": return "capture_rook"
	return ""

static func duration_for(id: String, event: String) -> float:
	if not id in SKINS:
		return 0.0
	if ResourceLoader.exists(AUDIO_PATH):
		var audio_script := load(AUDIO_PATH) as GDScript
		if audio_script != null and audio_script.has_method("duration_for"):
			return float(audio_script.call("duration_for", event))
	return float(EVENT_SECONDS.get(event, 0.0))

func _ready() -> void:
	layer = 0
	visible = false
	get_viewport().size_changed.connect(_resize)

## Adapt only ambient decoration after sustained low frame rates. Recovery is
## deliberately slower to avoid oscillation when the frame budget is tight.
func _process(delta: float) -> void:
	if not active or not is_prepared or not is_instance_valid(world) or DisplayServer.get_name() == "headless":
		return
	_quality_warmup += delta
	if _quality_warmup < 1.0 or delta <= 0.0:
		return
	_frame_seconds = delta if _frame_seconds <= 0.0 else lerpf(_frame_seconds, delta, 1.0 - exp(-delta * 2.0))
	if _frame_seconds > 1.0 / 35.0:
		_slow_seconds += delta
		_fast_seconds = 0.0
	elif _frame_seconds < 1.0 / 48.0:
		_fast_seconds += delta
		_slow_seconds = 0.0
	else:
		_slow_seconds = 0.0
		_fast_seconds = 0.0
	var next := _background_level
	if _slow_seconds >= 1.4:
		next = mini(2, next + 1)
	elif _fast_seconds >= 3.5:
		next = maxi(0, next - 1)
	if next != _background_level:
		_background_level = next
		_slow_seconds = 0.0
		_fast_seconds = 0.0
		world.call("set_background_quality", [1.0, 0.6, 0.3][next])

## Context contains skin_id, event, attacker, victim, promotion, white and visual options.
func play(context: Dictionary, _seconds: float, effects_level: float) -> bool:
	close()
	var id := String(context.get("skin_id", ""))
	var event := String(context.get("event", ""))
	if not id in SKINS or not EVENT_SECONDS.has(event):
		return false
	var path := "res://cinematics/world_%s.gd" % id
	if not ResourceLoader.exists(path):
		return false
	_context = context.duplicate()
	_context.erase("preparation")
	_originals = context.get("originals", []).duplicate()
	_context.erase("originals")
	originals_returned = false
	_effects_level = effects_level
	_duration = _seconds
	_preparation = context.get("preparation") as Node
	if is_instance_valid(_preparation):
		var size := Vector2i(get_viewport().get_visible_rect().size)
		var msaa := int(get_viewport().msaa_3d)
		var aa := int(get_viewport().screen_space_aa)
		_waiting = true
		active = true
		visible = true
		_preparation.connect("prepared", _on_prepared)
		_preparation.connect("failed", _on_failed)
		_request_key = _preparation.call("request", _context, size, msaa, aa)
		if _preparation.call("has_ready", _request_key):
			_on_prepared(_request_key)
			return is_prepared
		else:
			_show_preparation_indicator(TINTS[id])
		return true
	return _build_immediate(context, effects_level)

func _build_immediate(context: Dictionary, effects_level: float) -> bool:
	var id := String(context.get("skin_id", ""))
	var path := "res://cinematics/world_%s.gd" % id
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		return false
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.msaa_3d = get_viewport().msaa_3d
	viewport.screen_space_aa = get_viewport().screen_space_aa
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	_resize()
	world = script.new() as Node3D
	if world == null or not world.has_method("configure") or not world.has_method("sample"):
		if is_instance_valid(world):
			world.free()
		world = null
		close()
		return false
	viewport.add_child(world)
	world.call("configure", context)
	if not _mount_surface(id, effects_level):
		close()
		return false
	return true

func _mount_surface(id: String, effects_level: float, audio: AudioStream = null,
		hit_audio: AudioStream = null, foley_audio: Array = []) -> bool:
	if not _originals.is_empty():
		if not world.has_method("bind_originals") or not world.call("bind_originals", _originals):
			return false
	transition = ShaderMaterial.new()
	transition.shader = _transition_shader()
	transition.set_shader_parameter("tint", TINTS[id])
	transition.set_shader_parameter("pattern", SKINS.find(id))
	transition.set_shader_parameter("edge_light", 1.0 if _context.get("intense_lights", true) else 0.0)
	_resize()
	surface = TextureRect.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.stretch_mode = TextureRect.STRETCH_SCALE
	surface.texture = viewport.get_texture()
	surface.material = transition
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	caption = FilmCaption.new()
	add_child(caption)
	caption.configure(_context, TINTS[id])
	active = true
	is_prepared = true
	visible = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var intensity := clampf(float(_context.get("film_intensity", 1.0)), 0.0, 1.0)
	var audio_level := effects_level
	spatial_hit = FilmAudio.create_spatial(self, id, String(_context.get("event", "")),
		_duration, audio_level, hit_audio)
	foley = FilmFoley.new()
	add_child(foley)
	if not foley.configure(id, String(_context.get("event", "")), _duration, audio_level, foley_audio,
			String(_context.get("attacker", "")), int(_context.get("film_variant", 0)), intensity):
		foley.queue_free()
		foley = null
	_last_spatial_sample = -1.0
	sample(0.0)
	player = FilmAudio.start(self, id, String(_context.get("event", "")), _duration, audio_level, audio)
	return true

func _show_preparation_indicator(tint: Color) -> void:
	_indicator = Line2D.new()
	_indicator.width = 2.0
	_indicator.default_color = Color(tint, 0.65)
	_indicator.position = get_viewport().get_visible_rect().size * 0.5
	_indicator.antialiased = true
	for i in range(65):
		var angle := TAU * float(i) / 64.0
		_indicator.add_point(Vector2(cos(angle), sin(angle)) * 30.0)
	add_child(_indicator)
	var pulse := _indicator.create_tween().set_loops()
	pulse.tween_property(_indicator, "scale", Vector2.ONE * 1.45, 0.45).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_indicator, "scale", Vector2.ONE * 0.85, 0.45).set_trans(Tween.TRANS_SINE)

func _disconnect_preparation() -> void:
	if is_instance_valid(_preparation):
		if _preparation.is_connected("prepared", _on_prepared):
			_preparation.disconnect("prepared", _on_prepared)
		if _preparation.is_connected("failed", _on_failed):
			_preparation.disconnect("failed", _on_failed)
	if is_instance_valid(_indicator):
		_indicator.queue_free()
	_indicator = null
	_waiting = false

func _on_prepared(key: String) -> void:
	if not _waiting or key != _request_key or not is_instance_valid(_preparation):
		return
	var pack: Dictionary = _preparation.call("take", key, _context)
	if pack.is_empty():
		return
	_disconnect_preparation()
	viewport = pack.viewport
	world = pack.world
	# Prepared viewports stay attached to the preparation service to preserve
	# their warmed rendering world. This director owns their lifetime.
	if viewport.get_parent() == null:
		add_child(viewport)
	else:
		viewport.tree_exiting.connect(_on_transferred_viewport_exiting.bind(viewport), CONNECT_ONE_SHOT)
	_resize()
	if not _mount_surface(String(_context.get("skin_id", "")), _effects_level,
			pack.get("audio") as AudioStream, pack.get("hit_audio") as AudioStream,
			pack.get("foley", [])):
		close()
		preparation_failed.emit()
		return
	film_prepared.emit()

func _on_transferred_viewport_exiting(exiting: SubViewport) -> void:
	# The preparation service can be freed before the director. Never retain
	# references to its viewport or leave a pending film waiting indefinitely.
	if viewport != exiting:
		return
	var notify := active and is_inside_tree() and not is_queued_for_deletion()
	# Release board objects before the viewport's descendants are destroyed.
	return_originals()
	viewport = null
	world = null
	is_prepared = false
	if is_instance_valid(surface):
		surface.texture = null
	if notify:
		active = false
		preparation_failed.emit()

func _exit_tree() -> void:
	return_originals()
	# Normally close() releases the viewport. Also cover direct director frees.
	if is_instance_valid(viewport) and viewport.get_parent() != self:
		viewport.queue_free()

func _on_failed(key: String) -> void:
	if not _waiting or key != _request_key:
		return
	_disconnect_preparation()
	if is_instance_valid(_preparation):
		_preparation.call("cancel")
	# The preparer already tried a non-threaded fallback. Let the caller
	# settle the committed move without blocking on another synchronous build.
	preparation_failed.emit()

func _resize() -> void:
	if not is_instance_valid(viewport):
		return
	var size := get_viewport().get_visible_rect().size
	viewport.size = Vector2i(maxi(2, roundi(size.x)), maxi(2, roundi(size.y)))
	if transition != null:
		transition.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
	if is_instance_valid(caption):
		caption.layout_for_width()

## Absolute progress makes seeking and cancellation independent of frame rate.
func sample(value: float) -> void:
	if not active:
		return
	progress = clampf(value, 0.0, 1.0)
	if not is_instance_valid(world):
		return
	if is_instance_valid(caption):
		caption.sample_caption(progress)
	reveal = smoothstep(0.0, 0.13, progress) * (1.0 - smoothstep(0.88, 1.0, progress))
	transition.set_shader_parameter("reveal", reveal)
	if progress >= 0.13 and world.has_method("clear_opening_proxies"):
		world.call("clear_opening_proxies")
	if not originals_returned:
		world.call("sample", progress)
	if world.has_method("sound_focus"):
		var camera := world.get("camera") as Camera3D
		if is_instance_valid(camera):
			var point: Vector3 = world.call("sound_focus")
			var size := get_viewport().get_visible_rect().size
			var screen_point := size * 0.5
			if not camera.is_position_behind(point):
				screen_point = camera.unproject_position(point)
				screen_point = screen_point.clamp(Vector2.ZERO, size)
			if is_instance_valid(spatial_hit):
				FilmAudio.sample_spatial(spatial_hit, String(_context.get("event", "")), progress,
					_last_spatial_sample, screen_point)
			if is_instance_valid(foley):
				var source_point := screen_point
				if world.has_method("sound_source"):
					var source: Vector3 = world.call("sound_source")
					if not camera.is_position_behind(source):
						source_point = camera.unproject_position(source).clamp(Vector2.ZERO, size)
				foley.sample(progress, source_point, screen_point)
			_last_spatial_sample = progress
	if absf(progress - _last_audio_sample) * _duration >= 0.15:
		_last_audio_sample = progress
		FilmAudio.sync(player, progress)

func set_effects_level(level: float) -> void:
	var audio_level := level
	FilmAudio.set_spatial_level(spatial_hit, audio_level)
	if is_instance_valid(foley):
		foley.set_level(audio_level)
	if not is_instance_valid(player) or not ResourceLoader.exists(AUDIO_PATH):
		return
	var audio_script := load(AUDIO_PATH) as GDScript
	if audio_script != null and audio_script.has_method("set_level"):
		audio_script.call("set_level", player, audio_level)

## Freeze the final film texture while the board becomes visible again.
## The scene coordinator may now place the returned originals on the board.
func return_originals() -> void:
	if _originals.is_empty() or originals_returned:
		return
	if is_instance_valid(world) and world.has_method("release_originals"):
		world.call("release_originals")
	if is_instance_valid(viewport):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	originals_returned = true

## Safe to call repeatedly. The caller frees the director after closing it.
func close() -> void:
	return_originals()
	_originals.clear()
	originals_returned = false
	if _waiting and is_instance_valid(_preparation):
		_preparation.call("cancel")
	_disconnect_preparation()
	_preparation = null
	_context.clear()
	is_prepared = false
	active = false
	visible = false
	progress = 0.0
	reveal = 0.0
	_last_audio_sample = 0.0
	_last_spatial_sample = -1.0
	_background_level = 0
	_slow_seconds = 0.0
	_fast_seconds = 0.0
	_frame_seconds = 0.0
	_quality_warmup = 0.0
	if is_instance_valid(foley):
		foley.stop()
		foley.queue_free()
	foley = null
	if is_instance_valid(spatial_hit):
		spatial_hit.stop()
		spatial_hit.queue_free()
	spatial_hit = null
	if is_instance_valid(player):
		player.stop()
		player.queue_free()
	player = null
	if is_instance_valid(surface):
		surface.texture = null
		surface.queue_free()
	surface = null
	if is_instance_valid(caption):
		caption.hide()
		caption.queue_free()
	caption = null
	if is_instance_valid(viewport):
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		viewport.queue_free()
	viewport = null
	world = null
	transition = null
