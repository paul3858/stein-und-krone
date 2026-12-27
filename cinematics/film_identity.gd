extends Node3D
## Film-only transformation. The board model is supplied by the active stage.
## All poses are absolute so seeking and skipping never accumulate transforms.

const GuardianForms := preload("res://cinematics/guardian_forms.gd")
const ClockworkFilmDetail := preload("res://cinematics/clockwork_film_detail.gd")
const WorldFilmDetails := preload("res://cinematics/world_film_details.gd")
const AssetManifest := preload("res://cinematics/film_asset_manifest.gd")
const SculptureA := preload("res://cinematics/film_guardian_sculpture_a.gd")
const SculptureB := preload("res://cinematics/film_guardian_sculpture_b.gd")
const VariantForms := preload("res://cinematics/film_form_variants_047.gd")
const Species := preload("res://cinematics/film_species.gd")

const HEIGHTS := {"P": 1.42, "N": 1.68, "B": 1.78, "R": 1.58, "Q": 1.90, "K": 1.96}
const PANELS := {"P": 4, "N": 5, "B": 6, "R": 6, "Q": 8, "K": 8}
const PALETTES := {
	"stone": [Color("#8c9295"), Color("#dfbc82")],
	"forest": [Color("#59784a"), Color("#c0b873")],
	"forge": [Color("#a55432"), Color("#ffc276")],
	"winter": [Color("#73a9bd"), Color("#daf3fc")],
	"clockwork": [Color("#75583d"), Color("#eac477")],
	"coral": [Color("#bd7378"), Color("#85e1d3")],
	"astral": [Color("#645498"), Color("#c1bbff")],
	"porcelain": [Color("#476f9d"), Color("#eed7a3")],
	"jade": [Color("#287d68"), Color("#b5e3a9")],
	"aurora": [Color("#4d94a2"), Color("#b9f4dc")],
}
const PROFILE := {
	"P": Vector2(0.86, 0.79), "N": Vector2(0.92, 1.06), "B": Vector2(0.75, 1.20),
	"R": Vector2(1.13, 0.82), "Q": Vector2(1.08, 1.14), "K": Vector2(0.95, 1.27),
}
# Lower radius, upper radius, upper rotation and upper height for each form.
# The pieces retain different silhouettes even when the camera circles them.
const SILHOUETTES := {
	"P": Vector4(0.34, 0.25, 0.0, -0.035),
	"N": Vector4(0.33, 0.39, 0.19, 0.045),
	"B": Vector4(0.29, 0.26, 0.38, 0.075),
	"R": Vector4(0.41, 0.42, 0.0, -0.035),
	"Q": Vector4(0.35, 0.47, 0.12, 0.035),
	"K": Vector4(0.32, 0.29, 0.0, 0.085),
}

static var _assets: Dictionary = {}

var guardian: Node3D
var legacy_guardian: Node3D
var themed_form: Node3D
var normal_anchor: Node3D
var plates: MultiMeshInstance3D
var trim: MultiMeshInstance3D
var details: MultiMeshInstance3D
var panel_count := 0
var skin_index := 0
var skin := "stone"
var kind := "P"
var normal_scale := 1.0
var amount := 0.0
var original_piece: Node3D
var _original_state: Dictionary = {}
var _opening_proxy: Node3D
var _normal_model: Node3D
var _rest_local_basis := Basis.IDENTITY
var _rest_world_basis := Basis.IDENTITY
var _sculpture_style := 0
var _film_variant := 0
var _variant_form: Node3D
var _light_side := true

## The actor retains its position and animation pivots. References to its old
## children remain valid when they are moved under the guardian container.
func setup(actor: Node3D, symbol: String, light_side: bool, factory: Callable, skin_id: String) -> void:
	_light_side = light_side
	kind = symbol.to_upper()
	if not HEIGHTS.has(kind):
		kind = "P"
	var id := skin_id if PALETTES.has(skin_id) else "stone"
	skin = id
	skin_index = PALETTES.keys().find(id)
	panel_count = int(PANELS[kind])
	var original := actor.get_children()
	actor.add_child(self)
	guardian = Node3D.new()
	guardian.name = "Guardian"
	add_child(guardian)
	# World scripts still address the old parts while sampling. Keep their
	# hierarchy alive under a hidden parent until those scripts are retired.
	legacy_guardian = Node3D.new()
	legacy_guardian.name = "LegacyParts"
	legacy_guardian.visible = false
	guardian.add_child(legacy_guardian)
	for child: Node in original:
		actor.remove_child(child)
		legacy_guardian.add_child(child)
	themed_form = _create_themed_form(light_side)
	guardian.add_child(themed_form)
	_build_normal_anchor(light_side, factory)

	var data := _panel_assets(id)
	plates = _instances(data[0], data[2], "FoldedPlates")
	trim = _instances(data[1], data[3], "PlateInlays")
	details = _instances(data[4], data[3], "MovingDetails")
	sample(0.0)

## Change only the visible identity of a prepared promotion. Keep legacy parts
## under their original nodes because world scripts still hold references.
## A bound board piece may never be replaced by a preview identity.
func retarget(symbol: String, light_side: bool, factory: Callable) -> bool:
	var next := symbol.to_upper()
	if not HEIGHTS.has(next) or is_instance_valid(original_piece) or not _original_state.is_empty():
		return false
	if next == kind:
		return true
	_light_side = light_side
	kind = next
	panel_count = int(PANELS[kind])
	themed_form.free()
	normal_anchor.free()
	themed_form = _create_themed_form(light_side)
	guardian.add_child(themed_form)
	_variant_form = null
	_attach_variant_form()
	_build_normal_anchor(light_side, factory)
	for batch: MultiMeshInstance3D in [plates, trim, details]:
		batch.multimesh.instance_count = panel_count * 2
	sample(amount)
	return true

## Called by the film world after setup. The original board node remains
## untouched. Clockwork supplies its own articulated mechanisms.
func configure_film_variant(variant: int) -> void:
	_film_variant = clampi(variant, 0, 2)
	_attach_variant_form()

func _attach_variant_form() -> void:
	if is_instance_valid(_variant_form):
		_variant_form.free()
		_variant_form = null
	if _sculpture_style != 3 and skin != "clockwork" and _film_variant > 0 and is_instance_valid(themed_form):
		_variant_form = VariantForms.attach(themed_form, skin, kind, _film_variant, _light_side)

## The lightweight pivots are shared with the animation rig. Baked sculptures
## supply the visible meshes, while older or incomplete installations retain
## the existing procedural guardian as a fallback.
func _create_themed_form(light_side: bool) -> Node3D:
	var species_path := AssetManifest.species_path(skin, kind)
	if not species_path.is_empty() and ResourceLoader.exists(species_path):
		var species_form := GuardianForms.create_form(skin, kind, light_side, false)
		if Species.attach(species_form, skin, kind, light_side):
			_sculpture_style = 3
			return species_form
		species_form.free()
	var path := AssetManifest.sculpture_path(skin, kind)
	_sculpture_style = 0
	if not path.is_empty() and ResourceLoader.exists(path):
		var form := GuardianForms.create_form(skin, kind, light_side, false)
		if AssetManifest.FIRST_WORLDS.has(skin):
			_sculpture_style = 1
			SculptureA.attach(form, skin, kind, light_side)
		else:
			_sculpture_style = 2
			SculptureB.attach(form, skin, kind, light_side)
		return form
	var form := GuardianForms.create_form(skin, kind, light_side)
	if skin == "clockwork":
		ClockworkFilmDetail.attach(form, kind, light_side)
	else:
		WorldFilmDetails.attach(form, skin, kind, light_side)
	return form

func _build_normal_anchor(light_side: bool, factory: Callable) -> void:
	normal_anchor = Node3D.new()
	normal_anchor.name = "ChessIdentity"
	add_child(normal_anchor)
	var model: Node3D
	if factory.is_valid():
		model = factory.call(kind if light_side else kind.to_lower()) as Node3D
	if model == null:
		model = _fallback_piece(kind, light_side, skin)
	if model.has_method("pose"):
		model.call("pose", 0.0, 0.0)
	_normal_model = model
	_rest_local_basis = model.basis
	_rest_world_basis = model.basis.orthonormalized()
	model.process_mode = Node.PROCESS_MODE_DISABLED
	normal_anchor.add_child(model)
	# Keep the stage's geometry, material, orientation and scale at both ends.
	normal_scale = 1.0

## Replace the warm-up model only when a real move starts. The actual board node
## remains alive throughout the film and is returned before the viewport dies.
func bind_original(piece: Node3D) -> bool:
	if not is_instance_valid(piece) or piece.get_parent() == null or not _original_state.is_empty():
		return false
	if not piece.has_method("pose") or String(piece.get("symbol")).to_upper() != kind:
		return false
	_original_state = {
		"parent": piece.get_parent(), "owner": piece.owner,
		"transform": piece.transform, "visible": piece.visible,
		"process_mode": piece.process_mode,
	}
	_rest_local_basis = piece.basis
	_rest_world_basis = (piece.global_basis if piece.is_inside_tree() else piece.basis).orthonormalized()
	# The board is still visible through the opening dissolve. Keep only a
	# non-scripted visual copy there until the film fully covers the board.
	if piece.is_visible_in_tree():
		_opening_proxy = piece.duplicate(0) as Node3D
		if _opening_proxy != null:
			_opening_proxy.name = "FilmOpeningVisual"
			_opening_proxy.process_mode = Node.PROCESS_MODE_DISABLED
			piece.get_parent().add_child(_opening_proxy)
	if piece.has_method("stop_preview"):
		piece.call("stop_preview")
	piece.call("pose", 0.0, 0.0)
	for placeholder: Node in normal_anchor.get_children():
		placeholder.free()
	piece.reparent(normal_anchor, false)
	# The board's resting basis includes the side's facing direction.
	# Only the position belongs to the film's local coordinate system.
	piece.transform = Transform3D((_original_state.transform as Transform3D).basis, Vector3.ZERO)
	piece.process_mode = Node.PROCESS_MODE_DISABLED
	piece.show()
	original_piece = piece
	_normal_model = piece
	normal_scale = 1.0
	sample(amount)
	return true

func clear_opening_proxy() -> void:
	if is_instance_valid(_opening_proxy):
		_opening_proxy.hide()
		_opening_proxy.queue_free()
	_opening_proxy = null

## Return the original before its temporary parent is freed. The move
## coordinator sets the final board pose after this presentation-only handoff.
func release_original() -> void:
	clear_opening_proxy()
	if _original_state.is_empty():
		return
	if is_instance_valid(original_piece):
		var parent := _original_state.get("parent") as Node
		if is_instance_valid(parent) and not parent.is_queued_for_deletion():
			original_piece.reparent(parent, false)
			original_piece.transform = _original_state.transform
			original_piece.visible = _original_state.visible
			original_piece.process_mode = _original_state.process_mode
			var owner := _original_state.get("owner") as Node
			if is_instance_valid(owner) and owner.is_ancestor_of(original_piece):
				original_piece.owner = owner
			original_piece.call("pose", 0.0, 0.0)
		else:
			# Do not leave a board node owned by a film viewport being destroyed.
			original_piece.reparent(get_tree().root, false)
			original_piece.queue_free()
	original_piece = null
	_original_state.clear()

func _instances(shape: Mesh, material: Material, label: String) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = panel_count * 2
	node.name = label
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func sample(value: float, motion: float = 0.0, progress: float = 0.0) -> void:
	if not is_instance_valid(guardian):
		return
	amount = clampf(value, 0.0, 1.0)
	# The original piece retracts into the base as the guardian unfolds.
	var original := 1.0 - smoothstep(0.19, 0.72, amount)
	var opened := smoothstep(0.20, 0.88, amount)
	normal_anchor.visible = original > 0.001
	# The original folds down into its base while the outer structure opens.
	var width := maxf(0.001, sqrt(original))
	normal_anchor.scale = Vector3(width, maxf(0.001, original), width) * normal_scale
	normal_anchor.position.y = -0.018 * sin(amount * PI)
	normal_anchor.rotation = Vector3(-sin(amount * PI) * 0.045,
		sin(original * PI) * (0.20 if kind == "N" else 0.13), 0.0)
	# The room may face the action from a different direction. Match the board's
	# facing during the opening and return, then turn into the authored action.
	if is_instance_valid(_normal_model) and normal_anchor.is_inside_tree():
		var turn := smoothstep(0.22, 0.35, progress) * (1.0 - smoothstep(0.84, 0.94, progress))
		var facing := normal_anchor.global_basis.orthonormalized().inverse() * _rest_world_basis
		_normal_model.basis = facing.orthonormalized().slerp(_rest_local_basis.orthonormalized(), turn).scaled_local(_rest_local_basis.get_scale())
	if is_instance_valid(original_piece):
		original_piece.call("pose", sin(amount * PI) * 0.72, 0.0)
	guardian.visible = opened > 0.001
	var spring := sin(clampf((opened - 0.68) / 0.32, 0.0, 1.0) * PI)
	var spread := maxf(0.001, sqrt(opened) * (1.0 + spring * 0.035))
	guardian.scale = Vector3(spread, maxf(0.001, opened * (1.0 + spring * 0.025)), spread)
	if is_instance_valid(themed_form):
		themed_form.call("sample_form", opened, motion, progress)
		if _sculpture_style == 3:
			Species.sample(themed_form, skin, opened, motion, progress)
		elif _sculpture_style == 1:
			SculptureA.sample(themed_form, skin, opened, motion, progress)
		elif _sculpture_style == 2:
			SculptureB.sample(themed_form, skin, opened, motion, progress)
		elif skin == "clockwork":
			ClockworkFilmDetail.sample(themed_form, opened, motion, progress)
		else:
			WorldFilmDetails.sample(themed_form, skin, opened, motion, progress)
	if is_instance_valid(_variant_form):
		VariantForms.sample(_variant_form, opened, motion, progress)
	# Individual rows and hinges open at slightly different times.
	# Transition plates tuck into the finished world-specific body. Leaving them
	# around the finished sculpture would obscure its own silhouette and details.
	var retract := smoothstep(0.72, 0.995, amount)
	var panel_visible := amount > 0.035 and retract < 0.999
	plates.visible = panel_visible
	trim.visible = panel_visible
	details.visible = panel_visible
	if not panel_visible:
		return
	var form: Vector4 = SILHOUETTES[kind]
	var profile: Vector2 = PROFILE[kind]
	for row in range(2):
		for i in range(panel_count):
			var index := row * panel_count + i
			var delay := float((i * 3 + row * 2) % 7) * (0.018 if kind in ["N", "Q"] else 0.014)
			var rise := smoothstep(0.04 + delay, 0.55 + delay, amount)
			var settle := smoothstep(0.52 + delay * 0.5, 0.98, amount)
			var angle := TAU * float(i) / float(panel_count) + float(row) * PI / float(panel_count)
			var radial := Vector3(sin(angle), 0.0, cos(angle))
			var lift := rise
			var tilt := (1.0 - settle) * (0.25 + 0.65 * rise) + settle * 0.08
			var twist := 0.0
			match skin:
				"stone":
					lift = smoothstep(0.0, 0.85, rise)
					tilt *= 0.48
				"forest":
					tilt = (1.0 - settle) * (0.18 + rise * 0.9) - settle * 0.12
					twist = sin(rise * PI) * (0.19 if row == 0 else -0.19)
				"forge":
					lift = smoothstep(0.13, 0.83, rise)
					tilt *= 0.24
				"winter":
					lift = 1.0 - pow(1.0 - rise, 3.0)
					tilt *= 0.58
				"clockwork":
					tilt *= 0.10
				"coral":
					tilt *= 0.9
					twist = sin(rise * PI) * 0.23
				"astral":
					twist = sin(rise * PI) * 0.36
					tilt *= 0.40
				"porcelain":
					tilt *= 0.76
					twist = (1.0 - settle) * rise * (0.24 if row == 0 else -0.24)
				"jade":
					twist = smoothstep(0.0, 1.0, rise) * PI / 8.0
					tilt *= 0.16
				"aurora":
					twist = sin(rise * PI * 1.5 + float(i) * 0.6) * rise * 0.23
					tilt *= 0.70
			var radius := form.x if row == 0 else form.y
			var height := 0.22 + row * (0.49 + form.w)
			var pos := radial * lerpf(0.22, radius, rise) + Vector3.UP * lerpf(0.08, height, lift)
			if kind == "N" and row == 1:
				pos.z += rise * 0.055
			pos = pos.lerp(Vector3(0, 0.32 + row * 0.40, 0), retract)
			var scale_value := maxf(0.001, rise * (1.0 - retract)) * (0.82 if row else 1.0)
			var basis := Basis(Vector3.UP, angle + twist + form.z * row * rise) * Basis(Vector3.RIGHT, tilt)
			var pose := Transform3D(basis.scaled_local(Vector3(profile.x, profile.y, 1.0) * scale_value), pos)
			plates.multimesh.set_instance_transform(index, pose)
			trim.multimesh.set_instance_transform(index, pose)
			# The small mechanisms use the plate's moving pivot.
			var spin := _detail_rotation(rise, settle, i, row)
			var detail_at := Vector3(0, 0.235, 0.073)
			match skin:
				"forge": detail_at.y += sin(rise * PI) * 0.065
				"stone": detail_at.x += sin(rise * PI) * 0.037
				"winter": detail_at.y += sin(rise * PI) * 0.033
				"coral": detail_at.z += sin(rise * PI) * 0.018
				"aurora": detail_at.x += sin(rise * PI * 1.5 + float(i)) * rise * 0.025
			var detail_pose := pose * Transform3D(Basis(Vector3.BACK, spin), detail_at)
			details.multimesh.set_instance_transform(index, detail_pose)

func _detail_rotation(rise: float, settle: float, i: int, row: int) -> float:
	var direction := 1.0 if (i + row) % 2 == 0 else -1.0
	match skin:
		"clockwork": return (rise * 1.7 + settle * 0.32) * TAU * direction
		"astral": return (rise * 0.95 + settle * 0.55) * TAU * direction
		"jade": return smoothstep(0.0, 1.0, rise) * PI * 0.5 * direction
		"porcelain": return sin(rise * PI) * 0.55 * direction
		"forest", "coral", "aurora": return sin(rise * PI * 1.5) * 0.24 * direction
		"winter": return sin(rise * PI) * 0.12 * direction
		_: return 0.0

## Bounds include visible source meshes only, avoiding hidden batch originals.
static func _bounds(node: Node3D, parent_transform: Transform3D) -> AABB:
	var result := AABB()
	var found := false
	var pending: Array = [[node, parent_transform]]
	while not pending.is_empty():
		var entry: Array = pending.pop_back()
		var part := entry[0] as Node3D
		if not part.visible:
			continue
		var local: Transform3D = entry[1] * part.transform
		if part is MeshInstance3D and (part as MeshInstance3D).mesh != null:
			var box: AABB = local * (part as MeshInstance3D).get_aabb()
			result = result.merge(box) if found else box
			found = true
		for child: Node in part.get_children():
			if child is Node3D:
				pending.append([child, local])
	return result

static func _panel_assets(id: String) -> Array:
	if _assets.has(id):
		return _assets[id]
	var colors: Array = PALETTES[id]
	var body := StandardMaterial3D.new()
	body.albedo_color = colors[0]
	body.metallic = 0.62 if id in ["clockwork", "forge", "stone", "jade"] else 0.26
	body.roughness = 0.23 if id in ["winter", "porcelain", "astral", "jade"] else 0.47
	body.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Reuse the world's fine surface grain on the carved and cast parts.
	var grain_path := "res://cinematics/surfaces/%s.png" % id
	var normal_path := "res://cinematics/surfaces/%s_normal.png" % id
	if ResourceLoader.exists(grain_path):
		body.albedo_texture = load(grain_path) as Texture2D
		body.uv1_scale = Vector3(2.4, 2.4, 1.0)
	if ResourceLoader.exists(normal_path):
		body.normal_enabled = true
		body.normal_texture = load(normal_path) as Texture2D
		body.normal_scale = 0.35
	var edge := StandardMaterial3D.new()
	edge.albedo_color = colors[1]
	edge.metallic = 0.69 if id in ["clockwork", "forge", "porcelain"] else 0.32
	edge.roughness = 0.28
	edge.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shell := SurfaceTool.new()
	var inlay := SurfaceTool.new()
	var moving := SurfaceTool.new()
	for surface: SurfaceTool in [shell, inlay, moving]:
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	match id:
		"stone": _stone_parts(shell, inlay, moving)
		"forest": _forest_parts(shell, inlay, moving)
		"forge": _forge_parts(shell, inlay, moving)
		"winter": _winter_parts(shell, inlay, moving)
		"clockwork": _clock_parts(shell, inlay, moving)
		"coral": _coral_parts(shell, inlay, moving)
		"astral": _astral_parts(shell, inlay, moving)
		"porcelain": _porcelain_parts(shell, inlay, moving)
		"jade": _jade_parts(shell, inlay, moving)
		"aurora": _aurora_parts(shell, inlay, moving)
	shell.generate_tangents()
	var result := [shell.commit(), inlay.commit(), body, edge, moving.commit()]
	_assets[id] = result
	return result

static func _stone_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Two courses of cleft stone, with an offset seam and inset chisel marks.
	_solid(body, [Vector2(-0.15,0),Vector2(-0.20,0.17),Vector2(-0.09,0.24),Vector2(0.17,0.20),Vector2(0.15,0)], 0.0, 0.055)
	_solid(body, [Vector2(-0.18,0.20),Vector2(-0.13,0.36),Vector2(0.02,0.44),Vector2(0.17,0.37),Vector2(0.18,0.24),Vector2(0.02,0.25)], 0.016, 0.044)
	_line(trim, [Vector3(-0.15,0.19,0.039),Vector3(-0.04,0.22,0.039),Vector3(0.01,0.31,0.036),Vector3(0.12,0.36,0.035)], 0.008)
	_line(trim, [Vector3(-0.04,0.22,0.039),Vector3(-0.09,0.29,0.038)], 0.006)
	_crystal(moving, Vector3(0,-0.055,0), Vector3(0,0.065,0.015), 0.045, 4)

static func _forest_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Curved buttress roots support a leaf with a raised midrib and lateral veins.
	_tube(body, [Vector3(-0.14,0.01,0),Vector3(-0.05,0.06,0.02),Vector3(0.01,0.20,0.01),Vector3(-0.03,0.38,0)], [0.024,0.031,0.024,0.009])
	_tube(body, [Vector3(0.15,0.01,0),Vector3(0.06,0.055,0.02),Vector3(0.01,0.19,0.01)], [0.015,0.028,0.019])
	_leaf(body, trim, Vector3(0,0.10,0.02), Vector3(-0.10,0.30,0.035), Vector3(-0.025,0.49,0.01), 0.105)
	_leaf(body, trim, Vector3(0.01,0.17,0.01), Vector3(0.15,0.26,0.02), Vector3(0.15,0.38,0.01), 0.048)
	_leaf(moving, moving, Vector3(0,-0.07,0), Vector3(-0.035,0.01,0.02), Vector3(0.015,0.08,0), 0.039)

static func _forge_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Recessed furnace plates and diagonal channels sit on a telescoping ram.
	_line(body, [Vector3(0,0,0),Vector3(0,0.23,0)], 0.037)
	_solid(body, [Vector2(-0.18,0.09),Vector2(-0.20,0.28),Vector2(-0.14,0.40),Vector2(0.17,0.43),Vector2(0.20,0.23),Vector2(0.13,0.10)], 0.01, 0.045)
	for i in range(3):
		var y := 0.14 + float(i) * 0.073
		_line(trim, [Vector3(-0.13,y,0.036),Vector3(0.10,y+0.065,0.037)], 0.011)
	for x: float in [-0.145,0.145]:
		_crystal(trim, Vector3(x,0.12,0.03), Vector3(x,0.15,0.057), 0.025, 6)
	_line(moving, [Vector3(0,-0.065,0),Vector3(0,0.065,0)], 0.027)
	_arc(moving, Vector3(0,0.018,0), 0.040, 0.040, 0.0, TAU, 0.0, 0.008)

static func _winter_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Frost spires grow from a splintered base, each with a separate axis.
	_crystal(body, Vector3(0,0.015,0), Vector3(-0.015,0.50,0.02), 0.078, 6)
	_crystal(body, Vector3(-0.04,0.03,0), Vector3(-0.18,0.34,0.035), 0.054, 5)
	_crystal(body, Vector3(0.04,0.04,0), Vector3(0.17,0.29,0.045), 0.049, 5)
	_crystal(body, Vector3(0.02,0.05,-0.02), Vector3(0.08,0.38,-0.07), 0.047, 6)
	_line(trim, [Vector3(0,0.06,0.069),Vector3(-0.012,0.40,0.058)], 0.008)
	for sign_value: float in [-1.0,1.0]:
		_line(trim, [Vector3(0,0.23,0.060),Vector3(sign_value*0.085,0.29,0.065)], 0.006)
	_crystal(moving, Vector3(0,-0.07,0), Vector3(0,0.07,0.015), 0.040, 6)

static func _clock_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Parallel guide rails, toothed racks and a separately turning escapement.
	for x: float in [-0.13,0.13]:
		_line(body, [Vector3(x,0.015,0),Vector3(x,0.40,0)], 0.027)
		_line(trim, [Vector3(x,0.055,0.025),Vector3(x,0.36,0.025)], 0.009)
		for j in range(5):
			var y := 0.07 + float(j)*0.064
			_solid(body, [Vector2(x-0.027,y),Vector2(x+0.027,y),Vector2(x+0.027,y+0.019),Vector2(x-0.027,y+0.019)], 0.026, 0.025)
	_solid(body, [Vector2(-0.16,0.34),Vector2(-0.16,0.40),Vector2(0.16,0.40),Vector2(0.16,0.34)], 0.005, 0.04)
	_gear(moving, 0.073, 12)

static func _coral_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Branching corallites end in open calices with contrasting rims.
	var stem := [Vector3(0,0.0,0),Vector3(-0.035,0.14,0.02),Vector3(0.02,0.31,0.015),Vector3(-0.01,0.45,0)]
	_tube(body, stem, [0.039,0.036,0.027,0.022])
	_calyx(body, trim, stem[3], 0.043)
	for sign_value: float in [-1.0,1.0]:
		var tip := Vector3(sign_value*0.17,0.33,0.025)
		_tube(body, [Vector3(0,0.13,0.01),Vector3(sign_value*0.11,0.20,0.03),tip], [0.028,0.025,0.018])
		_calyx(body, trim, tip, 0.036)
		_tube(body, [Vector3(sign_value*0.09,0.20,0.02),Vector3(sign_value*0.16,0.24,-0.015),Vector3(sign_value*0.20,0.27,-0.015)], [0.015,0.012,0.008])
	_calyx(moving, moving, Vector3(0,-0.025,0), 0.038)

static func _astral_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Open armillary hoops leave air between the nested orbits.
	_line(body, [Vector3(0,0,0),Vector3(0,0.45,0)], 0.018)
	_arc(body, Vector3(0,0.245,0), 0.17, 0.20, 0.0, TAU, 0.065, 0.021)
	_arc(trim, Vector3(0,0.245,0.015), 0.16, 0.19, 0.0, TAU, -0.07, 0.008)
	_crystal(body, Vector3(0,0.34,0), Vector3(0,0.51,0.01), 0.046, 5)
	_arc(moving, Vector3.ZERO, 0.085, 0.058, 0.0, TAU, 0.016, 0.008)
	_arc(moving, Vector3.ZERO, 0.055, 0.080, 0.0, TAU, -0.016, 0.007)
	_crystal(moving, Vector3(0,-0.036,0), Vector3(0,0.036,0), 0.018, 4)

static func _porcelain_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# A folded porcelain fan, complete with spokes and a curved gilded rim.
	var hinge := Vector3(0,0.045,0)
	var previous := Vector3.ZERO
	for i in range(9):
		var a := lerpf(-0.91,0.91,float(i)/8.0)
		var tip := Vector3(sin(a)*0.25,0.045+cos(a)*0.40,0.026 if i%2 else -0.016)
		if i > 0:
			_tri(body, hinge, previous, tip)
		if i%2 == 0:
			_line(trim, [hinge,tip+Vector3.BACK*0.006], 0.008)
		previous = tip
	_arc(trim, Vector3(0,0.045,0.02), 0.24, 0.39, 0.65, 2.49, 0.0, 0.008)
	_leaf(moving, moving, Vector3(0,-0.052,0), Vector3(0.026,0,0.018), Vector3(0,0.058,0), 0.026)

static func _jade_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Stepped jade seals with a square relief and an octagonal setting.
	_solid(body, [Vector2(-0.12,0),Vector2(-0.19,0.08),Vector2(-0.19,0.29),Vector2(-0.12,0.39),Vector2(0.12,0.39),Vector2(0.19,0.29),Vector2(0.19,0.08),Vector2(0.12,0)], 0.01, 0.044)
	_solid(body, [Vector2(-0.105,0.12),Vector2(-0.105,0.31),Vector2(0.105,0.31),Vector2(0.105,0.12)], 0.038, 0.026)
	for y: float in [0.155,0.225,0.285]:
		_line(trim, [Vector3(-0.078,y,0.061),Vector3(0.078,y,0.061)], 0.008)
	_line(trim, [Vector3(-0.04,0.13,0.061),Vector3(-0.04,0.30,0.061)], 0.007)
	_line(trim, [Vector3(0.04,0.13,0.061),Vector3(0.04,0.30,0.061)], 0.007)
	_gear(moving, 0.056, 8)

static func _aurora_parts(body: SurfaceTool, trim: SurfaceTool, moving: SurfaceTool) -> void:
	# Two sinuous curtains intersect around a crystalline spine.
	for band in range(2):
		var side := 1.0 if band == 0 else -1.0
		var left: Array[Vector3] = []
		var right: Array[Vector3] = []
		for i in range(11):
			var t := float(i)/10.0
			var x := side*(0.075 + 0.088*sin(t*PI*1.65))
			var z := 0.015 + side*0.027*cos(t*PI*2.0)
			var width := 0.047*sin(t*PI) + 0.008
			left.append(Vector3(x-width,t*0.48,z))
			right.append(Vector3(x+width,t*0.48,z+0.012))
		for i in range(10):
			_tri(body, left[i], right[i], right[i+1])
			_tri(body, left[i], right[i+1], left[i+1])
		_tube(trim, left, _constant_radii(left.size(), 0.007), 5, 1)
	_crystal(moving, Vector3(0,-0.047,0), Vector3(0,0.058,0.02), 0.031, 5)

static func _solid(surface: SurfaceTool, points: Array, z: float, depth: float) -> void:
	var polygon := PackedVector2Array()
	for p: Vector2 in points:
		polygon.append(p)
	var area := 0.0
	for i in range(polygon.size()):
		area += polygon[i].cross(polygon[(i+1)%polygon.size()])
	if area < 0.0:
		polygon.reverse()
	var faces := Geometry2D.triangulate_polygon(polygon)
	for i in range(0, faces.size(), 3):
		var a: Vector2 = polygon[faces[i]]
		var b: Vector2 = polygon[faces[i+1]]
		var c: Vector2 = polygon[faces[i+2]]
		if (b-a).cross(c-a) < 0.0:
			var tmp := b
			b = c
			c = tmp
		_tri(surface, Vector3(a.x,a.y,z), Vector3(b.x,b.y,z), Vector3(c.x,c.y,z))
		_tri(surface, Vector3(c.x,c.y,z-depth), Vector3(b.x,b.y,z-depth), Vector3(a.x,a.y,z-depth))
	for i in range(polygon.size()):
		var a := polygon[i]
		var b := polygon[(i+1)%polygon.size()]
		_tri(surface, Vector3(a.x,a.y,z), Vector3(a.x,a.y,z-depth), Vector3(b.x,b.y,z-depth))
		_tri(surface, Vector3(a.x,a.y,z), Vector3(b.x,b.y,z-depth), Vector3(b.x,b.y,z))

static func _constant_radii(count: int, radius: float) -> Array:
	var result := []
	for i in range(count):
		result.append(radius)
	return result

static func _line(surface: SurfaceTool, points: Array, radius: float) -> void:
	_tube(surface, points, _constant_radii(points.size(), radius), 6, 2)

static func _tube(surface: SurfaceTool, points: Array, radii: Array, sides := 7, steps := 3) -> void:
	var centers: Array[Vector3] = []
	var widths: Array[float] = []
	for segment in range(points.size()-1):
		var p0: Vector3 = points[maxi(0,segment-1)]
		var p1: Vector3 = points[segment]
		var p2: Vector3 = points[segment+1]
		var p3: Vector3 = points[mini(points.size()-1,segment+2)]
		for j in range(steps):
			var t := float(j)/float(steps)
			centers.append(p1.cubic_interpolate(p2,p0,p3,t))
			widths.append(lerpf(float(radii[segment]),float(radii[segment+1]),t))
	centers.append(points[-1])
	widths.append(float(radii[-1]))
	var rings: Array[PackedVector3Array] = []
	for i in range(centers.size()):
		var axis := (centers[mini(i+1,centers.size()-1)] - centers[maxi(0,i-1)]).normalized()
		if axis.length_squared() < 0.5:
			axis = Vector3.UP
		var u := axis.cross(Vector3.BACK).normalized()
		if u.length_squared() < 0.5:
			u = axis.cross(Vector3.RIGHT).normalized()
		var v := axis.cross(u).normalized()
		var ring := PackedVector3Array()
		for j in range(sides):
			var angle := TAU*float(j)/float(sides)
			ring.append(centers[i] + (u*cos(angle)+v*sin(angle))*widths[i])
		rings.append(ring)
	for i in range(rings.size()-1):
		for j in range(sides):
			var k := (j+1)%sides
			var a := rings[i][j]
			var b := rings[i][k]
			var c := rings[i+1][j]
			var d := rings[i+1][k]
			var na := (a-centers[i]).normalized()
			var nb := (b-centers[i]).normalized()
			var nc := (c-centers[i+1]).normalized()
			var nd := (d-centers[i+1]).normalized()
			_smooth_tri(surface, a, b, c, na, nb, nc)
			_smooth_tri(surface, b, d, c, nb, nd, nc)

## Curved stems and engraved lines share radial normals along each bend.
static func _smooth_tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
		na: Vector3, nb: Vector3, nc: Vector3) -> void:
	var face := (b-a).cross(c-a)
	if face.length_squared() < 1e-14:
		return
	var positions := [a, c, b]
	var normals := [na, nc, nb]
	for i in range(3):
		var point: Vector3 = positions[i]
		surface.set_normal(normals[i])
		if absf(face.z) >= maxf(absf(face.x), absf(face.y)):
			surface.set_uv(Vector2(point.x * 2.0 + 0.5, point.y * 2.0))
		elif absf(face.x) >= absf(face.y):
			surface.set_uv(Vector2(point.z * 2.0 + 0.5, point.y * 2.0))
		else:
			surface.set_uv(Vector2(point.x * 2.0 + 0.5, point.z * 2.0 + 0.5))
		surface.add_vertex(point)

static func _arc(surface: SurfaceTool, center: Vector3, rx: float, ry: float, start: float, finish: float, depth: float, thickness: float) -> void:
	var points: Array[Vector3] = []
	for i in range(21):
		var a := lerpf(start,finish,float(i)/20.0)
		points.append(center + Vector3(cos(a)*rx,sin(a)*ry,sin(a)*depth))
	_tube(surface, points, _constant_radii(points.size(),thickness), 5, 1)

static func _crystal(surface: SurfaceTool, base: Vector3, tip: Vector3, radius: float, sides: int) -> void:
	var axis := (tip-base).normalized()
	var u := axis.cross(Vector3.BACK).normalized()
	if u.length_squared() < 0.5:
		u = axis.cross(Vector3.RIGHT).normalized()
	var v := axis.cross(u).normalized()
	var rings: Array[PackedVector3Array] = []
	for row in range(3):
		var ring := PackedVector3Array()
		var t: float = [0.0,0.44,0.73][row]
		var r: float = [0.42,1.0,0.66][row]
		for i in range(sides):
			var a := TAU*float(i)/float(sides)
			ring.append(base.lerp(tip,t) + (u*cos(a)+v*sin(a))*radius*r)
		rings.append(ring)
	for row in range(2):
		for i in range(sides):
			var j := (i+1)%sides
			_tri(surface,rings[row][i],rings[row][j],rings[row+1][i])
			_tri(surface,rings[row][j],rings[row+1][j],rings[row+1][i])
	for i in range(sides):
		_tri(surface,rings[2][i],rings[2][(i+1)%sides],tip)

static func _leaf(body: SurfaceTool, veins: SurfaceTool, base: Vector3, bend: Vector3, tip: Vector3, width: float) -> void:
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	var ridge: Array[Vector3] = []
	for i in range(9):
		var t := float(i)/8.0
		var center := base*(1.0-t)*(1.0-t) + bend*2.0*t*(1.0-t) + tip*t*t
		var tangent := ((bend-base)*(1.0-t)+(tip-bend)*t).normalized()
		var side := Vector3(-tangent.y,tangent.x,0).normalized()
		var w := sin(t*PI)*width
		left.append(center-side*w)
		right.append(center+side*w)
		ridge.append(center+Vector3.BACK*w*0.37)
	for i in range(8):
		if i > 0:
			_tri(body,left[i],ridge[i],ridge[i+1])
			_tri(body,ridge[i],right[i],right[i+1])
		if i < 7:
			_tri(body,left[i],ridge[i+1],left[i+1])
			_tri(body,ridge[i],right[i+1],ridge[i+1])
	_tube(veins, ridge, _constant_radii(ridge.size(),0.007), 5, 1)
	for i in [3,5]:
		_line(veins, [ridge[i]+Vector3.BACK*0.005,left[i+2]+Vector3.BACK*0.004], 0.004)
		_line(veins, [ridge[i]+Vector3.BACK*0.005,right[i+2]+Vector3.BACK*0.004], 0.004)

static func _calyx(body: SurfaceTool, rim: SurfaceTool, center: Vector3, radius: float) -> void:
	_tube(body, [center-Vector3.UP*radius*1.6,center], [radius*0.42,radius*0.81], 7, 2)
	_arc(rim, center, radius*0.76, radius*0.76, 0.0, TAU, 0.0, radius*0.16)

static func _gear(surface: SurfaceTool, radius: float, teeth: int) -> void:
	var outer: Array[Vector3] = []
	var inner: Array[Vector3] = []
	for i in range(teeth*4):
		var a := TAU*float(i)/float(teeth*4)
		var r := radius*(1.0 if i%4 in [1,2] else 0.80)
		outer.append(Vector3(cos(a)*r,sin(a)*r,0.012))
		inner.append(Vector3(cos(a)*radius*0.48,sin(a)*radius*0.48,0.012))
	for i in range(outer.size()):
		var j := (i+1)%outer.size()
		_tri(surface,outer[i],outer[j],inner[j])
		_tri(surface,outer[i],inner[j],inner[i])
		var back := Vector3(0,0,-0.024)
		_tri(surface,outer[j],outer[i],outer[i]+back)
		_tri(surface,outer[j],outer[i]+back,outer[j]+back)
		_tri(surface,inner[i],inner[j],inner[j]+back)
		_tri(surface,inner[i],inner[j]+back,inner[i]+back)
	for i in range(3):
		var a := TAU*float(i)/3.0
		_line(surface, [Vector3.ZERO,Vector3(cos(a)*radius*0.58,sin(a)*radius*0.58,0)], radius*0.10)
	_crystal(surface, Vector3(0,-radius*0.23,0.012), Vector3(0,radius*0.23,0.023), radius*0.17, 4)

static func _tri(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var cross := (b - a).cross(c - a)
	if cross.length_squared() < 1e-14:
		return
	var normal := cross.normalized()
	for point: Vector3 in [a, c, b]:
		surface.set_normal(normal)
		if absf(normal.z) >= maxf(absf(normal.x), absf(normal.y)):
			surface.set_uv(Vector2(point.x * 2.0 + 0.5, point.y * 2.0))
		elif absf(normal.x) >= absf(normal.y):
			surface.set_uv(Vector2(point.z * 2.0 + 0.5, point.y * 2.0))
		else:
			surface.set_uv(Vector2(point.x * 2.0 + 0.5, point.z * 2.0 + 0.5))
		surface.add_vertex(point)

## Small standalone chess silhouettes for isolated tests and preview tools.
## The live game supplies its exact board model through the factory.
static func _fallback_piece(kind: String, light_side: bool, id: String) -> Node3D:
	var piece := Node3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#e0cba0") if light_side else Color("#344b59")
	material.metallic = 0.38
	material.roughness = 0.34
	var trim_material := StandardMaterial3D.new()
	trim_material.albedo_color = PALETTES[id][1]
	trim_material.metallic = 0.72
	trim_material.roughness = 0.28
	var body := CylinderMesh.new()
	body.top_radius = 0.13
	body.bottom_radius = 0.23
	body.height = 0.46
	body.radial_segments = 24
	_shape(piece, body, material, Vector3(0, 0.40, 0))
	var foot := CylinderMesh.new()
	foot.top_radius = 0.26
	foot.bottom_radius = 0.32
	foot.height = 0.17
	foot.radial_segments = 32
	_shape(piece, foot, material, Vector3(0, 0.085, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.245
	ring.outer_radius = 0.278
	_shape(piece, ring, trim_material, Vector3(0, 0.16, 0))
	match kind:
		"P":
			var head := SphereMesh.new()
			head.radius = 0.16
			head.height = 0.32
			_shape(piece, head, material, Vector3(0, 0.72, 0))
		"N":
			var head := BoxMesh.new()
			head.size = Vector3(0.25, 0.39, 0.22)
			var neck := _shape(piece, head, material, Vector3(0, 0.74, 0))
			neck.rotation.z = -0.35
			var nose := BoxMesh.new()
			nose.size = Vector3(0.27, 0.17, 0.20)
			_shape(piece, nose, material, Vector3(0.17, 0.84, 0)).rotation.z = -0.22
		"B":
			var head := SphereMesh.new()
			head.radius = 0.15
			head.height = 0.38
			_shape(piece, head, material, Vector3(0, 0.79, 0))
		"R":
			var cap := CylinderMesh.new()
			cap.top_radius = 0.24
			cap.bottom_radius = 0.20
			cap.height = 0.19
			cap.radial_segments = 16
			_shape(piece, cap, material, Vector3(0, 0.70, 0))
			for i in range(4):
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.13, 0.15, 0.13)
				var a := TAU * float(i) / 4.0
				_shape(piece, tooth, trim_material, Vector3(sin(a)*0.16, 0.81, cos(a)*0.16)).rotation.y = a
		"Q", "K":
			var cap := CylinderMesh.new()
			cap.top_radius = 0.23
			cap.bottom_radius = 0.14
			cap.height = 0.18
			cap.radial_segments = 16
			_shape(piece, cap, material, Vector3(0, 0.70, 0))
			for i in range(6):
				var point := SphereMesh.new()
				point.radius = 0.052
				point.height = 0.13
				var a := TAU * float(i) / 6.0
				_shape(piece, point, trim_material, Vector3(sin(a)*0.18, 0.83, cos(a)*0.18))
			if kind == "K":
				var cross := BoxMesh.new()
				cross.size = Vector3(0.075, 0.24, 0.075)
				_shape(piece, cross, trim_material, Vector3(0, 0.91, 0))
				var bar := BoxMesh.new()
				bar.size = Vector3(0.18, 0.06, 0.075)
				_shape(piece, bar, trim_material, Vector3(0, 0.94, 0))
	if not light_side:
		piece.rotation.y = PI
	return piece

static func _shape(parent: Node3D, shape: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance
