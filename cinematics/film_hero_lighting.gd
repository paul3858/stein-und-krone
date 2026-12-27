extends Node3D
## A soft, localized light exposes the sculpted surfaces during the film.
## The world's shadow-casting sun remains the primary light. This fill has no
## shadow map and is absent when intensive lighting is disabled.

## Color, room-space position relative to the action, energy and cone angle.
const PROFILES := {
	"stone": [Color("#ffe2b7"), Vector3(-2.8, 4.5, 2.4), 5.2, 44.0],
	"forest": [Color("#d9efaa"), Vector3(2.1, 5.2, 1.8), 4.7, 51.0],
	"forge": [Color("#ffb16b"), Vector3(-2.4, 3.8, 2.6), 5.5, 40.0],
	"winter": [Color("#b9edff"), Vector3(2.3, 4.8, 2.0), 4.8, 48.0],
	"clockwork": [Color("#ffdc9d"), Vector3(-2.6, 4.1, 2.8), 5.4, 39.0],
	"coral": [Color("#a6f1e5"), Vector3(2.7, 4.6, 2.1), 4.5, 53.0],
	"astral": [Color("#c8c0ff"), Vector3(-2.8, 4.8, 2.5), 4.9, 43.0],
	"porcelain": [Color("#e9d7c3"), Vector3(-3.1, 4.1, 2.3), 2.6, 39.0],
	"jade": [Color("#c2efb2"), Vector3(-2.4, 4.2, 2.5), 3.0, 42.0],
	"aurora": [Color("#c7c2ff"), Vector3(-3.2, 4.0, 2.2), 1.8, 38.0],
}

## Reflection sweep and highlight color for each material. The moving fill
## remains shadowless and reuses a single light for the whole film.
const SWEEPS := {
	"stone": [0.75, 0.18, Color("#fff0cf")], "forest": [-0.95, 0.32, Color("#e9ffad")],
	"forge": [0.82, -0.15, Color("#ffc17d")], "winter": [-0.72, 0.36, Color("#e0f9ff")],
	"clockwork": [0.88, 0.12, Color("#ffe5ab")], "coral": [-1.10, 0.30, Color("#b9fff0")],
	"astral": [0.95, 0.40, Color("#e0d1ff")], "porcelain": [0.66, 0.19, Color("#fff0db")],
	"jade": [-0.84, 0.20, Color("#d9ffc1")], "aurora": [1.12, 0.42, Color("#d1fff1")],
}
## Preparation lead, contact emphasis, afterglow duration and sweep amount.
const EVENT_LIGHT := {
	"castle": Vector4(0.10, 0.22, 0.13, 0.55), "promotion": Vector4(0.17, 0.30, 0.20, 0.70),
	"capture_rook": Vector4(0.09, 0.38, 0.10, 0.45),
	"capture_queen": Vector4(0.15, 0.44, 0.19, 0.85), "mate": Vector4(0.19, 0.35, 0.22, 0.65),
}

## Delay, duration, energy and travel of the reflected light after contact.
## Metal catches a short rebound; water and aurora carry a longer, softer one.
const REFLECTION_ECHO := {
	"stone": Vector4(0.035, 0.075, 0.085, 0.16), "forest": Vector4(0.055, 0.115, 0.065, 0.23),
	"forge": Vector4(0.028, 0.065, 0.105, 0.20), "winter": Vector4(0.040, 0.090, 0.075, 0.24),
	"clockwork": Vector4(0.032, 0.070, 0.105, 0.22), "coral": Vector4(0.070, 0.130, 0.060, 0.28),
	"astral": Vector4(0.060, 0.125, 0.080, 0.25), "porcelain": Vector4(0.045, 0.095, 0.065, 0.17),
	"jade": Vector4(0.038, 0.085, 0.085, 0.19), "aurora": Vector4(0.068, 0.135, 0.075, 0.30),
}

var _fill: SpotLight3D
var _offset := Vector3.ZERO
var _energy := 0.0
var _sweep := Vector2.ZERO
var _base_color := Color.WHITE
var _highlight := Color.WHITE
var _beat := Vector4(0.15, 0.30, 0.15, 0.65)
var _echo := Vector4(0.04, 0.09, 0.07, 0.2)

func configure(skin: String, enabled: bool, event: String = "") -> void:
	if is_instance_valid(_fill):
		_fill.free()
	_fill = null
	if not enabled:
		return
	var profile: Array = PROFILES.get(skin, PROFILES["stone"])
	var sweep: Array = SWEEPS.get(skin, SWEEPS["stone"])
	_sweep = Vector2(float(sweep[0]), float(sweep[1]))
	_base_color = profile[0]
	_highlight = sweep[2]
	_beat = EVENT_LIGHT.get(event, EVENT_LIGHT["mate"])
	_echo = REFLECTION_ECHO.get(skin, REFLECTION_ECHO["stone"])
	_offset = profile[1]
	_energy = float(profile[2])
	_fill = SpotLight3D.new()
	_fill.name = "SculptureFill"
	_fill.light_color = profile[0]
	_fill.light_energy = 0.0
	_fill.light_specular = 0.75
	_fill.spot_range = 9.0
	_fill.spot_angle = float(profile[3])
	_fill.spot_angle_attenuation = 1.7
	_fill.shadow_enabled = false
	add_child(_fill)

## source and target are in the room's local coordinate system.
func sample(progress: float, source: Vector3, target: Vector3, contact: float) -> void:
	if not is_instance_valid(_fill):
		return
	var p := clampf(progress, 0.0, 1.0)
	var rise := smoothstep(0.10, 0.31, p) * (1.0 - smoothstep(0.85, 0.99, p))
	var wind := smoothstep(contact - _beat.x - 0.08, contact - _beat.x, p)
	wind *= 1.0 - smoothstep(contact - 0.045, contact + 0.015, p)
	var hit := smoothstep(contact - 0.045, contact, p)
	var tail := 1.0 - smoothstep(contact + 0.015, minf(0.98, contact + _beat.z), p)
	var accent := hit * tail
	var echo := smoothstep(contact + _echo.x * 0.35, contact + _echo.x, p)
	echo *= 1.0 - smoothstep(contact + _echo.x, minf(0.98, contact + _echo.x + _echo.y), p)
	var travel := smoothstep(0.26, contact + 0.04, p)
	var sweep := sin(travel * PI) * _beat.w
	var direction := target - source
	direction.y = 0.0
	var side := Vector3.UP.cross(direction.normalized()) if direction.length_squared() > 0.001 else Vector3.RIGHT
	var focus := source.lerp(target, travel * 0.70) + Vector3.UP * (0.95 + _sweep.y * sweep)
	_fill.position = focus + _offset + side * (_sweep.x * (sweep - echo * _echo.w))
	_fill.basis = Basis.looking_at((focus - _fill.position).normalized(), Vector3.UP)
	_fill.light_color = _base_color.lerp(_highlight, clampf(accent * 0.85 + wind * 0.14 + echo * 0.12, 0.0, 1.0))
	_fill.light_energy = _energy * rise * (0.80 + 0.12 * wind + _beat.y * accent + _echo.z * echo)
