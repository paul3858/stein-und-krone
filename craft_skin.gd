extends "res://stone_skin.gd"

const CraftPalette = preload("res://craft_palette.gd")
const Gear = preload("res://craft_drives.gd")
const SURFACE = preload("res://crafted_surface.gdshader")

var craft: CraftPalette
var tooth: ArrayMesh
var spring: ArrayMesh
var casting_ring: TorusMesh
var crystal: PrismMesh
var rime: Material


func _ready() -> void:
	craft = stage.palette as CraftPalette
	tooth = Gear.gear(1.0, 9, 0.26, 0.43)
	spring = Gear.spring()
	casting_ring = TorusMesh.new()
	casting_ring.inner_radius = 0.56
	casting_ring.outer_radius = 0.92
	casting_ring.rings = 18
	casting_ring.ring_segments = 6
	crystal = PrismMesh.new()
	crystal.size = Vector3(0.59, 1.53, 0.42)
	if craft.theme == CraftPalette.Style.WINTER:
		rime = stage.surface_material(Color("#b0d7e5"), 23.0, 0.46, 0.018)
	super._ready()


func move_piece(piece: Node3D, symbol: String, start: Vector3, target: Vector3, progress: float,
		contact: float, striking: bool, leap_over: bool = false, gentle: bool = false,
		starting_gesture: float = 0.0) -> void:
	var age := clampf(progress / contact, 0.0, 1.0)
	var beat := 0.0
	if not gentle and craft.theme == CraftPalette.Style.CLOCK:
		# Two weighted pulses suggest the escapement without vibrating the piece.
		beat = sin(age * TAU * 2.0) * sin(age * PI)
	super.move_piece(piece, symbol, start, target, progress + beat * contact * 0.035,
		contact, striking, leap_over, gentle, starting_gesture)
	if gentle:
		return
	var jump := symbol.to_lower() == "n" or leap_over
	match craft.theme:
		CraftPalette.Style.FORGE:
			piece.position.y = lerpf(start.y, piece.position.y, 0.92 if jump else 0.66)
		CraftPalette.Style.WINTER:
			if not jump:
				piece.position.y = lerpf(start.y, piece.position.y, 0.58) + sin(age * PI) * 0.020
			piece.rotation.x *= 0.67
			piece.rotation.z *= 0.67
		CraftPalette.Style.CLOCK:
			piece.rotation.y += beat * 0.060
			var gear := piece.get_node_or_null("Taktwerk") as Node3D
			if gear != null:
				gear.rotation.z += smoothstep(0.0, 1.0, age) * 1.61


func place_from_drag(piece: Node3D, origin: Vector3, target: Vector3, direction: Vector3,
		progress: float, contact: float, striking: bool, gentle: bool, initial_gesture: float) -> void:
	super.place_from_drag(piece, origin, target, direction, progress, contact, striking, gentle, initial_gesture)
	if gentle or craft.theme != CraftPalette.Style.CLOCK:
		return
	var gear := piece.get_node_or_null("Taktwerk") as Node3D
	if gear != null:
		var age := clampf(progress / maxf(contact, 0.001), 0.0, 1.0)
		gear.rotation.z += smoothstep(0.0, 1.0, age) * 1.61


func move_sound(symbol: String, striking: bool) -> void:
	var profile := motions.for_piece(symbol)
	audio.play_effect("schaben", 0.39 if striking else 0.32, profile.pitch)


func contact_pose(piece: Node3D, settled: float, gentle: bool, direction := Vector3.ZERO) -> void:
	super.contact_pose(piece, settled, gentle, direction)
	if gentle:
		return
	var t := clampf(settled, 0.0, 1.0)
	var flex := sin(t * TAU * 1.12) * pow(1.0 - t, 2.4)
	match craft.theme:
		CraftPalette.Style.WINTER:
			piece.scale = Vector3(1.0 - flex * 0.016, 1.0 + flex * 0.038, 1.0 - flex * 0.016)
		CraftPalette.Style.CLOCK:
			piece.rotation.y += flex * 0.090
			var gear := piece.get_node_or_null("Taktwerk") as Node3D
			var model := piece as StonePiece
			if gear != null and model != null:
				# Let the escapement unwind through contact, including after a drag.
				gear.rotation.z = model.gesture * 0.78 + (1.0 - smoothstep(0.0, 1.0, t)) * 1.61
		CraftPalette.Style.FORGE:
			piece.rotation.x += direction.z * flex * 0.07
			piece.rotation.z -= direction.x * flex * 0.07


func landing(point: Vector3, symbol: String, seconds: float, direction := Vector3.ZERO) -> void:
	var weight := motions.for_piece(symbol).landing_weight
	var profile := motions.for_piece(symbol)
	audio.play_effect("tritt", 0.49 * weight, profile.pitch)
	if seconds < 0.02:
		return
	var print := _effect("Aufsetzen", point)
	_contact_print(print, craft.effect, direction, false, 0.28 * weight, seconds)
	if not preferences.reduced_motion and craft.landing_fragments > 0:
		_fragments(print, direction, weight * 0.22, seconds, symbol, craft.landing_fragments, true)
	print.create_tween().tween_interval(seconds).finished.connect(print.queue_free)


func animate_capture(victim: StonePiece, point: Vector3, symbol: String, strength: float,
		seconds: float, direction: Vector3) -> void:
	audio.play_piece_effect("kontakt", symbol, 0.69 + strength * 0.20, lerpf(1.08, 0.86, strength))
	var marker := _effect("Treffer", point)
	var duration := minf(0.39, seconds)
	_contact_print(marker, craft.effect, direction, false, 0.57 + 0.14 * strength, duration)
	match craft.theme:
		CraftPalette.Style.WINTER:
			_contact_print(marker, Color("#507593"), -direction, false, 0.31, duration)
		CraftPalette.Style.CLOCK:
			_emit_clock_detent(marker, symbol, strength, duration)
	marker.create_tween().tween_interval(duration).finished.connect(marker.queue_free)
	if not is_instance_valid(victim) or preferences.reduced_motion or seconds < 0.14:
		if is_instance_valid(victim):
			victim.hide()
		shatter(point, symbol, strength, seconds, direction)
		return
	var delay := minf(polish.stone_break_delay * lerpf(0.91, 1.32, strength) * craft.break_timing, seconds * 0.34)
	var initial := victim.rotation
	var start := victim.position
	var profile := strike_response(symbol)
	var fractured := _changing_materials(victim, "impact_materials")
	var struck := victim.create_tween()
	struck.tween_method(func(t: float) -> void:
		var hit := 1.0 - pow(1.0 - t, 3.1)
		var kick := hit
		var skew := 0.44
		match craft.theme:
			CraftPalette.Style.FORGE:
				kick += sin(PI * t) * 0.12
				skew = -0.26
			CraftPalette.Style.WINTER:
				kick *= smoothstep(0.06, 0.94, t)
				skew = 0.59
			CraftPalette.Style.CLOCK:
				kick = 0.58 * smoothstep(0.0, 0.19, t) + 0.42 * smoothstep(0.47, 0.87, t)
				skew = -0.86 * sin(t * PI * 2.4)
		victim.position = start + direction * kick * (0.18 + strength * 0.13) + Vector3.UP * profile.y * kick
		victim.rotation = initial + Vector3(direction.z, skew + profile.x * 0.53, -direction.x) * (kick * (0.22 + strength * 0.33))
		victim.pose(hit * 0.68, _crown_light_scale())
		for material in fractured:
			material.set_shader_parameter("fracture", hit), 0.0, 1.0, delay)
	struck.tween_callback(func() -> void:
		var debris := Vector3(victim.position.x, point.y, victim.position.z)
		victim.hide()
		shatter(debris, symbol, strength, seconds - delay, direction))


func _emit_clock_detent(parent: Node3D, symbol: String, strength: float, duration: float) -> void:
	audio.play_effect("tritt", 0.30 + strength * 0.17, 1.06)
	if preferences.reduced_motion or duration < 0.12:
		return
	var accent := stage.trim_colors[0 if symbol == symbol.to_upper() else 1]
	var mark := Stage.shape(parent, tooth, accent, Vector3.ZERO)
	mark.rotation.x = PI * 0.5
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var turn := parent.create_tween()
	turn.tween_method(func(t: float) -> void:
		var span := (0.44 + strength * 0.13) * (1.0 - smoothstep(0.52, 1.0, t))
		mark.scale = Vector3(span, span, 0.07)
		mark.rotation.y = TAU * smoothstep(0.0, 0.55, t) / 9.0,
		0.0, 1.0, duration * 0.96)


func impact_style() -> ImpactStyle:
	match craft.theme:
		CraftPalette.Style.FORGE:
			return ImpactStyle.FORGE
		CraftPalette.Style.WINTER:
			return ImpactStyle.WINTER
		_:
			return ImpactStyle.CLOCK


func impact_colors() -> PackedColorArray:
	return PackedColorArray([craft.effect, craft.material_light])


func capture_follow_through(elapsed: float, available: float) -> float:
	var clearance := minf(polish.stone_break_delay * 1.33 * craft.break_timing, available * 0.31)
	return smoothstep(clearance, minf(available, clearance + 0.16), elapsed)


func shatter(point: Vector3, symbol: String, strength: float, seconds: float, direction := Vector3.ZERO) -> void:
	var debris := _effect("Materialbruch", point)
	audio.play_piece_effect("splitter", symbol, 0.52 + strength * 0.34, lerpf(1.19, 0.88, strength))
	if symbol.to_lower() == "q":
		audio.play_effect("damenbruch", polish.queen_resonance_volume)
	_pulse(debris, craft.effect, 0.51 + strength * 0.39, minf(seconds, 0.38), 0.028)
	if craft.theme != CraftPalette.Style.CLOCK:
		_dust(debris, craft.effect.lightened(0.42), craft.effects_strength * (0.24 + strength * 0.47),
			seconds, direction * 0.67 + Vector3.UP * 0.58)
	var count := roundi(craft.large_fragments * lerpf(0.51, 1.0, strength))
	count = mini(count, polish.maximum_shards)
	if preferences.reduced_motion:
		count = mini(count, 5)
	_fragments(debris, direction, strength, seconds, symbol, count)
	debris.create_tween().tween_interval(seconds).finished.connect(debris.queue_free)


func _fragments(parent: Node3D, direction: Vector3, strength: float, seconds: float,
		symbol: String, count: int, minor := false) -> void:
	if count == 0:
		return
	var animation := parent.create_tween().set_parallel(true)
	var side := 0 if symbol == symbol.to_upper() else 1
	var accent := _light(Color(craft.effect, 0.86))
	var body := stage.stone_colors[side]
	var trim := stage.trim_colors[side]
	var motion := Vector3.ONE if minor else fracture_motion(symbol)
	for i in range(count):
		var angle := i * TAU / count + random.randf_range(-0.2, 0.2)
		var heading := Vector3(cos(angle), 0.0, sin(angle))
		if not preferences.reduced_motion:
			heading = (heading + direction * (0.8 if minor else 1.41 * motion.z)).normalized()
		var mesh: Mesh = stone_meshes[i % stone_meshes.size()]
		var material: Material = body
		match craft.theme:
			CraftPalette.Style.FORGE:
				material = accent if preferences.intense_lights and (minor or i % 4 == 0) else body
			CraftPalette.Style.WINTER:
				mesh = crystal if i % 3 != 0 else mesh
				material = rime if i % 2 == 0 else body
			CraftPalette.Style.CLOCK:
				mesh = spring if i % 4 == 1 else tooth
				material = trim if i % 3 != 1 else body
		var size := random.randf_range(0.023, 0.044) if minor else random.randf_range(0.065, 0.14 + strength * 0.07)
		var origin := heading * 0.105 + Vector3.UP * (0.03 if minor else random.randf_range(0.16, 0.61))
		var end := heading * random.randf_range(0.18 if minor else 0.31, 0.38 if minor else 0.88 + strength * 0.38) * motion.x
		end.y = size * 0.58
		var shard := Stage.shape(parent, mesh, material, origin)
		shard.scale = Vector3.ONE * size
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var arc := (0.12 if minor else random.randf_range(0.22, 0.47 + strength * 0.27)) * motion.y
		var spin := Vector3(random.randf_range(1.6, 4.8), angle, random.randf_range(-4.2, 4.2))
		var form := Vector3.ONE if minor else fragment_form(symbol, i)
		if preferences.reduced_motion:
			origin = end
			arc = 0.0
			spin = Vector3.ZERO
		if mesh == tooth and not minor and symbol.to_lower() in ["r", "q"] and i % 4 == 0 and not preferences.reduced_motion:
			animation.tween_method(_roll_gear.bind(shard, origin, end, heading, size), 0.0, 1.0, seconds * 0.99)
		else:
			var flight := arc * (0.69 if craft.theme == CraftPalette.Style.WINTER else 1.0)
			animation.tween_method(_scatter.bind(shard, origin, end, spin, flight, size, form),
				0.0, 1.0, seconds * random.randf_range(0.69, 0.98))


func _roll_gear(age: float, shard: MeshInstance3D, origin: Vector3,
		end: Vector3, direction: Vector3, radius: float) -> void:
	var roll := 1.0 - pow(1.0 - age, 2.75)
	var drop := smoothstep(0.03, 0.41, age)
	var bounce := sin(PI * smoothstep(0.30, 0.67, age)) * radius * 0.41
	shard.position = origin.lerp(end * 1.19, roll)
	shard.position.y = lerpf(origin.y, radius, drop) + bounce
	var flop := smoothstep(0.59, 0.95, age)
	var yaw := atan2(direction.x, direction.z) + PI * 0.5
	shard.rotation = Vector3(sin(age * 16.0) * flop * 0.30, yaw, roll * origin.distance_to(end) / radius)
	shard.scale = Vector3.ONE * radius * (1.0 - smoothstep(0.81, 1.0, age))


func renewal(point: Vector3, symbol: String, seconds: float) -> void:
	audio.play_effect("umwandlung", 0.85)
	var scene := _effect("Enthüllung", point)
	_pulse(scene, craft.effect, 0.73, seconds, 0.044)
	_light_impulse(scene, craft.effect, 0.80 * craft.effects_strength, minf(0.44, seconds))
	if not preferences.reduced_motion:
		var theme := craft.theme
		var form := scene.create_tween().set_parallel(true)
		var side := 0 if symbol == symbol.to_upper() else 1
		var shell := stage.trim_colors[side]
		var count := 8 if theme == CraftPalette.Style.WINTER else 6
		for i in range(count):
			var angle := i * TAU / count
			var axis := Vector3(cos(angle), 0.0, sin(angle))
			var mesh: Mesh = crystal if theme == CraftPalette.Style.WINTER else tooth
			var finish: Material = rime if theme == CraftPalette.Style.WINTER else shell
			if theme == CraftPalette.Style.FORGE:
				mesh = casting_ring
				finish = _light(Color(craft.effect, 0.80)) if preferences.intense_lights else shell
			var part := Stage.shape(scene, mesh, finish, Vector3.ZERO)
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			form.tween_method(_shape_reveal.bind(part, axis, angle, i), 0.0, 1.0, seconds)
	scene.create_tween().tween_interval(seconds).finished.connect(scene.queue_free)


func _shape_reveal(age: float, part: MeshInstance3D, axis: Vector3, angle: float, index: int) -> void:
	var envelope := smoothstep(0.0, 0.30, age) * (1.0 - smoothstep(0.65, 1.0, age))
	match craft.theme:
		CraftPalette.Style.FORGE:
			part.position = Vector3.UP * ((0.09 + index * 0.105) * smoothstep(0.04, 0.68, age))
			part.rotation = Vector3(age * 0.23 * sin(angle), age * 1.1 + angle, 0)
			part.scale = Vector3(0.43, 0.14, 0.43) * envelope * lerpf(1.36, 0.54, age)
		CraftPalette.Style.WINTER:
			var opening := smoothstep(0.41, 0.85, age)
			part.position = axis * lerpf(0.32, 0.79, opening) + Vector3.UP * (0.34 - opening * 0.21)
			part.rotation = Vector3(axis.z * opening * 1.16, angle, -axis.x * opening * 1.16)
			part.scale = Vector3(0.44, 0.64, 0.36) * envelope
		CraftPalette.Style.CLOCK:
			var fit := smoothstep(0.21, 0.82, age)
			part.position = axis.rotated(Vector3.UP, age * 1.25) * lerpf(0.92, 0.12, fit)
			part.position.y = lerpf(0.30 + index * 0.11, 0.43 + index * 0.047, fit)
			part.rotation = Vector3(0.19 + fit * 0.62, angle + age * 2.2, age * 5.3)
			part.scale = Vector3.ONE * 0.17 * envelope


func promotion_pose(pawn: Node3D, promoted: StonePiece, reveal: float, gentle: bool) -> void:
	if gentle:
		pawn.visible = reveal < 0.50
		promoted.visible = not pawn.visible
		return
	var rise := smoothstep(0.34, 0.88, reveal)
	var collapse := smoothstep(0.12, 0.48, reveal)
	pawn.visible = reveal < 0.48
	pawn.scale = Vector3(1.0 - collapse * 0.64, 1.0 - collapse * 0.84, 1.0 - collapse * 0.64)
	promoted.visible = reveal >= 0.28
	promoted.scale = Vector3(lerpf(0.44, 1.0, rise), lerpf(0.07, 1.0, rise), lerpf(0.44, 1.0, rise))
	promoted.position.y = Stage.BOARD_TOP + sin(PI * rise) * 0.11
	promoted.glow_crown(sin(PI * rise) * _crown_light_scale())
	match craft.theme:
		CraftPalette.Style.CLOCK:
			_assemble(promoted, reveal)
		CraftPalette.Style.FORGE:
			for material in _changing_materials(promoted, "casting"):
				var cast := smoothstep(0.13, 0.39, reveal) * (1.0 - smoothstep(0.54, 0.98, reveal))
				material.set_shader_parameter("casting", cast * (0.76 if preferences.intense_lights else 0.20))


func rest_piece(piece: Node3D, symbol: String, target: Vector3) -> void:
	super.rest_piece(piece, symbol, target)
	for finish: ShaderMaterial in piece.get_meta("casting", []):
		finish.set_shader_parameter("casting", 0.0)


func victory_effect(piece: StonePiece, seconds: float) -> void:
	if not is_instance_valid(piece):
		return
	audio.play_effect("sieg", 0.46, motions.for_piece(piece.symbol).pitch)
	var effect := _effect("Sieg", piece.position)
	_pulse(effect, craft.effect, 0.85, seconds, 0.042)
	_dust(effect, craft.effect, 0.36 * craft.effects_strength, seconds)
	_light_impulse(effect, craft.effect, 0.65 * craft.effects_strength, minf(0.55, seconds))
	effect.create_tween().tween_interval(seconds).finished.connect(effect.queue_free)


func bow_king(king: StonePiece, square: Vector3, attacker: Vector3, progress: float, gentle: bool = false) -> void:
	super.bow_king(king, square, attacker, progress, gentle)
	_king_finish(king, smoothstep(0.44, 0.93, progress), gentle)


func finish_bow(king: Node3D) -> void:
	var model := king as StonePiece
	if model != null:
		_king_finish(model, 1.0, preferences.reduced_motion)


func _king_finish(king: StonePiece, fade: float, gentle: bool) -> void:
	match craft.theme:
		CraftPalette.Style.FORGE, CraftPalette.Style.WINTER:
			for finish in _changing_materials(king, "mated_finish"):
				finish.set_shader_parameter("finish_shift", fade)
			if not king.crown_lit.is_empty():
				var crest := king.crown_lit[0]
				crest.emission_energy_multiplier *= 1.0 - fade
				if craft.theme == CraftPalette.Style.WINTER:
					crest.albedo_color = craft.material_light.lerp(Color("#e1f4ff"), fade)
		CraftPalette.Style.CLOCK:
			var gearing := king.get_node_or_null("Taktwerk") as Node3D
			if gearing != null and not gentle:
				gearing.rotation.z = sin(fade * TAU * 2.18) * (1.0 - fade) * 1.21 - fade * 0.84


func _changing_materials(piece: Node3D, slot: String) -> Array[ShaderMaterial]:
	if piece.has_meta(slot):
		return piece.get_meta(slot)
	var finishes: Dictionary[ShaderMaterial, ShaderMaterial] = {}
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.material_override as ShaderMaterial
		if material == null or material.shader != SURFACE:
			continue
		if not finishes.has(material):
			finishes[material] = material.duplicate() as ShaderMaterial
		mesh.material_override = finishes[material]
	var result: Array[ShaderMaterial] = []
	result.assign(finishes.values())
	piece.set_meta(slot, result)
	return result

