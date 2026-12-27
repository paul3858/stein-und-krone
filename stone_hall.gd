extends Node3D

const Stage = preload("res://chess_stage.gd")
const Camera = preload("res://stone_camera.gd")
const ArenaSet = preload("res://arena_set.gd")
const Geometry = preload("res://stone_arena_geometry.gd")
const PolishProfile = preload("res://polish_profile.gd")
const MIST_SHADER = preload("res://cinematic_mist.gdshader")
const CONTACT_SHADE = preload("res://piece_contact.gdshader")
const BackgroundQuality = preload("res://background_quality.gd")
const LOCATIONS := ["Königshalle", "Wachgang", "Kapelle", "Seitengewölbe", "Thronsaal"]
const CAMERA_MIN := Vector3(-Geometry.HALL_CAMERA_RADIUS, Geometry.HALL_FLOOR + 0.12, -Geometry.HALL_CAMERA_RADIUS)
const CAMERA_MAX := Vector3(Geometry.HALL_CAMERA_RADIUS, Geometry.HALL_CEILING - 0.12, Geometry.HALL_CAMERA_RADIUS)
const ROOM_CUT := 0.46
const EVENTS := [Camera.Event.ROOK_CAPTURE, Camera.Event.PROMOTION, Camera.Event.QUEEN_CAPTURE, Camera.Event.MATE]

var stage: Stage
var polish: PolishProfile
var arenas: ArenaSet
var base: Geometry
var prepared_base: Geometry
var rooms: Dictionary[int, Geometry] = {}
var shot_origin: Node3D
var active_room: Geometry
var active_kind: int = Camera.Event.ORDINARY
var match_room_cut := false
var include_closeups := true
var mist: ShaderMaterial
var vapor: MeshInstance3D
var light_rig: Node3D
var spotlight: SpotLight3D
var backlight: OmniLight3D
var contact_shades: Array[MeshInstance3D] = []
var background_visibility: Dictionary[Node3D, bool] = {}
var blend := 0.0
var cut_cover := 0.0
var gameplay := false
var bright_gameplay := true
var camera_side := Vector3.BACK
var previous_side := Vector3.ZERO
var previous_base_strength := -1.0
var retired := false
## Keep the hall and its building geometry alive while an awaited frame is
## outstanding. The retired-view disposer waits for this flag to clear.
var preparing_rooms := false
var background_quality := BackgroundQuality.new()
var background_measurement_available := DisplayServer.get_name() != "headless"
var building_geometry: Geometry


func _ready() -> void:
	var names := location_names()
	if prepared_base != null:
		base = prepared_base
		base.reparent(self, false)
		base.name = names[Camera.Event.ORDINARY]
		prepared_base = null
	else:
		base = _make_geometry(Camera.Event.ORDINARY, self, names[Camera.Event.ORDINARY])
	shot_origin = Node3D.new()
	shot_origin.name = "Nahaufnahme"
	add_child(shot_origin)
	if include_closeups:
		for event: int in EVENTS:
			rooms[event] = _make_geometry(event, shot_origin, names[event])
		_build_lights()
	shot_origin.hide()


func _process(delta: float) -> void:
	if not background_measurement_available or not gameplay or retired or not is_visible_in_tree():
		return
	if Engine.time_scale > 0.0001 and background_quality.sample(delta / Engine.time_scale):
		_apply_background_quality()


func set_background_quality_auto(enabled: bool) -> void:
	if background_quality.set_enabled(enabled):
		_apply_background_quality()


func _apply_background_quality() -> void:
	var reduced := background_quality.reduced
	if is_instance_valid(base):
		base.set_background_reduced(reduced)
	for geometry in rooms.values():
		geometry.set_background_reduced(reduced)
	if is_instance_valid(building_geometry):
		building_geometry.set_background_reduced(reduced)


func location_names() -> Array:
	return LOCATIONS


func _make_geometry(kind: int, parent: Node3D, title: String) -> Geometry:
	var geometry := create_geometry(stage.palette)
	geometry.name = title
	geometry.hide()
	parent.add_child(geometry)
	geometry.build(kind, stage.palette, arenas.scene_for(kind) if arenas != null else null)
	return geometry


func create_geometry(_colors: Stage.Palette) -> Geometry:
	return Geometry.new()


func queue_prepare_rooms(available: Callable, reduced: Callable) -> void:
	if preparing_rooms or retired:
		return
	preparing_rooms = true
	_run_queued_rooms.call_deferred(available, reduced)

func _run_queued_rooms(available: Callable, reduced: Callable) -> void:
	if not retired and is_inside_tree():
		await prepare_rooms(available, reduced)
	preparing_rooms = false

func prepare_rooms(available: Callable, reduced: Callable) -> void:
	if retired:
		return
	_build_lights()
	light_rig.hide()
	await get_tree().process_frame
	if not is_inside_tree() or retired:
		return
	if base.pending_base_details:
		base.build_cancelled = _is_retired
		base.build_available = available
		await base.finish_playable()
		if not is_inside_tree() or retired:
			return
		_refresh_base(blend)
	var names := location_names()
	for event: int in EVENTS:
		# Give the playable board a frame before preparing each optional room.
		await get_tree().process_frame
		while is_inside_tree() and not retired and not available.call():
			await get_tree().process_frame
		if not is_inside_tree() or retired:
			return
		var geometry := create_geometry(stage.palette)
		geometry.name = names[event]
		geometry.build_cancelled = _is_retired
		geometry.build_available = available
		geometry.set_background_reduced(background_quality.reduced)
		geometry.hide()
		shot_origin.add_child(geometry)
		building_geometry = geometry
		var scene := arenas.scene_for(event) if arenas != null else null
		await geometry.build_in_steps(event, stage.palette, scene)
		building_geometry = null
		if not is_inside_tree() or retired:
			return
		geometry.set_motion(reduced.call(), polish.forest_breeze)
		rooms[event] = geometry


func retire() -> void:
	retired = true
	set_process(false)
	hide()


func _is_retired() -> bool:
	return retired


func set_gameplay(enabled: bool, bright: bool) -> void:
	gameplay = enabled
	bright_gameplay = bright
	if not enabled and background_quality.reset():
		_apply_background_quality()
	stage.show_floor(not enabled)
	_refresh_base(blend)


func set_bright(bright: bool) -> void:
	bright_gameplay = bright
	_refresh_base(blend)


func set_motion(reduced: bool) -> void:
	base.set_scenery_motion(reduced)
	base.set_motion(reduced, polish.forest_breeze)
	for geometry in rooms.values():
		geometry.set_scenery_motion(reduced)
		geometry.set_motion(reduced, polish.forest_breeze)


func orient(position: Vector3) -> void:
	if base.closed_interior:
		return
	camera_side = Vector3(position.x, 0.0, position.z).normalized()
	if base.visible and not previous_side.is_equal_approx(camera_side):
		previous_side = camera_side
		base.orient(camera_side)


func confine_camera(camera: Camera3D, viewport: Vector2, board_area := Rect2()) -> void:
	if not gameplay:
		return
	# A translation along the optical axis leaves orthographic framing and picking unchanged.
	# Each ray origin must start inside the room, including the corners in portrait mode.
	var axis := camera.global_basis.z
	var lower := _camera_lower_bound()
	if not base.closed_interior:
		if axis.y < 0.00001:
			return
		var floor_height := lower.y if shot_origin.visible else Geometry.FLOOR_LEVEL + 0.045
		var lowest := INF
		for origin in _camera_origins(camera, Rect2(Vector2.ZERO, viewport)):
			lowest = minf(lowest, origin.y)
		camera.global_position += axis * maxf(0.0, (floor_height - lowest) / axis.y)
		return
	var permitted := _camera_travel(camera, Rect2(Vector2.ZERO, viewport), axis, lower)
	var board_travel := -INF
	if board_area.has_area():
		# The near plane must stay behind the board and the pieces as well as inside the hall.
		var subjects := Stage.BOARD_BOUNDS
		subjects.end.y = 1.7
		var nearest := subjects.get_support(axis)
		board_travel = axis.dot(nearest - camera.global_position) + camera.near + 0.1
		permitted.x = maxf(permitted.x, board_travel)
	var travel := 0.0
	if permitted.x > permitted.y and board_area.has_area():
		# In tall windows the outer rays may span more than the hall. Keep the
		# playable view inside the room even if its surroundings reach the walls.
		if permitted.is_finite():
			travel = (permitted.x + permitted.y) * 0.5
		permitted = _camera_travel(camera, board_area, axis, lower)
		permitted.x = maxf(permitted.x, board_travel)
	if permitted.x <= permitted.y:
		camera.global_position += axis * clampf(travel, permitted.x, permitted.y)


func _camera_travel(camera: Camera3D, view: Rect2, axis: Vector3, lower: Vector3) -> Vector2:
	var permitted := Vector2(-INF, INF)
	for origin in _camera_origins(camera, view):
		for component in range(3):
			if absf(axis[component]) < 0.00001:
				if origin[component] < lower[component] or origin[component] > CAMERA_MAX[component]:
					return Vector2(INF, -INF)
				continue
			var a := (lower[component] - origin[component]) / axis[component]
			var b := (CAMERA_MAX[component] - origin[component]) / axis[component]
			permitted.x = maxf(permitted.x, minf(a, b))
			permitted.y = minf(permitted.y, maxf(a, b))
	return permitted


func camera_inside(camera: Camera3D, viewport: Vector2, board_area := Rect2()) -> bool:
	var tolerance := Vector3.ONE * 0.002
	var lower := _camera_lower_bound()
	var view := board_area if base.closed_interior and board_area.has_area() else Rect2(Vector2.ZERO, viewport)
	for origin in _camera_origins(camera, view):
		if not base.closed_interior:
			var floor_height := lower.y if shot_origin.visible else Geometry.FLOOR_LEVEL + 0.045
			if origin.y < floor_height - tolerance.y:
				return false
			continue
		if origin.clamp(lower - tolerance, CAMERA_MAX + tolerance) != origin:
			return false
	return true


func _camera_lower_bound() -> Vector3:
	var bounds := CAMERA_MIN
	if shot_origin.visible:
		bounds.y = Geometry.SHOT_FLOOR + 0.045
	return bounds


func _camera_origins(camera: Camera3D, view: Rect2) -> PackedVector3Array:
	return PackedVector3Array([camera.global_position, camera.project_ray_origin(view.position),
		camera.project_ray_origin(Vector2(view.end.x, view.position.y)), camera.project_ray_origin(view.end),
		camera.project_ray_origin(Vector2(view.position.x, view.end.y))])


func begin(center: Vector3, heading: float, background_pieces: Array[Node3D],
		kind: int = Camera.Event.QUEEN_CAPTURE) -> void:
	reset()
	active_room = rooms.get(kind)
	if active_room == null:
		return
	active_kind = kind
	shot_origin.position = Vector3(center.x, 0.0, center.z)
	shot_origin.rotation.y = deg_to_rad(heading)
	light_rig.transform = shot_origin.transform
	for piece in background_pieces:
		background_visibility[piece] = piece.visible
	_style_shot(kind)
	present(0.0, center, 0.0, bright_gameplay)


func present(amount: float, focus: Vector3, progress: float, bright: bool) -> void:
	if active_room == null:
		return
	var in_room := amount >= ROOM_CUT
	blend = float(in_room)
	cut_cover = 0.0 if match_room_cut else 1.0 - smoothstep(0.025, polish.room_cut_feather, absf(amount - ROOM_CUT))
	var cover := smoothstep(0.035, 0.73, amount)
	shot_origin.visible = in_room
	stage.show_board(not in_room)
	active_room.visible = in_room
	light_rig.visible = in_room or (match_room_cut and cover > 0.005)
	active_room.present(blend, bright, polish)
	_refresh_base(blend)
	for piece in background_visibility:
		if is_instance_valid(piece):
			piece.visible = not in_room and background_visibility[piece]
	vapor.visible = polish.hall_mist > 0.0 and cover > 0.03
	mist.set_shader_parameter("opacity", cover * polish.hall_mist * (0.18 if bright else 0.095))
	mist.set_shader_parameter("drift", progress * 2.4)
	var marker := shot_origin.to_local(focus)
	var target := Vector3(marker.x * 0.52, 0.41, marker.z * 0.46)
	var lateral := 0.0
	if active_kind == Camera.Event.QUEEN_CAPTURE:
		lateral = -1.12
	elif active_kind == Camera.Event.ROOK_CAPTURE:
		lateral = -0.65
	spotlight.position.x = marker.x * 0.35 + lateral
	spotlight.position.z = marker.z * 0.30 - 0.36
	spotlight.look_at(shot_origin.to_global(target), Vector3.FORWARD)
	spotlight.light_energy = cover * polish.closeup_key_energy * (1.14 if bright else 0.70) * polish.light_energy
	backlight.light_energy = cover * polish.closeup_rim_energy * (1.0 if bright else 0.62)
	active_room.illuminate_beam(marker, cover, progress, bright, polish)
	stage.cinematic_lighting(amount)


func shade_subjects(first: Node3D, second: Node3D) -> void:
	if not shot_origin.visible:
		return
	var subjects := [first, second]
	for index in range(contact_shades.size()):
		var shade := contact_shades[index]
		var subject: Node3D = subjects[index]
		shade.visible = is_instance_valid(subject) and subject.visible and subject.position.y > Stage.BOARD_TOP - 0.14
		if not shade.visible:
			continue
		var point := subject.global_position
		var elevation := clampf((point.y - Stage.BOARD_TOP) / 0.63, 0.0, 1.0)
		point.y = Geometry.SHOT_FLOOR + 0.004
		shade.global_position = point
		var breadth := clampf(subject.scale.x, 0.24, 1.2) * lerpf(0.86, 1.36, elevation)
		shade.scale = Vector3(breadth, 1.0, breadth)
		var ink := shade.material_override as ShaderMaterial
		ink.set_shader_parameter("density", lerpf(0.48, 0.14, elevation) * clampf(subject.scale.y, 0.12, 1.0))
		ink.set_shader_parameter("contact", 1.0 - elevation)


func reset() -> void:
	if active_room != null:
		for piece in background_visibility:
			if is_instance_valid(piece):
				piece.visible = background_visibility[piece]
		background_visibility.clear()
		active_room.hide()
		active_room = null
		active_kind = Camera.Event.ORDINARY
		shot_origin.hide()
		light_rig.hide()
		spotlight.light_energy = 0.0
		backlight.light_energy = 0.0
		stage.cinematic_lighting(0.0)
	blend = 0.0
	cut_cover = 0.0
	stage.show_board(true)
	_refresh_base(0.0)


func _refresh_base(amount: float) -> void:
	var strength := 1.0 - smoothstep(0.10, 0.75, amount)
	base.visible = gameplay and (base.closed_interior or strength > 0.005)
	if not base.visible:
		return
	base.present(strength, bright_gameplay, polish)
	if not is_equal_approx(previous_base_strength, strength) or not previous_side.is_equal_approx(camera_side):
		previous_base_strength = strength
		previous_side = camera_side
		base.orient(camera_side)


func _build_lights() -> void:
	light_rig = Node3D.new()
	light_rig.name = "Licht der Nahaufnahme"
	add_child(light_rig)
	light_rig.hide()
	mist = ShaderMaterial.new()
	mist.shader = MIST_SHADER
	var vapor_plane := PlaneMesh.new()
	vapor_plane.size = Vector2(16.0, 13.0)
	vapor = Stage.shape(shot_origin, vapor_plane, mist, Vector3(0, 0.12, -1.4))
	vapor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spotlight = SpotLight3D.new()
	spotlight.position.y = 3.9
	spotlight.spot_range = 7.3
	spotlight.spot_attenuation = 0.78
	spotlight.light_energy = 0.0
	spotlight.shadow_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	spotlight.light_size = 0.18
	spotlight.shadow_bias = 0.05
	spotlight.shadow_normal_bias = 0.83
	light_rig.add_child(spotlight)
	backlight = OmniLight3D.new()
	backlight.position = Vector3(0.92, 1.62, -2.35)
	backlight.omni_range = 5.3
	backlight.light_energy = 0.0
	light_rig.add_child(backlight)
	var contact_plane := PlaneMesh.new()
	contact_plane.size = Vector2(1.05, 0.98)
	for index in range(2):
		var ink := ShaderMaterial.new()
		ink.shader = CONTACT_SHADE
		var shade := Stage.shape(shot_origin, contact_plane, ink, Vector3.ZERO)
		shade.name = "Kontaktschatten%d" % (index + 1)
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.hide()
		contact_shades.append(shade)


func _style_shot(kind: int) -> void:
	match kind:
		Camera.Event.ROOK_CAPTURE:
			spotlight.light_color = Color("#ffcf99")
			spotlight.spot_angle = 24.0
			backlight.light_color = Color("#6a9196")
		Camera.Event.PROMOTION:
			spotlight.light_color = Color("#e6f4ce")
			spotlight.spot_angle = 27.0
			backlight.light_color = Color("#75bbb6")
		Camera.Event.QUEEN_CAPTURE:
			spotlight.light_color = Color("#ffd6aa")
			spotlight.spot_angle = 37.0
			backlight.light_color = Color("#719cae")
		Camera.Event.MATE:
			spotlight.light_color = Color("#ffcd84")
			spotlight.spot_angle = 43.0
			backlight.light_color = Color("#ce9c62")
