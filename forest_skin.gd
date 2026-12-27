extends "res://stone_skin.gd"

const Forest = preload("res://forest_meshes.gd")
const ForestPiece = preload("res://forest_piece.gd")
const MOSS := Color("#a3bc65")
const BRONZE := Color("#d0a45f")
const WATER := Color("#a4ddc9")

var reach_mesh: ArrayMesh
var coil_mesh: ArrayMesh
var root_fork: ArrayMesh
var foliage_mesh: ArrayMesh
var root_bark: ShaderMaterial
var young_bark: ShaderMaterial
var green_leaf: ShaderMaterial
var autumn_leaf: ShaderMaterial


func _ready() -> void:
	super._ready()
	foliage_mesh = Forest.broadleaf()
	root_bark = Forest.wood(Color("#977046"), 17.0, 0.76)
	root_bark.set_shader_parameter("bark_texture", 0.72)
	young_bark = Forest.wood(Color("#b89463"), 22.0, 0.82)
	green_leaf = Forest.foliage(MOSS)
	autumn_leaf = Forest.foliage(BRONZE)
	reach_mesh = Forest.branch([
		Vector3(0, 0.068, 0), Vector3(-0.09, 0.037, 0.27),
		Vector3(0.13, 0.024, 0.56), Vector3(-0.06, 0.019, 0.78), Vector3(0.13, 0.025, 1.0)],
		[0.045, 0.038, 0.032, 0.021, 0.008], 6)
	coil_mesh = Forest.branch([
		Vector3(0.39, 0.025, 0.2), Vector3(0.25, 0.14, 0.39), Vector3(0.05, 0.40, 0.37),
		Vector3(-0.16, 0.62, 0.22), Vector3(-0.24, 0.76, 0.025), Vector3(-0.13, 0.87, -0.07)],
		[0.045, 0.054, 0.061, 0.042, 0.027, 0.008], 7)
	root_fork = Forest.branch([
		Vector3(0.25, 0.14, 0.39), Vector3(0.31, 0.27, 0.52), Vector3(0.24, 0.43, 0.43),
		Vector3(0.14, 0.53, 0.30), Vector3(0.054, 0.57, 0.27)],
		[0.035, 0.037, 0.025, 0.017, 0.004], 7, 0.32)


func move_sound(symbol: String, striking: bool) -> void:
	var profile := motions.for_piece(symbol)
	audio.play_effect("schaben", (0.32 if striking else 0.22) * lerpf(0.7, 1.0, profile.landing_weight), profile.pitch)


func move_piece(piece: Node3D, symbol: String, start: Vector3, target: Vector3,
		progress: float, contact: float, striking: bool, leap_over := false, gentle := false,
		starting_gesture := 0.0) -> void:
	super.move_piece(piece, symbol, start, target, progress, contact, striking, leap_over, gentle, starting_gesture)
	if gentle:
		return
	var profile := motions.for_piece(symbol)
	var grip_time := contact * polish.forest_grip_fraction
	var pull := smoothstep(grip_time * 0.56, contact, progress)
	var windup := smoothstep(0.0, grip_time * 0.64, progress) * (1.0 - smoothstep(grip_time * 0.64, contact, progress))
	var along := (target - start).normalized()
	if not leap_over:
		var native := piece.position
		var tug := 0.26 + profile.landing_weight * 0.18
		piece.position = native.lerp(start.lerp(target, pull), tug * smoothstep(0.0, grip_time, progress))
		piece.position.y = maxf(start.y, native.y - windup * 0.026)
		piece.rotation.x += along.z * 0.13 * windup
		piece.rotation.z -= along.x * 0.13 * windup
		var stretch := windup * (0.03 + profile.landing_weight * 0.022)
		piece.scale = Vector3(1.0 - stretch * 0.35, 1.0 + stretch, 1.0 - stretch * 0.35)
	var unfurl := smoothstep(0.015, grip_time, progress)
	var retract := smoothstep(contact - 0.014, minf(1.0, contact + 0.21), progress)
	var root_tip := start.lerp(target, unfurl).lerp(piece.position, retract)
	_show_reach(piece, root_tip, unfurl * (1.0 - retract), symbol)


func _show_reach(piece: Node3D, endpoint: Vector3, amount: float, symbol: String) -> void:
	var root := piece.get_node_or_null("TravelRoots") as Node3D
	if amount <= 0.016:
		if is_instance_valid(root):
			root.hide()
		return
	if root == null:
		root = Node3D.new()
		root.name = "TravelRoots"
		piece.add_child(root)
		root.top_level = true
		var material := green_leaf if symbol == symbol.to_upper() else autumn_leaf
		for offset: float in [-0.12, 0.0, 0.13]:
			var branch := Stage.shape(root, reach_mesh, root_bark, Vector3(offset, 0, 0))
			branch.rotation.y = offset * 1.19
			branch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var sprig := Stage.shape(branch, foliage_mesh, material, Vector3(0.10, 0.028, 0.86))
			sprig.scale = Vector3.ONE * 0.12
			sprig.rotation_degrees = Vector3(-45, 28, -29)
			sprig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var origin := Vector3(piece.global_position.x, Stage.BOARD_TOP + 0.008, piece.global_position.z)
	var tip := Vector3(endpoint.x, origin.y, endpoint.z)
	if origin.distance_to(tip) < 0.055:
		root.hide()
		return
	root.show()
	root.global_position = origin
	root.look_at(tip, Vector3.UP, true)
	root.scale = Vector3(0.63 + 0.46 * amount, 0.32 + amount * 0.87, origin.distance_to(tip))


func rest_piece(piece: Node3D, symbol: String, target: Vector3) -> void:
	var root := piece.get_node_or_null("TravelRoots")
	if root != null:
		piece.remove_child(root)
		root.queue_free()
	super.rest_piece(piece, symbol, target)


func attack_trace(_source: Vector3, _target: Vector3, _symbol: String, _seconds: float) -> void:
	# The reaching roots guide the eye to the target.
	pass


func landing(point: Vector3, symbol: String, seconds: float, direction := Vector3.ZERO) -> void:
	var profile := motions.for_piece(symbol)
	audio.play_effect("tritt", 0.47 * (0.45 + profile.landing_weight * 0.55), profile.pitch)
	if seconds < 0.035:
		return
	var ground := _effect("Wurzeltritt", point)
	_contact_print(ground, MOSS if symbol == symbol.to_upper() else BRONZE, direction, true, 0.42, seconds)
	if not preferences.reduced_motion:
		_leaf_ring(ground, 3 + roundi(profile.landing_weight), 0.37, 0.105, seconds, symbol == symbol.to_upper(), direction)
	ground.create_tween().tween_interval(seconds).finished.connect(ground.queue_free)


func contact_pose(piece: Node3D, settled: float, gentle: bool, direction := Vector3.ZERO) -> void:
	if not gentle:
		var model := piece as ForestPiece
		var profile := motions.for_piece(model.symbol)
		var bounce := sin(TAU * settled * 1.18) * pow(1.0 - settled, 1.82) * profile.landing_weight
		piece.scale = Vector3(1.0 + bounce * 0.055, 1.0 - bounce * 0.125, 1.0 + bounce * 0.055)
		piece.rotation += Vector3(direction.z, profile.lateral * 0.38, -direction.x) * bounce * 0.095
		var leaves := model.get_node("Leaves") as Node3D
		leaves.rotation += Vector3(-0.15, 0.09, 0.14) * (sin(TAU * settled * 1.44) * (1.0 - settled))


func react_to_capture(victim: StonePiece, point: Vector3, direction: Vector3, amount: float) -> void:
	var response := strike_response(victim.symbol)
	victim.position = point + direction * ((0.006 + response.y * 0.07) * amount)
	victim.rotation = Vector3(0, _rest_angle(victim.symbol), 0) \
		+ Vector3(direction.z, response.x, -direction.x) * (amount * 0.045)
	victim.pose(amount * (0.16 + response.z * 0.12), 0.0)


func capture_follow_through(elapsed: float, available: float) -> float:
	var clearance := minf(available * 0.78, polish.forest_sink_seconds) * 0.67
	return smoothstep(clearance, minf(available, clearance + 0.19), elapsed)


func impact_style() -> ImpactStyle:
	return ImpactStyle.FOREST


func impact_colors() -> PackedColorArray:
	return PackedColorArray([MOSS, BRONZE])


func animate_capture(victim: StonePiece, point: Vector3, symbol: String, strength: float, seconds: float, direction: Vector3) -> void:
	var ground := _effect("Wurzelgriff", point)
	var fresh := symbol == symbol.to_upper()
	audio.play_piece_effect("kontakt", symbol, 0.65 + strength * 0.21, 1.10 - strength * 0.21)
	_contact_print(ground, MOSS if fresh else BRONZE, direction, true, 0.55 + strength * 0.16, minf(seconds, 0.52))
	if preferences.reduced_motion or seconds < 0.17 or not is_instance_valid(victim):
		if is_instance_valid(victim):
			victim.hide()
		_wood_tail(ground, symbol, strength, seconds, direction)
		ground.create_tween().tween_interval(seconds).finished.connect(ground.queue_free)
		return
	var motion := fracture_motion(symbol)
	var grasp := _roots(ground, maxi(3, roundi((4.0 + strength * 2.0) * motion.x)))
	grasp.rotation.y = atan2(direction.x, direction.z)
	var before := victim.position
	var orientation := victim.rotation
	var profile := strike_response(symbol)
	var sink_time := minf(seconds * 0.78, polish.forest_sink_seconds + strength * 0.14)
	var tug := ground.create_tween().set_parallel(true)
	tug.tween_method(_sink_piece.bind(victim as ForestPiece, grasp, before, orientation, direction, strength, profile.x, motion),
		0.0, 1.0, sink_time)
	tug.tween_callback(audio.play_effect.bind("schaben", 0.33 + strength * 0.20, 1.02 - 0.15 * strength)).set_delay(sink_time * 0.28)
	var leaf_start := sink_time * 0.54
	tug.tween_callback(_wood_tail.bind(ground, symbol, strength, seconds - leaf_start, direction)).set_delay(leaf_start)
	tug.chain().tween_callback(victim.hide)
	ground.create_tween().tween_interval(seconds).finished.connect(ground.queue_free)


func _sink_piece(age: float, victim: ForestPiece, grasp: Node3D, start: Vector3, orientation: Vector3,
		direction: Vector3, strength: float, twist: float, motion: Vector3) -> void:
	var recoil := smoothstep(0.0, 0.21, age) * (1.0 - smoothstep(0.24, 0.74, age))
	var clamp_roots := smoothstep(0.10, 0.41, age)
	var sink := smoothstep(0.37 + (motion.y - 1.0) * 0.08, 0.96, age)
	grasp.scale = Vector3(1.26 - clamp_roots * 0.47, maxf(0.03, (0.18 + clamp_roots * 0.90) * (1.0 - sink)),
		1.26 - clamp_roots * 0.47)
	grasp.position = direction * (recoil * 0.10) - Vector3.UP * (0.015 + sink * 0.35)
	victim.position = start + direction * ((0.15 + strength * 0.09) * recoil * motion.z) - Vector3.UP * (sink * 0.75)
	victim.scale = Vector3.ONE * lerpf(1.0, 0.27, sink)
	victim.rotation = orientation + Vector3(direction.z, 0.22 + twist * 0.72, -direction.x) * (recoil * 0.33 - sink * 0.29)
	victim.wilt(sink * 0.93)
	grasp.visible = sink < 0.995


func shatter(point: Vector3, symbol: String, strength: float, seconds: float, direction := Vector3.ZERO) -> void:
	animate_capture(null, point, symbol, strength, seconds, direction)


func _wood_tail(ground: Node3D, symbol: String, strength: float, seconds: float, direction: Vector3) -> void:
	audio.play_piece_effect("splitter", symbol, 0.43 + strength * 0.35, 1.13 - 0.23 * strength)
	if symbol.to_lower() == "q":
		audio.play_effect("damenbruch", polish.queen_resonance_volume * 0.64)
	var green := symbol == symbol.to_upper()
	var motion := fracture_motion(symbol)
	var count := 5 if preferences.reduced_motion else roundi((8.0 + strength * 13.0) * motion.x)
	_leaf_ring(ground, count, (0.53 + 0.27 * strength) * motion.x, (0.20 + strength * 0.19) * motion.y,
		seconds, green, direction * motion.z)
	if strength > 0.76 and not preferences.reduced_motion:
		var afterfall := ground.create_tween()
		var wait := seconds * 0.23
		afterfall.tween_interval(wait)
		afterfall.tween_callback(_leaf_ring.bind(ground, 6, 0.80, 0.45, seconds - wait, not green, direction * 0.38))


func renewal(point: Vector3, symbol: String, seconds: float) -> void:
	audio.play_effect("umwandlung", 0.85)
	var growth := _effect("Wurzelknospe", point)
	_pulse(growth, WATER, 0.53, seconds, 0.018)
	if not preferences.reduced_motion:
		var cage := _roots(growth, 6)
		var bloom := cage.create_tween()
		bloom.tween_method(func(age: float) -> void:
			var climb := smoothstep(0.0, 0.34, age)
			var unfold := smoothstep(0.34, 0.84, age)
			cage.rotation.y = age * 0.57
			cage.scale = Vector3(0.62 + unfold * 0.61, maxf(0.02, climb * (1.0 - unfold)), 0.62 + unfold * 0.61),
			0.0, 1.0, seconds)
		_leaf_ring(growth, 12, 0.63, 0.31, seconds, symbol == symbol.to_upper())
	growth.create_tween().tween_interval(seconds).finished.connect(growth.queue_free)


func promotion_pose(pawn: Node3D, promoted: StonePiece, reveal: float, gentle: bool) -> void:
	if gentle:
		super.promotion_pose(pawn, promoted, reveal, true)
		return
	var seal := smoothstep(0.0, 0.46, reveal)
	pawn.scale = Vector3.ONE * lerpf(1.0, 0.15, seal)
	pawn.visible = reveal < 0.49
	promoted.visible = reveal > 0.19
	var growth := smoothstep(0.18, 0.78, reveal)
	var fall := smoothstep(0.74, 0.90, reveal)
	var spring := sin(PI * smoothstep(0.88, 1.0, reveal)) * 0.083
	promoted.position.y = Stage.BOARD_TOP + growth * (1.0 - fall) * 0.14
	promoted.scale = Vector3(0.27 + growth * 0.73 + spring * 0.28,
		maxf(0.045, growth - spring), 0.27 + growth * 0.73 + spring * 0.28)
	promoted.pose(sin(PI * growth) * 0.64, _crown_light_scale())


func promotion_landing(point: Vector3, symbol: String, seconds: float) -> void:
	super.promotion_landing(point, symbol, seconds)
	if seconds > 0.035:
		var pool := _effect("Quellwasser", point)
		_pulse(pool, WATER, 1.07, seconds, 0.026)
		_pulse(pool, Color("#6daaa5"), 0.69, seconds * 0.72, 0.022)
		pool.create_tween().tween_interval(seconds).finished.connect(pool.queue_free)


func bow_king(king: StonePiece, square: Vector3, attacker: Vector3, progress: float, gentle := false) -> void:
	var forward := (attacker - square).normalized()
	var wilt := smoothstep(0.42, 0.86, progress)
	var tilt := (0.10 if gentle else 0.22) * wilt
	king.basis = Basis(Vector3.UP.cross(forward).normalized(), tilt) * Basis(Vector3.UP, _rest_angle(king.symbol))
	king.position = square + Vector3.UP * (0.30 * sin(tilt))
	(king as ForestPiece).wilt(wilt)


func finish_bow(king: Node3D) -> void:
	if is_instance_valid(king):
		(king as ForestPiece).wilt(1.0)


func check(point: Vector3, mate: bool, seconds: float) -> void:
	if not mate:
		super.check(point, mate, seconds)
		return
	audio.play_effect("matt", 0.92)
	var falls := _effect("Welkes Kronenlaub", point)
	_pulse(falls, BRONZE, 0.79, seconds, 0.024)
	if not preferences.reduced_motion:
		_leaf_ring(falls, 17, 0.68, 0.66, minf(seconds, 1.0), false)
	falls.create_tween().tween_interval(seconds).finished.connect(falls.queue_free)


func victory_effect(piece: StonePiece, seconds: float) -> void:
	if seconds < 0.045:
		return
	var canopy := _effect("Frisches Siegeslaub", piece.position)
	audio.play_effect("sieg", 0.54)
	_pulse(canopy, MOSS, 0.7, seconds, 0.033)
	_light_impulse(canopy, Color("#ffd996"), 0.72, minf(seconds, 0.52))
	if not preferences.reduced_motion:
		_leaf_ring(canopy, 19, 0.80, 0.57, seconds, true)
	canopy.create_tween().tween_interval(seconds).finished.connect(canopy.queue_free)


func victory_pose(piece: StonePiece, progress: float, gentle: bool) -> void:
	super.victory_pose(piece, progress, gentle)
	if not gentle:
		var leaves := piece.get_node("Leaves") as Node3D
		var unroll := sin(PI * smoothstep(0.10, 0.90, progress))
		leaves.scale = Vector3.ONE * (1.0 + unroll * 0.54)


func _roots(host: Node3D, count: int) -> Node3D:
	var circle := Node3D.new()
	host.add_child(circle)
	circle.scale = Vector3.ONE * 0.02
	for index in range(count):
		var root := Stage.shape(circle, coil_mesh, root_bark, Vector3.ZERO)
		root.rotation.y = TAU * index / count
		root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tendril := Stage.shape(root, root_fork, young_bark, Vector3.ZERO)
		tendril.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return circle


func _leaf_ring(host: Node3D, count: int, radius: float, lift: float, seconds: float, fresh: bool,
		direction := Vector3.ZERO) -> void:
	var density := mini(count, polish.dust_particles) if not preferences.reduced_motion else count
	if density <= 0 or seconds <= 0.0:
		return
	var fall := host.create_tween().set_parallel(true)
	for index in range(density):
		var angle := TAU * float(index) / density + random.randf_range(-0.14, 0.14)
		var ray := Vector3(sin(angle), 0, cos(angle))
		if not preferences.reduced_motion:
			ray = (ray + direction * 0.63).normalized()
		var material := green_leaf if fresh and index % 4 != 0 else autumn_leaf
		var leaf := Stage.shape(host, foliage_mesh, material, ray * radius * 0.54)
		var width := random.randf_range(0.091, 0.17)
		leaf.scale = Vector3.ONE * 0.01
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if preferences.reduced_motion:
			leaf.position = ray * radius + Vector3.UP * 0.014
			leaf.rotation = Vector3(-1.49, angle, 0)
			fall.tween_property(leaf, "scale", Vector3.ONE * width, seconds * 0.42)
		else:
			fall.tween_method(_drift_leaf.bind(leaf, ray, angle, radius, lift * random.randf_range(0.68, 1.29), width),
				0.0, 1.0, seconds * random.randf_range(0.82, 1.0))


func _drift_leaf(age: float, leaf: MeshInstance3D, direction: Vector3, angle: float,
		radius: float, lift: float, width: float) -> void:
	var reach := smoothstep(0.0, 0.70, age)
	var sway := sin(PI * age) * sin(angle + age * 8.0)
	leaf.position = direction * radius * (0.43 + reach * 0.68) + direction.cross(Vector3.UP) * sway * 0.18
	leaf.position.y = 0.017 + lift * sin(PI * pow(age, 0.66))
	leaf.rotation = Vector3(-0.50 - reach * 0.95 + sway * 0.55, angle + age * 2.5, sway * 0.47)
	leaf.scale = Vector3.ONE * width * smoothstep(0.0, 0.23, age) * (1.0 - smoothstep(0.73, 1.0, age))
