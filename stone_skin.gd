extends Node

const Stage = preload("res://chess_stage.gd")
const Sounds = preload("res://stone_audio.gd")
const PolishProfile = preload("res://polish_profile.gd")
const VisualPreferences = preload("res://visual_preferences.gd")
const StonePiece = preload("res://stone_piece.gd")
const PieceBatches = preload("res://piece_mesh_batches.gd")
const Hall = preload("res://stone_hall.gd")
const ArenaSet = preload("res://arena_set.gd")
const MotionSet = preload("res://motion_set.gd")
const Motion = preload("res://piece_motion.gd")
const RIPPLE_SHADER = preload("res://effect_ripple.gdshader")
const TRACE_SHADER = preload("res://stone_motion_trace.gdshader")
const DISSOLVE_SHADER = preload("res://stone_dissolve.gdshader")
const CONTACT_SHADER = preload("res://move_contact.gdshader")
const IMPRINT = preload("res://capture_imprint.gdshader")
const ForestMeshes = preload("res://forest_meshes.gd")
enum ImpactStyle { STONE, FOREST, FORGE, WINTER, CLOCK }
const GOLD := Color("#ffd086")
const TEAL := Color("#92eae1")
const CORAL := Color("#ff8c65")

var effects: Node3D
var stage: Stage
var audio: Sounds
var hall: Hall
var polish: PolishProfile
var preferences: VisualPreferences
var motions: MotionSet = preload("res://stone_motions.tres")
var sound_set: Sounds.SoundSet = preload("res://stone_sounds.tres")
var hall_script: GDScript = Hall
var arena_set: ArenaSet
var prepared_arena: Hall.Geometry
var settings_path := Sounds.DEFAULT_PATH
var menu_preview := false
var stone_meshes: Array[ArrayMesh] = []
var random := RandomNumberGenerator.new()
var dust_mesh: QuadMesh
var micro_mesh: Mesh
var entrances: Dictionary[StonePiece, Tween] = {}


func _ready() -> void:
	audio = Sounds.new()
	audio.settings_path = settings_path
	audio.persistent_settings = not menu_preview
	audio.sound_set = sound_set
	add_child(audio)
	hall = hall_script.new()
	hall.stage = stage
	hall.polish = polish
	hall.arenas = arena_set
	hall.prepared_base = prepared_arena
	hall.include_closeups = not menu_preview and prepared_arena == null
	add_child(hall)
	hall.set_motion(preferences.reduced_motion)
	for variant in range(4):
		stone_meshes.append(_irregular_stone(variant))
	_build_dust_mesh()


func move_piece(
	piece: Node3D, symbol: String, start: Vector3, target: Vector3,
	progress: float, contact: float, striking: bool, leap_over: bool = false,
	gentle: bool = false, starting_gesture: float = 0.0
) -> void:
	# Each sample starts from the same base. Contact and skin-specific motion
	# may then add their offsets without depending on the previous frame.
	piece.scale = Vector3.ONE
	var model := piece as StonePiece
	if gentle:
		piece.position = start.lerp(target, smoothstep(0.0, contact, progress))
		piece.rotation = Vector3(0, _rest_angle(symbol), 0)
		if model != null:
			model.pose(0.0, 0.0)
		return
	var profile := motions.for_piece(symbol)
	var weight := inverse_lerp(0.35, 1.40, profile.landing_weight)
	var pullback := contact * profile.windup_fraction
	var approach := clampf(inverse_lerp(pullback * 0.64, contact, progress), 0.0, 1.0)
	var forward := (target - start).normalized()
	var cross := forward.cross(Vector3.UP)
	var windup := smoothstep(0.0, pullback, progress) * (1.0 - smoothstep(pullback, contact * 0.59, progress))
	var path := profile.strike if striking else profile.travel
	# Heavy figures hold their weight a little longer before committing to contact.
	var drive := pow(approach, lerpf(0.94, 1.09, clampf(profile.landing_weight - 0.35, 0.0, 1.0)))
	var travel := clampf(path.sample_baked(drive), 0.0, 1.0)
	var kick := profile.lift.sample_baked(approach)
	# Ordinary moves have a little more lift and weight. Gentle/reduced motion
	# already returned above, and knight leaps keep their authored height.
	var lift := (0.85 if leap_over else profile.height * (1.08 if not striking else 1.0)) * (1.26 if striking else 1.0)
	var brake := sin(PI * smoothstep(0.61, 1.0, approach)) * profile.settle
	# A small extra load and a delayed brake give the short move a readable
	# change of direction. The authored profile still determines its weight.
	var load := 1.0 + windup * lerpf(0.10, 0.24, weight)
	var tilt := profile.lean * (kick - windup * (0.85 if striking else 0.58)) + brake * 1.18
	piece.position = start.lerp(target, travel) - forward * windup * profile.anticipation * load * (1.0 if striking else 0.73)
	piece.position += Vector3.UP * (maxf(0.0, kick) * lift + absf(tilt) * 0.15)
	piece.position += cross * profile.lateral * sin(PI * travel)
	piece.rotation = Vector3(forward.z * tilt,
		_rest_angle(symbol) + profile.lateral * sin(PI * travel) * 1.52, -forward.x * tilt)
	if model != null:
		var anticipation := starting_gesture * (1.0 - smoothstep(0.0, 0.24, progress))
		model.pose(maxf(anticipation, profile.gesture.sample_baked(progress)), _crown_light_scale())


func place_from_drag(piece: Node3D, origin: Vector3, target: Vector3, direction: Vector3,
		progress: float, contact: float, striking: bool, gentle: bool, initial_gesture: float) -> void:
	var early := clampf(progress / maxf(contact, 0.001), 0.0, 1.0)
	var model := piece as StonePiece
	if model == null:
		return
	var profile := motions.for_piece(model.symbol)
	# Preserve the drop position and ease into the final approach. The blend
	# keeps the cursor's initial motion while allowing a gentle brake.
	var reach := 1.0 - pow(1.0 - early, 2.0)
	if not gentle:
		reach = lerpf(reach, smoothstep(0.0, 1.0, early), 0.28 + profile.landing_weight * 0.08)
	piece.position = origin.lerp(target, reach)
	piece.position.y = lerpf(origin.y, target.y, pow(early, 1.72 if striking else 1.43))
	piece.scale = Vector3.ONE
	var arc := sin(PI * early)
	var brake := sin(PI * smoothstep(0.73, 1.0, early))
	var angle := 0.0 if gentle else arc * (0.17 if striking else 0.09) - brake * profile.settle * 0.55
	piece.rotation = Vector3(direction.z * angle, _rest_angle(model.symbol), -direction.x * angle)
	var gesture := 0.0 if gentle else maxf(initial_gesture * (1.0 - smoothstep(0.0, 0.52, progress)),
		arc * (0.10 if striking else 0.04))
	model.pose(gesture, _crown_light_scale())


func contact_pose(piece: Node3D, settled: float, gentle: bool, direction := Vector3.ZERO) -> void:
	if gentle:
		return
	var model := piece as StonePiece
	var profile := motions.for_piece(model.symbol)
	var t := clampf(settled, 0.0, 1.0)
	var rock := sin(TAU * t * 1.08) * pow(1.0 - t, 2.8) * profile.landing_weight
	var compression := sin(PI * smoothstep(0.0, 0.20, t)) * profile.landing_weight
	var angle := rock * 0.20 + compression * 0.035
	# At contact the move has reached its resting heading. Set the response
	# directly so revisiting a frame cannot accumulate a rotation or squash.
	piece.rotation = Vector3(direction.z * angle,
		_rest_angle(model.symbol) + rock * profile.lateral * 0.36, -direction.x * angle)
	var squash := compression * 0.022
	piece.scale = Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5)


func rest_piece(piece: Node3D, symbol: String, target: Vector3) -> void:
	if piece.has_meta("assembly"):
		var originals: Dictionary = piece.get_meta("assembly")
		for mesh: Node3D in originals:
			mesh.transform = originals[mesh]
			mesh.show()
		PieceBatches.finish_assembly(piece)
		piece.remove_meta("assembly")
	piece.position = target
	piece.rotation = Vector3(0, _rest_angle(symbol), 0)
	piece.scale = Vector3.ONE
	var model := piece as StonePiece
	if model != null:
		model.lifted = false
		model.pose(0.0, _crown_light_scale())


func preview_piece(piece: StonePiece, speed: float = 1.0) -> void:
	if not preferences.reduced_motion:
		var profile := motions.for_piece(piece.symbol)
		piece.preview(polish.gesture_preview_strength, _crown_light_scale(),
			polish.gesture_preview_seconds / speed, profile.gesture, polish.selection_lift)


func release_preview(piece: StonePiece) -> void:
	piece.settle(_crown_light_scale(), 0.0 if preferences.reduced_motion else 0.11)


func _crown_light_scale() -> float:
	return 1.4 if preferences.intense_lights else 0.29


func _rest_angle(symbol: String) -> float:
	return 0.0 if symbol == symbol.to_upper() else PI


func move_sound(symbol: String, striking: bool) -> void:
	var profile := motions.for_piece(symbol)
	if profile.glide_sound:
		audio.play_effect("schaben", (0.19 if striking else 0.15) * profile.landing_weight, profile.pitch)


func spawn_piece(piece: StonePiece, anchor: Vector3, delay: float, audible: bool = false, speed: float = 1.0) -> void:
	if preferences.reduced_motion:
		return
	var profile := motions.for_piece(piece.symbol)
	_spawn_frame(0.0, piece, anchor, profile)
	var animation := piece.create_tween()
	entrances[piece] = animation
	animation.tween_interval(delay)
	if audible:
		animation.tween_callback(func() -> void: audio.play_effect("auftritt", 0.32, profile.pitch))
	animation.tween_method(_spawn_frame.bind(piece, anchor, profile), 0.0, 1.0, polish.spawn_seconds / speed)
	animation.tween_callback(func() -> void:
		if audible:
			_victory_dust(anchor, profile.streak, 0.20, 0.38)
		entrances.erase(piece))


func _spawn_frame(progress: float, piece: StonePiece, anchor: Vector3, profile: Motion) -> void:
	var size := profile.spawn.sample_baked(progress)
	var descent := pow(1.0 - progress, 2.2) * profile.spawn_height
	piece.position = anchor + Vector3.UP * descent
	piece.scale = Vector3.ONE * size
	piece.rotation.y = _rest_angle(piece.symbol) + profile.triumph_turn * (1.0 - smoothstep(0.0, 1.0, progress))
	piece.pose(profile.gesture.sample_baked(progress) * 0.65, _crown_light_scale())


func finish_entrances() -> void:
	for piece in entrances.keys():
		finish_entrance(piece)


func finish_entrance(piece: StonePiece) -> void:
	if not entrances.has(piece):
		return
	entrances[piece].kill()
	entrances.erase(piece)
	if is_instance_valid(piece):
		piece.scale = Vector3.ONE
		piece.position.y = Stage.BOARD_TOP
		rest_piece(piece, piece.symbol, piece.position)


func victory_pose(piece: StonePiece, progress: float, gentle: bool) -> void:
	var profile := motions.for_piece(piece.symbol)
	var pulse := profile.triumph.sample_baked(progress)
	piece.pose(pulse * (0.26 if gentle else 1.0), _crown_light_scale())
	if not gentle:
		piece.scale = Vector3(1.0 + pulse * 0.024, 1.0 + pulse * profile.triumph_lift, 1.0 + pulse * 0.024)
		piece.rotation.y = _rest_angle(piece.symbol) + pulse * profile.triumph_turn


func victory_effect(piece: StonePiece, seconds: float) -> void:
	var profile := motions.for_piece(piece.symbol)
	audio.play_effect("sieg", 0.46, profile.pitch)
	_victory_dust(piece.position, profile.streak, 0.49, seconds)


func celebrate(piece: StonePiece) -> void:
	if not is_instance_valid(piece):
		return
	piece.stop_preview()
	victory_effect(piece, 0.52)
	var animation := piece.create_tween()
	animation.tween_method(func(progress: float) -> void: victory_pose(piece, progress, preferences.reduced_motion),
		0.0, 1.0, 0.64)


func _victory_dust(point: Vector3, color: Color, strength: float, seconds: float) -> void:
	var effect := _effect("Steingeste", point)
	_pulse(effect, color, 0.52, seconds, 0.03)
	_dust(effect, color, strength, seconds)
	effect.create_tween().tween_interval(seconds).finished.connect(effect.queue_free)


func attack_trace(source: Vector3, target: Vector3, symbol: String, seconds: float) -> void:
	if preferences.reduced_motion:
		return
	var path := target - source
	var profile := motions.for_piece(symbol)
	var effect := _effect("Steinzug", source.lerp(target, 0.5) + Vector3.UP * 0.02)
	effect.rotation.y = -atan2(path.z, path.x)
	var plane := PlaneMesh.new()
	plane.size = Vector2(path.length(), 0.82 + profile.lateral)
	var material := ShaderMaterial.new()
	material.shader = TRACE_SHADER
	material.set_shader_parameter("tint", profile.streak)
	material.set_shader_parameter("energy", 0.42 if preferences.intense_lights else 0.19)
	var ribbon := Stage.shape(effect, plane, material, Vector3.ZERO)
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var animation := effect.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	animation.tween_method(func(value: float) -> void: material.set_shader_parameter("phase", value), 0.0, 1.48, seconds)
	animation.tween_callback(effect.queue_free)


func landing(point: Vector3, symbol: String, seconds: float, direction := Vector3.ZERO) -> void:
	var profile := motions.for_piece(symbol)
	audio.play_effect("tritt", 0.47 * profile.landing_weight, profile.pitch)
	if seconds < 0.02:
		return
	var effect := _effect("Steinkontakt", point)
	_contact_print(effect, Color("#c8af88"), direction, false, 0.30 * profile.landing_weight, seconds)
	_dust(effect, Color("#b9a98c"), 0.21 * profile.landing_weight, seconds, direction * 0.34 + Vector3.UP)
	effect.create_tween().tween_interval(seconds).finished.connect(effect.queue_free)


func promotion_landing(point: Vector3, symbol: String, seconds: float) -> void:
	landing(point, symbol, seconds)
	if seconds > 0.035 and not preferences.reduced_motion:
		var detail := _effect("Enthüllungslicht", point)
		_light_impulse(detail, impact_colors()[1], polish.contact_light_energy * 0.48, minf(0.20, seconds))
		detail.create_tween().tween_interval(seconds).finished.connect(detail.queue_free)


func capture_follow_through(elapsed: float, available: float) -> float:
	var clearance := minf(polish.stone_break_delay * 0.94, available * 0.29)
	return smoothstep(clearance, minf(available, clearance + 0.18), elapsed)


func impact_style() -> ImpactStyle:
	return ImpactStyle.STONE


func capture_imprint(point: Vector3, direction: Vector3, weight: float, seconds: float, symbol: String) -> void:
	var colors := impact_colors()
	_contact_detail(point, direction, weight, seconds, colors)
	if polish.capture_imprint_strength <= 0.0:
		return
	var effect := _effect("Schlagspur", point + Vector3.UP * 0.017)
	var surface := ShaderMaterial.new()
	surface.shader = IMPRINT
	surface.set_shader_parameter("style", int(impact_style()))
	surface.set_shader_parameter("primary", colors[0])
	surface.set_shader_parameter("secondary", colors[1])
	surface.set_shader_parameter("piece_form", maxi(0, "pnbrq".find(symbol.to_lower())))
	surface.set_shader_parameter("strength", polish.capture_imprint_strength * lerpf(0.44, 1.0, weight))
	surface.set_shader_parameter("radiance", 0.92 if preferences.intense_lights else 0.27)
	surface.set_shader_parameter("reduced", preferences.reduced_motion)
	var half_span := lerpf(0.75, 1.75, weight) if not preferences.reduced_motion else 0.72
	var print_mesh := PlaneMesh.new()
	print_mesh.size = Vector2(half_span * 2.0, half_span * 2.38)
	var shape := Stage.shape(effect, print_mesh, surface, Vector3.ZERO)
	shape.rotation.y = atan2(direction.x, direction.z)
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var span := minf(seconds, polish.capture_imprint_seconds * lerpf(0.75, 1.24, weight))
	var fade := effect.create_tween()
	fade.tween_method(func(age: float) -> void: surface.set_shader_parameter("time_in_shot", age), 0.0, 1.0, span)
	fade.tween_callback(effect.queue_free)


func _contact_detail(point: Vector3, direction: Vector3, weight: float, seconds: float,
		colors: PackedColorArray) -> void:
	if preferences.reduced_motion or seconds < 0.06:
		return
	var effect := _effect("Kontaktfunken", point - direction * lerpf(0.11, 0.23, weight))
	var lifetime := minf(seconds, lerpf(0.25, 0.59, weight))
	_light_impulse(effect, colors[1], polish.contact_light_energy * lerpf(0.30, 1.0, weight),
		minf(lifetime, polish.contact_light_seconds))
	if polish.contact_particles > 0:
		_contact_particles(effect, direction, weight, lifetime, colors)
	effect.create_tween().tween_interval(lifetime).finished.connect(effect.queue_free)


func _contact_particles(effect: Node3D, direction: Vector3, weight: float, lifetime: float,
		colors: PackedColorArray) -> void:
	var kind := impact_style()
	if micro_mesh == null:
		var mesh: ArrayMesh = stone_meshes[1].duplicate()
		if kind == ImpactStyle.FOREST:
			mesh = ForestMeshes.leaf()
		elif kind == ImpactStyle.CLOCK:
			mesh = Stage.beveled_box(Vector3(0.96, 0.29, 0.18), 0.08)
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.metallic = 0.64 if kind in [ImpactStyle.FORGE, ImpactStyle.CLOCK] else 0.02
		material.roughness = 0.25 if kind == ImpactStyle.WINTER else 0.54
		mesh.surface_set_material(0, material)
		micro_mesh = mesh
	var process := ParticleProcessMaterial.new()
	var lift := 0.72 if kind == ImpactStyle.FORGE else (0.36 if kind == ImpactStyle.FOREST else 0.29)
	process.direction = (direction + Vector3.UP * lift).normalized()
	process.spread = 32.0 if kind == ImpactStyle.FORGE else 51.0
	process.gravity = Vector3.DOWN * (0.88 if kind == ImpactStyle.FOREST else 3.4)
	process.initial_velocity_min = 0.45
	process.initial_velocity_max = lerpf(1.05, 2.9, weight) * (1.22 if kind == ImpactStyle.FORGE else 1.0)
	process.angular_velocity_min = -285.0
	process.angular_velocity_max = 270.0
	process.scale_min = 0.012 if kind != ImpactStyle.FOREST else 0.025
	process.scale_max = lerpf(0.031, 0.075, weight) if kind != ImpactStyle.FOREST else lerpf(0.045, 0.092, weight)
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = lerpf(0.06, 0.16, weight)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.12, 0.54, 1.0])
	var clarity := 0.81 if preferences.intense_lights else 0.62
	var glancing := colors[1] if kind in [ImpactStyle.FORGE, ImpactStyle.WINTER] else colors[0].lerp(colors[1], 0.50)
	gradient.colors = PackedColorArray([
		Color(glancing, 0.0), Color(glancing, clarity), Color(colors[0], clarity), Color(colors[0], 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	var flecks := GPUParticles3D.new()
	flecks.name = "Materialpartikel"
	flecks.emitting = false
	flecks.one_shot = true
	flecks.explosiveness = 0.94
	flecks.amount = maxi(1, roundi(float(polish.contact_particles) * lerpf(0.24, 1.0, weight)))
	flecks.lifetime = lifetime
	flecks.position.y = lerpf(0.12, 0.41, weight)
	flecks.visibility_aabb = AABB(Vector3(-2, -1.0, -2), Vector3(4, 3.3, 4))
	flecks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flecks.process_material = process
	flecks.draw_pass_1 = micro_mesh
	effect.add_child(flecks)
	flecks.emitting = true


func impact_colors() -> PackedColorArray:
	return PackedColorArray([Color("#d6b384"), Color("#fff1c8")])


func animate_capture(victim: StonePiece, point: Vector3, symbol: String, strength: float, seconds: float, direction: Vector3) -> void:
	audio.play_piece_effect("kontakt", symbol, 0.67 + 0.23 * strength, lerpf(1.05, 0.86, strength))
	var mark := _effect("Steintreffer", point)
	var mark_time := minf(0.39, seconds)
	_contact_print(mark, Color("#e1c298"), direction, false, 0.52 + 0.18 * strength, mark_time)
	mark.create_tween().tween_interval(mark_time).finished.connect(mark.queue_free)
	if not is_instance_valid(victim) or preferences.reduced_motion or seconds < 0.14:
		if is_instance_valid(victim):
			victim.hide()
		shatter(point, symbol, strength, seconds, direction)
		return
	var delay := minf(polish.stone_break_delay * lerpf(0.75, 1.2, strength), seconds * 0.32)
	var knocked := victim.position
	var rotation := victim.rotation
	var profile := strike_response(symbol)
	var fracture_origin := point - direction * 0.24 + Vector3.UP * profile.z
	var fractured: Dictionary[ShaderMaterial, ShaderMaterial] = {}
	for mesh: MeshInstance3D in victim.find_children("*", "MeshInstance3D", true, false):
		var finish := mesh.material_override as ShaderMaterial
		if finish != null and finish.shader == Stage.STONE:
			if not fractured.has(finish):
				var copy := finish.duplicate() as ShaderMaterial
				copy.set_shader_parameter("fracture_direction", direction)
				fractured[finish] = copy
			mesh.material_override = fractured[finish]
	var blow := victim.create_tween()
	blow.tween_method(func(t: float) -> void:
		var hit := 1.0 - pow(1.0 - t, 3.0)
		victim.position = knocked + direction * ((0.18 + 0.16 * strength) * hit) + Vector3.UP * profile.y * hit
		victim.rotation = rotation + Vector3(direction.z, profile.x, -direction.x) * (hit * (0.25 + 0.19 * strength))
		for material in fractured.values():
			material.set_shader_parameter("fracture", Vector4(fracture_origin.x, fracture_origin.y, fracture_origin.z, hit)),
		0.0, 1.0, delay)
	blow.tween_callback(func() -> void:
		var debris := victim.position
		debris.y = point.y
		victim.hide()
		shatter(debris, symbol, strength, seconds - delay, direction))


func react_to_capture(victim: StonePiece, point: Vector3, direction: Vector3, amount: float) -> void:
	var profile := strike_response(victim.symbol)
	victim.position = point + direction * (0.012 * amount)
	victim.rotation = Vector3(direction.z * -0.035 * amount,
		_rest_angle(victim.symbol) + profile.x * 0.16 * amount, direction.x * 0.035 * amount)
	victim.pose(amount * 0.23, _crown_light_scale())


static func strike_response(symbol: String) -> Vector3:
	match symbol.to_lower():
		"p":
			return Vector3(0.14, 0.037, 0.24)
		"n":
			return Vector3(0.53, 0.092, 0.46)
		"b":
			return Vector3(-0.31, 0.058, 0.61)
		"r":
			return Vector3(0.06, 0.031, 0.23)
		_:
			return Vector3(0.26, 0.074, 0.53)

# Radius, lift and directional bias of the fragments for each victim.
static func fracture_motion(symbol: String) -> Vector3:
	match symbol.to_lower():
		"p": return Vector3(0.74, 0.72, 0.82)
		"n": return Vector3(0.93, 1.24, 1.30)
		"b": return Vector3(0.81, 1.05, 1.48)
		"r": return Vector3(1.10, 0.70, 0.76)
		_: return Vector3(1.13, 1.15, 1.12)

static func fragment_form(symbol: String, index: int) -> Vector3:
	match symbol.to_lower():
		"p": return Vector3(1.0, 0.83, 1.0)
		"n": return Vector3(0.80, 1.27, 0.83)
		"b": return Vector3(0.62, 1.40, 0.66)
		"r": return Vector3(1.22, 0.74, 1.13)
		_: return Vector3(1.16, 1.12, 0.88) if index % 3 == 0 else Vector3(0.87, 1.05, 1.08)


func shatter(point: Vector3, symbol: String, strength: float, seconds: float, direction := Vector3.ZERO) -> void:
	var effect := _effect("Steinsplitter", point)
	var side := 0 if symbol == symbol.to_upper() else 1
	var stone: Material = stage.stone_colors[side]
	var trim: Material = stage.trim_colors[side]
	var count := roundi(lerpf(12.0, float(polish.maximum_shards), strength))
	if preferences.reduced_motion:
		count = mini(count, 7)
	var light := GOLD
	audio.play_piece_effect("splitter", symbol, lerpf(0.54, 1.0, strength), lerpf(1.34, 0.84, strength))
	if symbol.to_lower() == "q":
		audio.play_effect("damenbruch", polish.queen_resonance_volume)
	_pulse(effect, light, 0.48 + 0.43 * strength, minf(seconds, 0.38), 0.025)
	_dust(effect, Color("#cabba7"), 0.56 + 0.49 * strength, seconds, direction * 0.95 + Vector3.UP * 0.58)
	var animation := effect.create_tween().set_parallel(true)
	var motion := fracture_motion(symbol)
	for index in range(count):
		var phase := TAU * index / float(count) + random.randf_range(-0.2, 0.2)
		var forward := Vector3(cos(phase), 0, sin(phase))
		if not preferences.reduced_motion and not direction.is_zero_approx() and index % 5 != 0:
			forward = (direction * 1.65 * motion.z + forward).normalized()
		var material := trim if index % 6 == 0 else stone
		var shard := Stage.shape(effect, stone_meshes[index % stone_meshes.size()], material, Vector3.ZERO)
		var large := index < maxi(3, ceili(float(count) / 3.0))
		var edge := random.randf_range(0.105, lerpf(0.18, 0.27, strength)) if large else random.randf_range(0.036, 0.096)
		var origin := forward * random.randf_range(0.06, 0.19) + Vector3.UP * random.randf_range(0.14, 0.67)
		var endpoint := forward * random.randf_range(0.35, lerpf(0.76, 1.38, strength)) * motion.x + Vector3.UP * edge * 0.55
		var spin := Vector3(random.randf_range(2.0, 6.0), phase, random.randf_range(-5.0, 5.0))
		var loft := random.randf_range(0.12, lerpf(0.43, 0.81, strength)) * motion.y
		var form := fragment_form(symbol, index)
		if preferences.reduced_motion:
			origin = endpoint
			spin = Vector3.ZERO
			loft = 0.0
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if large and not preferences.reduced_motion else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shard.position = origin
		shard.scale = form * edge
		animation.tween_method(_scatter.bind(shard, origin, endpoint, spin, loft, edge, form),
			0.0, 1.0, seconds * random.randf_range(0.64, 1.0))
	animation.chain().tween_callback(effect.queue_free)


func _scatter(progress: float, shard: MeshInstance3D, origin: Vector3, endpoint: Vector3,
	spin: Vector3, loft: float, edge: float, form := Vector3.ONE) -> void:
	var flight := minf(progress / 0.62, 1.0)
	var bounce := clampf(inverse_lerp(0.62, 0.87, progress), 0.0, 1.0)
	var journey := 1.0 - pow(1.0 - progress, 1.75)
	var arc := 4.0 * flight * (1.0 - flight) + 0.48 * bounce * (1.0 - bounce)
	shard.position = origin.lerp(endpoint, journey)
	shard.position.y = lerpf(origin.y, endpoint.y, flight) + loft * arc
	shard.rotation = spin * (0.25 + 0.75 * minf(journey, 0.91))
	shard.scale = form * edge * (1.0 - smoothstep(0.76, 1.0, progress))


func check(point: Vector3, mate: bool, seconds: float) -> void:
	var effect := _effect("Mattkrone" if mate else "Schachfeld", point)
	var color := GOLD if mate else CORAL
	audio.play_effect("matt" if mate else "schach", 0.86 if mate else 0.58)
	_pulse(effect, color, 0.62 if mate else 0.44, seconds, 0.031)
	if mate:
		_pulse(effect, color, 0.95, seconds * 0.78, 0.04)
		_dust(effect, color, 0.64, seconds)
		_light_impulse(effect, color, 0.72, minf(0.57, seconds))
	else:
		var outline := _light(color)
		for edge in [-0.46, 0.46]:
			Stage.box(effect, Vector3(0.92, 0.008, 0.032), outline, Vector3(0, 0, edge))
			Stage.box(effect, Vector3(0.032, 0.008, 0.92), outline, Vector3(edge, 0, 0))
		var animation := effect.create_tween()
		animation.tween_method(_flash.bind(outline, color), 0.0, 1.0, seconds)
	effect.create_tween().tween_interval(seconds).finished.connect(effect.queue_free)


func bow_king(king: StonePiece, square: Vector3, attacker: Vector3, progress: float, gentle: bool = false) -> void:
	var forward := (attacker - square).normalized()
	var bow := (0.24 if gentle else 0.61) * smoothstep(0.40, 0.78, progress)
	var lean := Basis(Vector3.UP.cross(forward).normalized(), bow)
	king.basis = lean * Basis(Vector3.UP, _rest_angle(king.symbol))
	# Keep the lower rim in contact as the king tips around it.
	var rim_lift := maxf(0.29 * sin(bow), 0.34 * sin(bow) - 0.035 * cos(bow))
	king.position = square + forward * 0.31 * (1.0 - cos(bow)) + Vector3.UP * rim_lift
	var glow := smoothstep(0.46, 0.60, progress) * (1.0 - smoothstep(0.65, 0.93, progress))
	king.glow_crown(glow * (1.46 if preferences.intense_lights and not gentle else 0.3))


func finish_bow(king: Node3D) -> void:
	var model := king as StonePiece
	if model != null:
		model.glow_crown(0.0)


func castle(king: Vector3, rook: Vector3, seconds: float) -> void:
	audio.play_effect("rochade", 0.74)
	var effect := _effect("Rochadenstaub", king)
	var material := _light(GOLD)
	var pearl := SphereMesh.new()
	pearl.radius = 0.034
	pearl.height = 0.068
	pearl.radial_segments = 8
	pearl.rings = 4
	var path := rook - king
	var width := path.normalized().cross(Vector3.UP)
	var animation := effect.create_tween().set_parallel(true)
	for index in range(7 if preferences.reduced_motion else 17):
		var mote := Stage.shape(effect, pearl, material, Vector3.ZERO)
		var stagger := float(index) * 0.022
		var drift := random.randf_range(-0.11, 0.11)
		var lift := random.randf_range(0.28, 0.66)
		animation.tween_method(_drift.bind(mote, path, width * drift, lift, stagger),
			0.0, 1.0, seconds)
	animation.tween_property(material, "albedo_color", Color("#ffd08600"), seconds)
	animation.chain().tween_callback(effect.queue_free)


func _drift(progress: float, mote: MeshInstance3D, path: Vector3, width: Vector3,
	lift: float, stagger: float) -> void:
	var phase := clampf((progress - stagger) / 0.65, 0.0, 1.0)
	mote.visible = phase > 0.0 and phase < 1.0
	var rise := sin(PI * phase)
	mote.position = path * phase + Vector3.UP * (0.06 + rise * lift) + width * rise
	mote.scale = Vector3.ONE * (0.4 + rise)


func renewal(point: Vector3, _symbol: String, seconds: float) -> void:
	audio.play_effect("umwandlung", 0.8)
	var effect := _effect("Umwandlungslicht", point)
	_pulse(effect, TEAL, 0.72, seconds, 0.048)
	_light_impulse(effect, TEAL, 0.83, minf(0.43, seconds))
	if not preferences.reduced_motion:
		var band_material := _light(Color(TEAL, 0.0))
		var rise := Stage.torus(effect, 0.35, 0.024, band_material, Vector3.ZERO)
		rise.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		effect.create_tween().tween_method(func(age: float) -> void:
			rise.position.y = smoothstep(0.0, 1.0, age) * 0.95
			rise.scale = Vector3.ONE * lerpf(1.12, 0.72, age)
			band_material.albedo_color = Color(TEAL, sin(PI * age) * (0.63 if preferences.intense_lights else 0.35)),
			0.0, 1.0, seconds)
	effect.create_tween().tween_interval(seconds).finished.connect(effect.queue_free)


func promotion_pose(pawn: Node3D, promoted: StonePiece, reveal: float, gentle: bool) -> void:
	pawn.visible = reveal < (0.52 if gentle else 0.60)
	promoted.visible = reveal >= (0.52 if gentle else 0.28)
	if gentle:
		return
	if pawn.visible:
		for material in _dissolve_materials(pawn):
			material.set_shader_parameter("phase", smoothstep(0.0, 0.6, reveal))
	var formation := smoothstep(0.24, 0.76, reveal)
	var landing_age := smoothstep(0.74, 0.9, reveal)
	promoted.position.y = Stage.BOARD_TOP + formation * (1.0 - landing_age) * 0.20
	var compression := sin(PI * smoothstep(0.88, 1.0, reveal)) * 0.075
	promoted.scale = Vector3(maxf(0.10, formation) + compression * 0.38, maxf(0.03, formation) - compression,
		maxf(0.10, formation) + compression * 0.38)
	if promoted.visible:
		promoted.pose(sin(PI * formation) * 0.76, _crown_light_scale() * 0.5)
		_assemble(promoted, reveal)


func _assemble(piece: StonePiece, reveal: float) -> void:
	var originals: Dictionary = piece.get_meta("assembly", {})
	if originals.is_empty():
		PieceBatches.begin_assembly(piece)
		for part: Node3D in piece.get_children():
			if part.has_meta(PieceBatches.BATCH):
				continue
			originals[part] = part.transform
		piece.set_meta("assembly", originals)
	var index := 0
	for part: Node3D in originals:
		var rest: Transform3D = originals[part]
		var trim := part is MeshInstance3D and part.material_override is StandardMaterial3D
		var onset := (0.49 if trim else 0.23) + minf(rest.origin.y, 0.96) * 0.15 + float(index % 3) * 0.015
		var fit := smoothstep(onset, minf(0.92, onset + 0.28), reveal)
		part.visible = fit > 0.02
		var direction := Vector3(sin(index * 2.39), 0.62, cos(index * 2.39))
		part.transform = Transform3D(rest.basis.scaled(Vector3.ONE * maxf(0.1, fit)),
			rest.origin + direction * (1.0 - fit) * (0.64 if trim else 0.44))
		index += 1
	if reveal >= 1.0:
		PieceBatches.finish_assembly(piece)


func _dissolve_materials(pawn: Node3D) -> Array[ShaderMaterial]:
	if pawn.has_meta("dissolve"):
		return pawn.get_meta("dissolve")
	var variants: Dictionary[Material, ShaderMaterial] = {}
	var materials: Array[ShaderMaterial] = []
	for mesh: MeshInstance3D in pawn.find_children("*", "MeshInstance3D", true, false):
		var source := mesh.material_override
		if not variants.has(source):
			var material := ShaderMaterial.new()
			material.shader = DISSOLVE_SHADER
			material.set_shader_parameter("intensity", 0.78 if preferences.intense_lights else 0.25)
			if source is ShaderMaterial:
				material.set_shader_parameter("tint", source.get_shader_parameter("stone_color"))
				material.set_shader_parameter("roughness", source.get_shader_parameter("stone_roughness"))
			elif source is StandardMaterial3D:
				material.set_shader_parameter("tint", source.albedo_color)
				material.set_shader_parameter("metallic", source.metallic)
				material.set_shader_parameter("roughness", source.roughness)
			variants[source] = material
			materials.append(material)
		mesh.material_override = variants[source]
	pawn.set_meta("dissolve", materials)
	return materials


func _pulse(parent: Node3D, color: Color, radius: float, seconds: float, y: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = RIPPLE_SHADER
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("phase", 0.0)
	material.set_shader_parameter("strength", 0.85 if preferences.intense_lights and not preferences.reduced_motion else 0.36)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.4
	var ripple := Stage.shape(parent, plane, material, Vector3(0, y, 0))
	ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var animation := parent.create_tween()
	animation.tween_method(func(value: float) -> void:
		material.set_shader_parameter("phase", value), 0.0, 1.0, seconds)
	animation.tween_callback(ripple.queue_free)


func _light_impulse(parent: Node3D, color: Color, strength: float, seconds: float) -> void:
	if not preferences.intense_lights or preferences.reduced_motion or polish.light_energy <= 0.0:
		return
	var light := OmniLight3D.new()
	light.position.y = 0.46
	light.light_color = color
	light.light_energy = polish.light_energy * strength
	light.omni_range = 1.9
	light.shadow_enabled = false
	parent.add_child(light)
	var animation := parent.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	animation.tween_property(light, "light_energy", 0.0, seconds)
	animation.tween_callback(light.queue_free)


func _build_dust_mesh() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.43, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.38), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.gradient = gradient
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	dust_mesh = QuadMesh.new()
	dust_mesh.size = Vector2(0.24, 0.24)
	dust_mesh.material = material


func _dust(parent: Node3D, color: Color, strength: float, seconds: float, direction := Vector3.UP) -> void:
	if preferences.reduced_motion or polish.dust_particles == 0 or seconds < 0.02:
		return
	var material := ParticleProcessMaterial.new()
	material.direction = direction.normalized()
	material.spread = 59.0
	material.gravity = Vector3(0, -1.7, 0)
	material.initial_velocity_min = 0.38
	material.initial_velocity_max = 0.8 + strength
	material.scale_min = 0.3
	material.scale_max = 1.2
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.18
	var opacity := 0.32 if preferences.intense_lights else 0.17
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), Color(color, opacity), Color(color, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = fade
	material.color_ramp = ramp
	var dust := GPUParticles3D.new()
	dust.name = "Staub"
	dust.emitting = false
	dust.one_shot = true
	dust.explosiveness = 0.97
	dust.amount = maxi(1, roundi(float(polish.dust_particles) * strength))
	dust.lifetime = minf(seconds, 0.52)
	dust.draw_pass_1 = dust_mesh
	dust.process_material = material
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.position.y = 0.08
	parent.add_child(dust)
	dust.emitting = true


func _contact_print(parent: Node3D, tint: Color, direction: Vector3, roots: bool, strength: float, seconds: float) -> void:
	var plate := PlaneMesh.new()
	plate.size = Vector2(1.14, 1.26)
	var ink := ShaderMaterial.new()
	ink.shader = CONTACT_SHADER
	ink.set_shader_parameter("tint", tint)
	ink.set_shader_parameter("roots", roots)
	ink.set_shader_parameter("strength", strength * (1.0 if preferences.intense_lights else 0.78))
	var mark := Stage.shape(parent, plate, ink, Vector3.DOWN * 0.025)
	mark.rotation.y = atan2(direction.x, direction.z)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var duration := seconds if not preferences.reduced_motion else minf(seconds, 0.17)
	var fade := parent.create_tween()
	fade.tween_method(func(phase: float) -> void: ink.set_shader_parameter("phase", phase), 0.0, 1.0, duration)
	fade.tween_callback(mark.queue_free)


func _flash(progress: float, material: StandardMaterial3D, color: Color) -> void:
	var pulse := absf(sin(PI * progress * 2.1))
	material.albedo_color = Color(color, (1.0 - progress) * (0.23 + pulse * 0.65))


func _effect(title: String, point: Vector3) -> Node3D:
	var effect := Node3D.new()
	effect.name = title
	effect.position = point + Vector3.UP * 0.035
	effects.add_child(effect, true)
	return effect


func _light(color: Color) -> StandardMaterial3D:
	var material := Stage.glowing(color, 0.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func _irregular_stone(variant: int) -> ArrayMesh:
	var wedge := SurfaceTool.new()
	wedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [
		Vector3(0.09, 0.9 + variant * 0.08, -0.12), Vector3(-0.16, -0.75, 0.21),
		Vector3(0.83, 0.08, 0.26), Vector3(-0.28, -0.06, 0.74),
		Vector3(-0.71, 0.13, -0.28), Vector3(0.16, -0.24, -0.52 - variant * 0.08),
	]
	for face in [[0, 2, 3], [0, 3, 4], [0, 4, 5], [0, 5, 2],
			[1, 3, 2], [1, 4, 3], [1, 5, 4], [1, 2, 5]]:
		var a: Vector3 = points[face[0]]
		var b: Vector3 = points[face[1]]
		var c: Vector3 = points[face[2]]
		var normal := (c - a).cross(b - a).normalized()
		if normal.dot(a + b + c) < 0.0:
			var temp := b
			b = c
			c = temp
			normal = -normal
		for vertex: Vector3 in [a, b, c]:
			wedge.set_normal(normal)
			wedge.add_vertex(vertex)
	return wedge.commit()
