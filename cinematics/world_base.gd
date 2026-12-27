extends Node3D
## Geometry and camera helpers for a self-contained cinematic world.
## A director calls configure once and sample with an absolute progress value.

const RoomAir := preload("res://cinematics/room_air.gd")
const FilmIdentity := preload("res://cinematics/film_identity.gd")
const FilmBoardModels := preload("res://cinematics/film_board_models.gd")
const GuardianActions := preload("res://cinematics/guardian_actions.gd")
const SpeciesCombat := preload("res://cinematics/species_combat.gd")
const ImpactPresentation := preload("res://cinematics/impact_presentation.gd")
const PhysicalEvents := preload("res://cinematics/film_physical_events.gd")
const HeroLighting := preload("res://cinematics/film_hero_lighting.gd")
const FilmCameraSafety := preload("res://cinematics/film_camera_safety.gd")
const FilmTimeline := preload("res://cinematics/film_timeline.gd")
const ShotChoreography := preload("res://cinematics/shot_choreography.gd")
const VariantMotion := preload("res://cinematics/film_variant_motion_047.gd")

## Preparation, full transformation, return and restored silhouette.
const IDENTITY_PHASES := {
	"castle": Vector4(0.24, 0.43, 0.72, 0.89),
	"promotion": Vector4(0.25, 0.44, 0.73, 0.90),
	"capture_rook": Vector4(0.24, 0.41, 0.70, 0.87),
	"capture_queen": Vector4(0.25, 0.44, 0.75, 0.90),
	"mate": Vector4(0.25, 0.44, 0.77, 0.91),
}
const IDENTITY_OFFSETS := {
	"stone": -0.008, "forest": 0.008, "forge": -0.012, "winter": 0.009,
	"clockwork": -0.004, "coral": 0.010, "astral": 0.012, "porcelain": 0.004,
	"jade": -0.006, "aurora": 0.006,
}
## Contact framing in each world's authored camera space. Values are the
## fraction of dolly-in, lateral travel and vertical travel in world units.
const CONTACT_SHOTS := {
	"stone": Vector3(0.07, 0.16, -0.10), "forest": Vector3(0.05, -0.25, 0.13),
	"forge": Vector3(0.08, 0.20, -0.12), "winter": Vector3(0.06, -0.22, 0.10),
	"clockwork": Vector3(0.08, 0.32, -0.08), "coral": Vector3(0.04, -0.30, 0.14),
	"astral": Vector3(0.06, 0.26, 0.12), "porcelain": Vector3(0.05, -0.20, -0.06),
	"jade": Vector3(0.07, 0.22, -0.08), "aurora": Vector3(0.05, -0.28, 0.16),
}
const SHOT_STRENGTH := {
	"castle": 0.50, "promotion": 0.60, "capture_rook": 0.75,
	"capture_queen": 1.0, "mate": 0.85,
}

## Fixed, world-space orbit offsets avoid switching camera sides mid-shot.
## These were checked against the animated room geometry over the full scene.
## Unlisted shots retain their authored orbit.
const CAMERA_ORBITS := {
	"stone": {"capture_queen": 15.0},
	"forest": {"capture_rook": 15.0, "capture_queen": -15.0},
	"clockwork": {"promotion": -15.0, "capture_rook": -60.0, "mate": -125.0},
	"coral": {"capture_queen": -30.0},
	"astral": {"castle": -90.0, "capture_rook": -60.0, "capture_queen": 45.0, "mate": -45.0},
}
const CAMERA_ENVELOPES := {
	"P": Vector3(1.08, 1.04, 1.08), "N": Vector3(1.36, 1.30, 1.36),
	"B": Vector3(1.27, 1.37, 1.27), "R": Vector3(1.46, 1.24, 1.46),
	"Q": Vector3(1.50, 1.45, 1.50), "K": Vector3(1.50, 1.49, 1.50),
}

var data: Dictionary = {}
var event := ""
var attacker := "P"
var victim := ""
var promotion := ""
var white := true
var lights_enabled := true
var camera: Camera3D
var world_environment: WorldEnvironment
var _mesh_cache: Dictionary = {}
var _material_cache: Dictionary = {}
var _configured := false
var _shadow_sun: DirectionalLight3D
var _key_basis := Basis.IDENTITY
var _key_energy := 0.0
var _air: RoomAir
var _identities: Array[FilmIdentity] = []
var _action_rig: Node3D
var _impact_rig: Node3D
var _physical_rig: Node3D
var _hero_lighting: Node3D
var _background_quality := 1.0
var _film_intensity := 1.0
var _lead_landmark := Vector3.ZERO
var _target_landmark := Vector3.ZERO
var _base_rotations: Array[Vector3] = []
var _originals_bound := false
var _camera_target := Vector3.ZERO
## Populated only for an explicit preparation benchmark. No per-frame profiling.
var build_profile: Dictionary = {}
var _camera_safety_cache: FilmCameraSafety
## Geometry queries are used by diagnostics. The authored camera path needs
## no scene-wide collection or ray casts during play.
var _camera_safety: FilmCameraSafety:
	get:
		if _camera_safety_cache == null:
			_camera_safety_cache = FilmCameraSafety.new()
			var excluded: Array[Node3D] = []
			for node: Node3D in [_air, _action_rig, _impact_rig, _physical_rig, _hero_lighting]:
				if is_instance_valid(node):
					excluded.append(node)
			for identity: FilmIdentity in _identities:
				var actor := identity.get_parent() as Node3D
				if is_instance_valid(actor):
					excluded.append(actor)
			_camera_safety_cache.configure(self, excluded)
		return _camera_safety_cache
static var _surface_textures: Dictionary = {}
static var _surface_normals: Dictionary = {}
static var _skies: Dictionary = {}

func configure(context: Dictionary) -> void:
	if _configured:
		return
	var profile := bool(context.get("_profile_build", false))
	var marker := Time.get_ticks_usec() if profile else 0
	_configured = true
	data = context.duplicate()
	# The game supplies its active stage. Standalone previews and diagnostics
	# construct the same stage without its board or lighting.
	var factory: Callable = data.get("piece_factory", Callable())
	if not factory.is_valid():
		var preview_stage := FilmBoardModels.create_stage(String(data.get("skin_id", "stone")), self)
		if is_instance_valid(preview_stage):
			data["piece_factory"] = Callable(preview_stage, "make_piece")
	event = String(data.get("event", "mate"))
	attacker = String(data.get("attacker", "P")).to_upper()
	victim = String(data.get("victim", "")).to_upper()
	promotion = String(data.get("promotion", "")).to_upper()
	white = bool(data.get("white", true))
	lights_enabled = bool(data.get("intense_lights", true))
	_film_intensity = clampf(float(data.get("film_intensity", 1.0)), 0.0, 1.0)
	camera = Camera3D.new()
	camera.near = 0.08
	camera.far = 160.0
	camera.fov = 43.0
	add_child(camera)
	camera.current = true
	if profile:
		build_profile["environment_us"] = Time.get_ticks_usec() - marker
		marker = Time.get_ticks_usec()
	_build_scene()
	if is_instance_valid(_shadow_sun):
		_key_basis = _shadow_sun.basis
		_key_energy = _shadow_sun.light_energy
	# Authored worlds set their own environment at the start of _build_scene.
	# Create the default only for a world that did not supply one, avoiding a
	# second Environment and rendering-server update during every preparation.
	if not is_instance_valid(world_environment):
		set_atmosphere(Color("#152026"), Color("#e6d3ae"), 0.5)
	if profile:
		build_profile["scene_us"] = Time.get_ticks_usec() - marker
		marker = Time.get_ticks_usec()
	if event == "mate" and bool(data.get("mate_promotion", false)) and promotion in ["Q", "R", "B", "N"]:
		# A simultaneous promotion and mate needs the actual promoted piece as
		# a third participant, alongside the pawn and the checked/captured piece.
		var promoted := group(self)
		promoted.name = "MatePromotion"
		register_identity(promoted, promotion, white)
	_air = RoomAir.new()
	add_child(_air)
	_air.configure(String(data.get("skin_id", "stone")), event, lights_enabled)
	_apply_background_quality()
	if profile:
		build_profile["air_us"] = Time.get_ticks_usec() - marker
		marker = Time.get_ticks_usec()
	for identity: FilmIdentity in _identities:
		var actor := identity.get_parent() as Node3D
		_base_rotations.append(actor.rotation if is_instance_valid(actor) else Vector3.ZERO)
	# Record fixed landmarks before the authored movement starts. The action
	# travels between these points while the lead stays planted through contact.
	_sample_scene(0.43)
	if not _identities.is_empty():
		_lead_landmark = _actor_position(0)
	_target_landmark = _actor_position(1) if _identities.size() > 1 else _lead_landmark
	if profile:
		build_profile["landmark_us"] = Time.get_ticks_usec() - marker
		marker = Time.get_ticks_usec()
	_action_rig = GuardianActions.create_action(String(data.get("skin_id", "stone")), event, attacker,
		int(data.get("film_variant", 0)))
	_action_rig.set("mate_capture", bool(data.get("mate_capture", false)))
	add_child(_action_rig)
	# Contact effects are non-occluding presentation. Build them after the
	# camera safety collector has captured the actual room architecture.
	_impact_rig = ImpactPresentation.new()
	add_child(_impact_rig)
	_impact_rig.call("configure", String(data.get("skin_id", "stone")), event)
	_physical_rig = PhysicalEvents.new()
	add_child(_physical_rig)
	_physical_rig.call("configure", String(data.get("skin_id", "stone")), event, lights_enabled)
	_hero_lighting = HeroLighting.new()
	add_child(_hero_lighting)
	_hero_lighting.call("configure", String(data.get("skin_id", "stone")), lights_enabled, event)
	if profile:
		build_profile["rigs_us"] = Time.get_ticks_usec() - marker
		marker = Time.get_ticks_usec()
	sample(0.0)
	if profile:
		build_profile["first_sample_us"] = Time.get_ticks_usec() - marker

func sample(progress: float) -> void:
	if _configured:
		var p := tempo_progress(progress, event, String(data.get("skin_id", "stone")))
		p = FilmTimeline.variant_progress(p, String(data.get("skin_id", "stone")), event, attacker,
			int(data.get("film_variant", 0)), contact_beat(event, String(data.get("skin_id", "stone"))))
		# Some worlds author only one rotation axis. Start from the built pose
		# before sampling, so the facing adjustment cannot accumulate on seeks.
		for i in range(_identities.size()):
			var actor := _identities[i].get_parent() as Node3D
			if is_instance_valid(actor):
				actor.rotation = _base_rotations[i]
		_sample_scene(p)
		var contact := contact_beat(event, String(data.get("skin_id", "stone")))
		if event in ["capture_rook", "capture_queen", "mate"] and not _identities.is_empty():
			# Keep a little weight behind the manifestation as the piece drives
			# toward its target. The original figure travels through the strike.
			var planted := smoothstep(0.30, 0.43, p) * (1.0 - smoothstep(contact + 0.055, 0.89, p))
			var lead := _actor_position(0)
			var anchored := lead.lerp(_lead_landmark, planted * 0.12)
			anchored.y = lead.y
			_set_actor_position(0, anchored)
			var facing := smoothstep(0.27, 0.40, p) * (1.0 - smoothstep(0.78, 0.93, p))
			_face_actor(0, _target_landmark - anchored, facing)
			if _identities.size() > 1:
				_face_actor(1, anchored - _target_landmark, facing)
		var staging := ShotChoreography.pose(String(data.get("skin_id", "stone")), event, p, contact, attacker)
		var variation: Dictionary = VariantMotion.pose(String(data.get("skin_id", "stone")), event,
			attacker, int(data.get("film_variant", 0)), p, contact)
		staging.body += Vector3(variation.get("body", Vector3.ZERO))
		staging.turn += Vector3(variation.get("turn", Vector3.ZERO))
		staging.camera += Vector3(variation.get("camera", Vector3.ZERO))
		_stage_actors(staging.body, staging.turn, p, contact)
		if event in ["capture_rook", "capture_queen", "mate"] and _identities.size() > 1:
			_stage_species_combat(p, contact)
		if lights_enabled and is_instance_valid(_shadow_sun):
			var key_change := float(staging.light) * _film_intensity
			_shadow_sun.basis = Basis(Vector3.UP, key_change * 0.09) * _key_basis
			_shadow_sun.light_energy = _key_energy * (1.0 + key_change)
		if _film_intensity > 0.001:
			_air.sample(p)
		for i in range(_identities.size()):
			if i == 2 and event == "mate" and bool(data.get("mate_promotion", false)):
				var lead := _identities[0].get_parent() as Node3D
				var promoted := _identities[i].get_parent() as Node3D
				_set_actor_position(i, _actor_position(0))
				if is_instance_valid(lead) and is_instance_valid(promoted):
					var world_basis := _parent_frame(0).basis * lead.basis
					promoted.basis = (_parent_frame(i).basis.inverse() * world_basis).orthonormalized()
				_identities[i].sample(0.0, 0.0, p)
				var grown := smoothstep(0.76, 0.91, p)
				_identities[i].visible = grown > 0.001
				_identities[i].scale = Vector3.ONE * maxf(0.001, grown)
				continue
			var motion := pulse(p, 0.40, contact, 0.82) if i == 0 else 0.0
			_identities[i].sample(identity_amount(p, event, String(data.get("skin_id", "stone")), i), motion, p)
			if i == 0 and event == "mate" and bool(data.get("mate_promotion", false)):
				var pawn := 1.0 - smoothstep(0.72, 0.84, p)
				_identities[i].visible = pawn > 0.001
				_identities[i].scale = Vector3.ONE * maxf(0.001, pawn)
			if i == 1 and event == "mate" and bool(data.get("mate_capture", false)):
				# A mating capture removes the real victim after contact. The king
				# remains on the board and is never presented as a captured piece.
				var remaining := 1.0 - smoothstep(contact + 0.02, contact + 0.15, p)
				_identities[i].visible = remaining > 0.001
				_identities[i].scale = Vector3.ONE * maxf(0.001, remaining)
		if is_instance_valid(_action_rig):
			var source := _actor_position(0) if not _identities.is_empty() else _lead_landmark
			var target := _target_landmark
			if event == "promotion":
				source = _lead_landmark
			elif event == "castle" and _identities.size() > 1:
				target = _actor_position(1)
			_action_rig.call("sample_action", p, source, target, contact,
				lights_enabled and _film_intensity > 0.001, _target_landmark - _lead_landmark)
			if is_instance_valid(_impact_rig):
				_impact_rig.call("sample_impact", p, source, target, contact, lights_enabled and _film_intensity > 0.001,
					to_local(camera.global_position))
				if _film_intensity <= 0.001:
					_impact_rig.visible = false
				else:
					for light_name in ["_key", "_fill"]:
						var light := _impact_rig.get(light_name) as Light3D
						if is_instance_valid(light):
							light.light_energy *= _film_intensity
					for batch: MultiMeshInstance3D in _impact_rig.get("_batch_nodes"):
						if batch.multimesh != null:
							batch.multimesh.visible_instance_count = roundi(batch.multimesh.instance_count * _film_intensity)
					for material: StandardMaterial3D in _impact_rig.get("_wave_materials"):
						var tint := material.albedo_color
						tint.a *= _film_intensity
						material.albedo_color = tint
			if is_instance_valid(_physical_rig):
				_physical_rig.call("sample", p, source, target, contact)
				if _film_intensity <= 0.001:
					_physical_rig.visible = false
				else:
					var material := _physical_rig.get("_material") as ShaderMaterial
					if material != null:
						var gain: float = material.get_shader_parameter("light_gain")
						material.set_shader_parameter("light_gain", gain * _film_intensity)
			if is_instance_valid(_hero_lighting):
				_hero_lighting.call("sample", p, source, target, contact)
				var fill := _hero_lighting.get("_fill") as Light3D
				if is_instance_valid(fill):
					fill.light_energy *= _film_intensity if lights_enabled else 0.0
		_focus_on_lead(p)
		_stage_camera(staging.camera)
		_focus_action_shot(p, contact)
		_shake_camera(p, contact)
		# The Astral queen descends toward the foreground after contact. Fit
		# against the final protected orbit so the falling silhouette stays in
		# frame even at the end of the shot.
		if String(data.get("skin_id", "stone")) == "astral" and event == "capture_queen":
			_protect_camera()
			_fit_figures(p)
		else:
			_fit_figures(p)
			_protect_camera()

## Only ambient particles and shafts are reduced. The board, figures, authored
## movement and contact geometry retain their full detail at every quality level.
func set_background_quality(quality: float) -> void:
	_background_quality = clampf(quality, 0.0, 1.0)
	_apply_background_quality()

func _apply_background_quality() -> void:
	if not is_instance_valid(_air):
		return
	_air.visible = _film_intensity > 0.001 and _background_quality > 0.001
	if is_instance_valid(_air.particles) and _air.particles.multimesh != null:
		var count := _air.particles.multimesh.instance_count
		_air.particles.multimesh.visible_instance_count = roundi(count * _background_quality * _film_intensity)
	for beam: MeshInstance3D in _air.beams:
		beam.visible = _background_quality >= 0.55 and _film_intensity > 0.001
		var material := beam.material_override as ShaderMaterial
		if material != null:
			var index := _air.beams.find(beam)
			var spec: Array = _air.beam_data[index]
			material.set_shader_parameter("strength", float(spec[3]) * _air.event_strength * _film_intensity * _background_quality)

## The authored world still supplies the principal motion. These offsets are
## expressed in the action plane, so the same shot works for either colour and
## for all legal squares. The receiving piece settles only after contact.
func _stage_actors(body: Vector3, turn: Vector3, p: float, contact: float) -> void:
	if _identities.is_empty():
		return
	var along := _target_landmark - _lead_landmark
	along.y = 0.0
	if along.length_squared() < 0.001:
		along = Vector3.RIGHT
	else:
		along = along.normalized()
	var side := Vector3.UP.cross(along).normalized()
	var displacement := along * body.x + side * body.y + Vector3.UP * body.z
	_set_actor_position(0, _actor_position(0) + displacement)
	var lead := _identities[0].get_parent() as Node3D
	if is_instance_valid(lead):
		lead.rotation += turn
		lead.rotation.x += body.x * 0.72 - body.z * 0.42
		lead.rotation.z -= body.y * 0.67
	if event == "promotion" and _identities.size() > 1:
		_set_actor_position(1, _actor_position(1) + displacement)
	elif event in ["capture_rook", "capture_queen", "mate"] and _identities.size() > 1:
		var reaction := sin(smoothstep(contact, 0.91, p) * PI)
		var receiver := _identities[1].get_parent() as Node3D
		if is_instance_valid(receiver):
			receiver.rotation.x += reaction * body.z * 0.30
			receiver.rotation.z -= reaction * body.y * 0.42

## This offset is in image space. Fitting and the world-specific protected
## orbit run afterwards, preserving both the subjects and the room boundaries.
func _stage_camera(offset: Vector3) -> void:
	if not is_instance_valid(camera):
		return
	var axes := camera.basis.orthonormalized()
	var eye := camera.position + axes.x * offset.x + axes.y * offset.y + axes.z * offset.z
	var focus := _camera_target
	if eye.distance_squared_to(focus) > 0.001:
		camera.position = eye
		var up := Vector3.FORWARD if absf((focus - eye).normalized().dot(Vector3.UP)) > 0.985 else Vector3.UP
		camera.look_at(to_global(focus), up)

## A short, damped camera response follows the contact. It is evaluated from
## film time so pause, replay and skip never accumulate camera displacement.
func _shake_camera(p: float, contact: float) -> void:
	if not bool(data.get("screen_shake", true)) or _film_intensity <= 0.001:
		return
	var age := maxf(0.0, p - contact)
	if age <= 0.0 or age >= 0.075:
		return
	var envelope := smoothstep(0.0, 0.006, age) * exp(-age * 58.0)
	envelope *= 1.0 - smoothstep(0.055, 0.075, age)
	var weight := {"castle": 0.25, "promotion": 0.36, "capture_rook": 0.72,
		"capture_queen": 1.0, "mate": 0.83}.get(event, 0.5) as float
	var phase := float(int(data.get("film_variant", 0))) * 0.7
	var tremor := Vector3(sin(age * 490.0 + phase), cos(age * 370.0 + phase), 0)
	camera.position += camera.basis * tremor * (0.038 * envelope * weight * _film_intensity)

## The room establishes the scene first. During a strike the lens moves into
## the shared action corridor, keeping the lead and the contact point in view.
## Returning along the same smooth weight restores the wider room composition.
func _focus_action_shot(p: float, contact: float) -> void:
	if event not in ["capture_rook", "capture_queen", "mate"] or _identities.is_empty():
		return
	var weight := smoothstep(0.27, 0.43, p) * (1.0 - smoothstep(contact + 0.11, 0.94, p))
	if weight < 0.00001:
		return
	var lens := ShotChoreography.hero_lens(String(data.get("skin_id", "stone")), event)
	var lead := _actor_position(0)
	var current := _camera_target
	var hero := lead.lerp(_target_landmark, 0.38) + Vector3.UP * 1.08
	var focus := current.lerp(hero, weight)
	var distance_scale := lerpf(1.0, lens.x, weight)
	var eye := focus + (camera.position - current) * distance_scale
	eye.y += lens.y * weight
	camera.position = eye
	var up := Vector3.FORWARD if absf((focus - eye).normalized().dot(Vector3.UP)) > 0.985 else Vector3.UP
	camera.look_at(to_global(focus), up)
	_camera_target = focus

## Keep the authored shot continuous. A fixed orbit correction, checked over
## the whole shot, avoids picking a different side of a moving obstruction on
## each frame. It preserves the fitted distance, lens and focus.
func _protect_camera() -> void:
	if not is_instance_valid(camera):
		return
	var shots: Dictionary = CAMERA_ORBITS.get(String(data.get("skin_id", "stone")), {})
	var angle := deg_to_rad(float(shots.get(event, 0.0)))
	if is_zero_approx(angle):
		return
	var focus := to_global(_camera_target)
	var offset := camera.global_position - focus
	camera.global_position = focus + offset.rotated(Vector3.UP, angle)
	var up := Vector3.UP
	if absf((focus - camera.global_position).normalized().dot(up)) > 0.985:
		up = Vector3.FORWARD
	camera.look_at(focus, up)

## Figure roots are usually direct children of the world. The transform chain
## also supports nested rigs without depending on the viewport's global space.
func _parent_frame(index: int) -> Transform3D:
	var frame := Transform3D.IDENTITY
	if index >= _identities.size():
		return frame
	var parent := _identities[index].get_parent().get_parent() as Node3D
	while is_instance_valid(parent) and parent != self:
		frame = parent.transform * frame
		parent = parent.get_parent() as Node3D
	return frame

func _actor_position(index: int) -> Vector3:
	if index >= _identities.size():
		return Vector3.ZERO
	var actor := _identities[index].get_parent() as Node3D
	return _parent_frame(index) * actor.position if is_instance_valid(actor) else Vector3.ZERO

## Apply the creature's own attack posture and the receiver's response after
## the authored room pose. The board nodes remain bound to their film roots.
func _stage_species_combat(p: float, contact: float) -> void:
	var skin_id := String(data.get("skin_id", "stone"))
	var axes := SpeciesCombat.frame(_target_landmark - _lead_landmark)
	var attack := SpeciesCombat.body_pose(SpeciesCombat.profile(skin_id, attacker), p, contact)
	var lead := _identities[0].get_parent() as Node3D
	if is_instance_valid(lead):
		_set_actor_position(0, _actor_position(0) + axes * Vector3(attack.shift))
		lead.rotation += Vector3(attack.turn)
	var receiver := _identities[1].get_parent() as Node3D
	if is_instance_valid(receiver):
		var reply := SpeciesCombat.reaction(
			SpeciesCombat.profile(skin_id, _identities[1].kind), p, contact)
		_set_actor_position(1, _actor_position(1) + axes * Vector3(reply.shift))
		receiver.rotation += Vector3(reply.turn)

## The sound accent follows the scene's contact point in global coordinates.
## Castling and promotion can move their partner, so use its current position.
func sound_focus() -> Vector3:
	var point := _target_landmark
	if event in ["castle", "promotion"] and _identities.size() > 1:
		point = _actor_position(1)
	return to_global(point + Vector3.UP * 0.90)

## The moving source for spatial preparation and return cues.
func sound_source() -> Vector3:
	return to_global(_actor_position(0) + Vector3.UP * 0.90)

func _set_actor_position(index: int, point: Vector3) -> void:
	if index >= _identities.size():
		return
	var actor := _identities[index].get_parent() as Node3D
	if is_instance_valid(actor):
		actor.position = _parent_frame(index).affine_inverse() * point

## Guardian models face +Z. Turn their roots toward the actual action while
## preserving the world's authored tilt and the opening/return poses.
func _face_actor(index: int, direction: Vector3, weight: float) -> void:
	if index >= _identities.size():
		return
	var actor := _identities[index].get_parent() as Node3D
	if not is_instance_valid(actor):
		return
	var local := _parent_frame(index).basis.inverse() * direction
	if Vector2(local.x, local.z).length_squared() > 0.0001:
		actor.rotation.y = lerp_angle(actor.rotation.y, atan2(local.x, local.z), weight)

## The soundtrack stays on its original clock. Map its contact to the scene's
## own contact pose, with continuous speed through the neighbouring beats.
static func tempo_progress(value: float, kind: String, skin_id: String) -> float:
	if skin_id == "clockwork":
		return FilmTimeline.clockwork_progress(value, kind, audio_contact_beat(kind),
			contact_beat(kind, skin_id))
	return FilmTimeline.world_progress(value, skin_id, kind, audio_contact_beat(kind),
		contact_beat(kind, skin_id))

## Normalized accents in the existing sound recordings.
static func audio_contact_beat(kind: String) -> float:
	match kind:
		"castle": return 0.55
		"promotion": return 0.58
		"capture_rook": return 0.54
		"capture_queen": return 0.61
		_: return 0.65

## Contact positions in each world's own scene time.
static func contact_beat(kind: String, skin_id: String) -> float:
	if skin_id == "clockwork":
		match kind:
			"castle": return 0.64
			"promotion": return 0.62
			"capture_rook": return 0.55
			"capture_queen": return 0.59
			_: return 0.65
	var fluid := skin_id in ["coral", "astral", "porcelain", "jade", "aurora"]
	if kind == "capture_rook":
		return 0.57 if fluid else 0.54
	if kind == "capture_queen":
		return 0.65 if fluid else 0.60
	return 0.62 if fluid else 0.64

## Give the lead figure room in the opening and the return. The world's own
## camera path still controls the action and the establishing view.
func _focus_on_lead(p: float) -> void:
	if _identities.is_empty() or not is_instance_valid(camera):
		return
	var opening := phase(p, 0.10, 0.17) * (1.0 - phase(p, 0.28, 0.44))
	var returning := phase(p, 0.78, 0.85) * (1.0 - phase(p, 0.94, 0.99))
	var weight := 0.48 * opening + 0.40 * returning
	var skin_id := String(data.get("skin_id", "stone"))
	var contact := contact_beat(event, skin_id)
	var action := pulse(p, 0.40, contact, 0.82) * 0.40
	# Lead into contact, briefly hold the framing, then ease out. This is
	# evaluated on the same scene clock as the action and its sound accent.
	var hit_view := phase(p, maxf(0.39, contact - 0.14), contact - 0.025)
	hit_view *= 1.0 - phase(p, contact + 0.015, minf(0.90, contact + 0.19))
	hit_view *= float(SHOT_STRENGTH.get(event, 0.65))
	var target := _camera_target
	if action > 0.001 and _identities.size() > 1:
		var first := _identities[0].get_parent() as Node3D
		var second := _identities[1].get_parent() as Node3D
		if is_instance_valid(first) and is_instance_valid(second):
			var midpoint := (to_local(first.global_position) + to_local(second.global_position)) * 0.5
			target = target.lerp(midpoint + Vector3.UP * 0.95, action)
	if event in ["capture_rook", "capture_queen", "mate"] and _identities.size() > 1:
		# Keep the receiving side of the impact visible throughout the contact.
		target = target.lerp(_target_landmark + Vector3.UP * 0.90, hit_view * 0.24)
	if weight < 0.001 and action < 0.001:
		return
	var index := 1 if event == "promotion" and returning > opening else 0
	if index >= _identities.size():
		return
	var actor := _identities[index].get_parent() as Node3D
	if not is_instance_valid(actor) or not actor.visible:
		return
	var focus := to_local(actor.global_position) + Vector3.UP * 0.94
	target = target.lerp(focus, weight)
	var eye := camera.position + (focus - _camera_target) * weight * 0.12
	# The world retains its authored path. A small, world-specific contact
	# dolly keeps the actual interaction legible at playback speed.
	var view := eye - target
	if view.length_squared() > 0.01:
		var lateral := Vector3.UP.cross(view).normalized()
		var shot: Vector3 = CONTACT_SHOTS.get(skin_id, CONTACT_SHOTS["stone"])
		eye = target + view * (1.0 - 0.13 * opening - 0.10 * returning - shot.x * hit_view)
		eye += lateral * (0.30 * opening - 0.22 * returning)
		eye += (lateral * shot.y + Vector3.UP * shot.z) * hit_view
	if eye.distance_squared_to(target) > 0.001:
		camera.position = eye
		var up := Vector3.FORWARD if absf((target - eye).normalized().dot(Vector3.UP)) > 0.985 else Vector3.UP
		camera.look_at(to_global(target), up)
		_camera_target = target

## The scene owns the actor's motion. Its identity controller owns the visible
## geometry, allowing the same piece to unfold and return without a fade.
func register_identity(actor_root: Node3D, symbol: String, light_side: bool) -> void:
	if not is_instance_valid(actor_root):
		return
	if _identities.size() == 1 and not victim.is_empty() and (
			(event == "mate" and bool(data.get("mate_capture", false))) or event in ["capture_rook", "capture_queen"]):
		symbol = victim
	var identity := FilmIdentity.new()
	identity.setup(actor_root, symbol, light_side, data.get("piece_factory", Callable()),
		String(data.get("skin_id", "stone")))
	identity.configure_film_variant(int(data.get("film_variant", 0)))
	_identities.append(identity)

## Preparation may build a world with stand-ins. Only an actual move may
## transfer board nodes. All worlds register their lead before their partner.
func bind_originals(pieces: Array) -> bool:
	if pieces.size() != _identities.size() or _originals_bound:
		return false
	var seen: Dictionary = {}
	for i in range(pieces.size()):
		var piece := pieces[i] as Node3D
		if not is_instance_valid(piece) or piece.get_parent() == null or seen.has(piece.get_instance_id()):
			return false
		if not piece.has_method("pose") or String(piece.get("symbol")).to_upper() != _identities[i].kind:
			return false
		seen[piece.get_instance_id()] = true
	for i in range(pieces.size()):
		if not _identities[i].bind_original(pieces[i]):
			release_originals()
			return false
	_originals_bound = true
	return true

func release_originals() -> void:
	for identity: FilmIdentity in _identities:
		if is_instance_valid(identity):
			identity.release_original()
	_originals_bound = false

func clear_opening_proxies() -> void:
	for identity: FilmIdentity in _identities:
		if is_instance_valid(identity):
			identity.clear_opening_proxy()

## Frame a stable envelope around each actor. Individual mesh bounds follow
## the fast moving fins and plates and make the camera jerk during unfolding.
## The envelope follows the root continuously and is independent of seek order.
func _fit_figures(progress: float) -> void:
	if _identities.is_empty() or not is_instance_valid(camera):
		return
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var aspect := maxf(viewport_size.x, 1.0) / maxf(viewport_size.y, 1.0)
	var tangent := tan(deg_to_rad(camera.fov * 0.5))
	var tan_x := tangent * aspect
	var tan_y := tangent
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		tan_x = tangent
		tan_y = tangent / aspect
	# A small border also leaves room for highlights at the silhouette edge.
	tan_x *= 0.80
	tan_y *= 0.80
	var view := camera.global_transform.affine_inverse()
	var correction := 0.0
	for identity: FilmIdentity in _identities:
		if not is_instance_valid(identity):
			continue
		# The envelope covers the chess silhouette, moving panels and guardian.
		# Its dimensions are stable even while the individual joints rotate.
		var dimensions: Vector3 = CAMERA_ENVELOPES.get(identity.kind, CAMERA_ENVELOPES["K"])
		# The Blender creatures have wider appendages and articulated crowns.
		# Include their swept volume in the stable camera envelope.
		if identity._sculpture_style == 3:
			dimensions *= Vector3(1.28, 1.23, 1.28)
		# The astral bishop's raised head reaches 2.95 units during the
		# unfolding pose. Its taller envelope also protects the crown tips.
		if identity.kind == "B" and String(data.get("skin_id", "stone")) == "astral":
			dimensions.y = 1.62
		# A falling or emerging actor may pass through the floor quickly. Keep
		# its framing origin at floor level instead of pulling the lens down and
		# then abruptly releasing it when the hidden node is switched off.
		var world_frame := identity.global_transform
		var height := world_frame.origin.y - 0.08
		# The Astral queen remains visible below the floor as she recedes.
		# Retain her real position until the world hides her at the end.
		var floor_height := 0.08 + 0.5 * (height + sqrt(height * height + 0.04))
		if String(data.get("skin_id", "stone")) == "astral" and event == "capture_queen" and _identities.size() > 1 and identity == _identities[1]:
			# Once the queen is hidden, release her framing smoothly so the
			# returning camera does not keep following an invisible actor.
			world_frame.origin.y = lerpf(world_frame.origin.y, floor_height, smoothstep(0.89, 0.98, progress))
		else:
			world_frame.origin.y = floor_height
		var frame := view * world_frame
		var center := frame * Vector3(0.0, dimensions.y, 0.0)
		var x := frame.basis.x * dimensions.x
		var y := frame.basis.y * dimensions.y
		var z := frame.basis.z * dimensions.z
		var needed := camera.near + 0.08 + center.z + sqrt(x.z*x.z + y.z*y.z + z.z*z.z)
		for side: float in [-1.0, 1.0]:
			var sx := side / tan_x
			var sy := side / tan_y
			var ax := x.z + sx * x.x
			var ay := y.z + sx * y.x
			var az := z.z + sx * z.x
			needed = maxf(needed, center.z + sx * center.x + sqrt(ax*ax + ay*ay + az*az))
			ax = x.z + sy * x.y
			ay = y.z + sy * y.y
			az = z.z + sy * z.y
			needed = maxf(needed, center.z + sy * center.y + sqrt(ax*ax + ay*ay + az*az))
		correction = maxf(correction, needed)
	# Smooth the transition at zero without introducing a hard camera snap.
	var dolly := 0.5 * (correction + sqrt(correction * correction + 0.025 * 0.025))
	camera.position += camera.basis.z * dolly

static func identity_amount(p: float, kind: String, skin_id: String, index: int = 0) -> float:
	var timing: Vector4 = IDENTITY_PHASES.get(kind, IDENTITY_PHASES["capture_queen"])
	var offset: float = IDENTITY_OFFSETS.get(skin_id, 0.0)
	# The rook in a castle and the promoted piece open a little after the lead.
	var delay := minf(float(index) * 0.018, 0.036)
	var opened := smoothstep(timing.x + offset + delay, timing.y + offset + delay, p)
	var closed := smoothstep(timing.z + delay * 0.35, timing.w + delay * 0.25, p)
	return pow(opened, 1.25) * (1.0 - closed)

func _build_scene() -> void:
	pass

func _sample_scene(_p: float) -> void:
	pass

func phase(p: float, start: float, end: float) -> float:
	return smoothstep(start, end, p)

func pulse(p: float, start: float, peak: float, end: float) -> float:
	return phase(p, start, peak) * (1.0 - phase(p, peak, end))

func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = at
	return node

func mat(color: Color, metal := 0.0, rough := 0.5, emission := 0.0) -> StandardMaterial3D:
	var key := str(color, metal, rough, emission, lights_enabled)
	if _material_cache.has(key):
		return _material_cache[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metal
	material.roughness = rough
	# Each world has its own restrained, seamless surface grain.
	# Keep polished and luminous details clear.
	if rough >= 0.55 and emission <= 0.0:
		var id := String(data.get("skin_id", ""))
		if not id.is_empty():
			if not _surface_textures.has(id):
				var path := "res://cinematics/surfaces/%s.png" % id
				if ResourceLoader.exists(path):
					_surface_textures[id] = load(path) as Texture2D
			if _surface_textures.has(id):
				material.albedo_texture = _surface_textures[id]
				material.uv1_triplanar = true
				material.uv1_scale = Vector3.ONE * 0.65
				if not _surface_normals.has(id):
					var normal_path := "res://cinematics/surfaces/%s_normal.png" % id
					if ResourceLoader.exists(normal_path):
						_surface_normals[id] = load(normal_path) as Texture2D
				if _surface_normals.has(id):
					material.normal_enabled = true
					material.normal_texture = _surface_normals[id]
					material.normal_scale = 0.65
	if lights_enabled and emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	_material_cache[key] = material
	return material

func mesh(parent: Node3D, shape: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Large solid pieces cast shadows. Tiny details and luminous particles do not.
	if lights_enabled:
		var bounds := shape.get_aabb().size
		var solid := minf(bounds.x, minf(bounds.y, bounds.z)) >= 0.09
		var substantial := maxf(bounds.x, maxf(bounds.y, bounds.z)) >= 0.55
		var luminous := material is StandardMaterial3D and (material as StandardMaterial3D).emission_enabled
		if solid and substantial and not luminous:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(node)
	node.position = at
	return node

func box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var key := "box" + str(size)
	if not _mesh_cache.has(key):
		var smallest := minf(size.x, minf(size.y, size.z))
		if smallest >= 0.06 and maxf(size.x, maxf(size.y, size.z)) >= 0.16:
			_mesh_cache[key] = _beveled_box(size, minf(0.09, smallest * 0.18))
		else:
			var shape := BoxMesh.new()
			shape.size = size
			_mesh_cache[key] = shape
	return mesh(parent, _mesh_cache[key], at, material)

## Rounded edges catch the light on forged and carved parts.
func _beveled_box(size: Vector3, radius: float) -> ArrayMesh:
	var half := size * 0.5
	var inner := half - Vector3.ONE * radius
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for normal: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
		var u := Vector3.UP if absf(normal.y) < 0.5 else Vector3.RIGHT
		var v := normal.cross(u)
		var hu := u.abs().dot(half)
		var hv := v.abs().dot(half)
		var us := [-hu, -hu + radius, hu - radius, hu]
		var vs := [-hv, -hv + radius, hv - radius, hv]
		for row in range(3):
			for column in range(3):
				for corner: Vector2i in [Vector2i(column, row), Vector2i(column, row + 1),
						Vector2i(column + 1, row + 1), Vector2i(column, row),
						Vector2i(column + 1, row + 1), Vector2i(column + 1, row)]:
					var p := normal * normal.abs().dot(half) + u * float(us[corner.x]) + v * float(vs[corner.y])
					var core := p.clamp(-inner, inner)
					var outward := (p - core).normalized()
					surface.set_normal(outward)
					surface.set_uv(Vector2(float(corner.x) / 3.0, float(corner.y) / 3.0))
					surface.add_vertex(core + outward * radius)
	surface.index()
	return surface.commit()

func sphere(parent: Node3D, radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var key := "sphere" + str(radius)
	if not _mesh_cache.has(key):
		var shape := SphereMesh.new()
		shape.radius = radius
		shape.height = radius * 2.0
		shape.radial_segments = 16
		shape.rings = 8
		_mesh_cache[key] = shape
	return mesh(parent, _mesh_cache[key], at, material)

func cylinder(parent: Node3D, top: float, bottom: float, height: float, at: Vector3,
		material: Material, sides := 20) -> MeshInstance3D:
	var key := "cyl" + str(top, bottom, height, sides)
	if not _mesh_cache.has(key):
		var shape := CylinderMesh.new()
		shape.top_radius = top
		shape.bottom_radius = bottom
		shape.height = height
		shape.radial_segments = sides
		shape.rings = 1
		_mesh_cache[key] = shape
	return mesh(parent, _mesh_cache[key], at, material)

func ring(parent: Node3D, radius: float, tube: float, at: Vector3, material: Material) -> MeshInstance3D:
	var key := "ring" + str(radius, tube)
	if not _mesh_cache.has(key):
		var shape := TorusMesh.new()
		shape.inner_radius = maxf(0.001, radius - tube)
		shape.outer_radius = radius + tube
		shape.rings = 32
		shape.ring_segments = 8
		_mesh_cache[key] = shape
	return mesh(parent, _mesh_cache[key], at, material)

func rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var direction := b - a
	var node := cylinder(parent, radius, radius, maxf(0.001, direction.length()), (a + b) * 0.5, material, 10)
	if direction.length_squared() > 0.000001:
		node.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	return node

func set_atmosphere(background: Color, ambient: Color, energy: float, fog := 0.0) -> void:
	if not is_instance_valid(world_environment):
		world_environment = WorldEnvironment.new()
		add_child(world_environment)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = background
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	if lights_enabled:
		var id := String(data.get("skin_id", ""))
		if not id.is_empty():
			if not _skies.has(id):
				var path := "res://cinematics/reflections/%s.hdr" % id
				if ResourceLoader.exists(path):
					var panorama := PanoramaSkyMaterial.new()
					panorama.panorama = load(path) as Texture2D
					var sky := Sky.new()
					sky.sky_material = panorama
					_skies[id] = sky
			if _skies.has(id):
				env.sky = _skies[id]
				env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.glow_enabled = lights_enabled
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.15
	if lights_enabled and RenderingServer.get_current_rendering_method() == "forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = 0.6
		env.ssao_intensity = 1.4
	if fog > 0.0:
		env.fog_enabled = true
		env.fog_light_color = background
		env.fog_density = fog
	world_environment.environment = env

func sun(direction: Vector3, color: Color, energy: float) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	add_child(light)
	light.light_color = color
	light.light_energy = energy if lights_enabled else energy * 0.72
	var up := Vector3.FORWARD if absf(direction.normalized().dot(Vector3.UP)) > 0.98 else Vector3.UP
	light.basis = Basis.looking_at(direction.normalized(), up)
	if lights_enabled and not is_instance_valid(_shadow_sun):
		_shadow_sun = light
		light.shadow_enabled = true
		light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		light.directional_shadow_max_distance = 28.0
	return light

func point(parent: Node3D, at: Vector3, color: Color, energy: float, radius: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	parent.add_child(light)
	light.position = at
	light.light_color = color
	light.light_energy = energy if lights_enabled else energy * 0.36
	light.omni_range = radius
	light.shadow_enabled = false
	return light

func cam_at(eye: Vector3, look: Vector3, lens := 43.0) -> void:
	_camera_target = look
	# Preserve horizontal framing on narrow windows without extreme perspective.
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(1.0, viewport_size.y)
	var vertical_tangent := tan(deg_to_rad(clampf(lens, 24.0, 75.0) * 0.5))
	if aspect < 1.45:
		var desired := vertical_tangent * 1.45 / maxf(0.35, aspect)
		# Prefer a wider lens on portrait screens. Moving the camera outward
		# first can place it behind the room's outer walls.
		var capped := tan(deg_to_rad(maxf(95.0, lens) * 0.5))
		vertical_tangent = minf(desired, capped)
		eye = look + (eye - look) * maxf(1.0, desired / vertical_tangent)
		lens = rad_to_deg(2.0 * atan(vertical_tangent))
	camera.position = eye
	camera.fov = clampf(lens, 24.0, 95.0)
	if eye.distance_squared_to(look) > 0.0001:
		var up := Vector3.FORWARD if absf((look - eye).normalized().dot(Vector3.UP)) > 0.985 else Vector3.UP
		camera.look_at(look, up)

## Call only on a subtree whose transforms and visibility stay fixed during a film.
## Repeated meshes are drawn together. Animated nodes remain outside that subtree.
func batch_static(root: Node3D) -> int:
	var groups := {}
	_collect_static(root, Transform3D.IDENTITY, groups)
	var combined := 0
	for key: String in groups:
		var entries: Array = groups[key]
		if entries.size() < 2:
			continue
		var first: MeshInstance3D = entries[0].node
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = first.mesh
		instances.instance_count = entries.size()
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = instances
		batch.material_override = first.material_override
		batch.cast_shadow = first.cast_shadow
		batch.layers = first.layers
		root.add_child(batch)
		for i in range(entries.size()):
			instances.set_instance_transform(i, entries[i].transform)
		for entry: Dictionary in entries:
			var source: MeshInstance3D = entry.node
			source.free()
		combined += entries.size() - 1
	return combined

func _collect_static(parent: Node3D, transform_to_root: Transform3D, groups: Dictionary) -> void:
	for child: Node in parent.get_children():
		if not child is Node3D:
			continue
		var spatial := child as Node3D
		if not spatial.visible or spatial.top_level:
			continue
		var relative := transform_to_root * spatial.transform
		if child is MeshInstance3D:
			var item := child as MeshInstance3D
			if (item.mesh != null and item.get_child_count() == 0 and item.material_overlay == null
					and not _has_surface_override(item) and item.transparency == 0.0):
				var key := str(item.mesh.get_instance_id(), ":", item.material_override.get_instance_id()
					if item.material_override != null else 0, ":", item.cast_shadow, ":", item.layers)
				if not groups.has(key):
					groups[key] = []
				groups[key].append({"node": item, "transform": relative})
				continue
		_collect_static(spatial, relative, groups)

func _has_surface_override(item: MeshInstance3D) -> bool:
	for index in range(item.get_surface_override_material_count()):
		if item.get_surface_override_material(index) != null:
			return true
	return false

## Reuse a prepared room when the player chooses a different promotion. The
## legacy world nodes stay alive; only the visible target identity changes.
func retarget_promotion(symbol: String) -> bool:
	var next := symbol.to_upper()
	if next not in ["Q", "R", "B", "N"] or _originals_bound:
		return false
	if next == promotion:
		return true
	var index := 1 if event == "promotion" else (2 if event == "mate" and bool(data.get("mate_promotion", false)) else -1)
	if index < 0 or index >= _identities.size():
		return false
	var identity := _identities[index]
	if not identity.retarget(next, white, data.get("piece_factory", Callable())):
		return false
	# These worlds retain actor dictionaries for legacy pose calculations.
	# Update their role metadata without replacing the referenced nodes.
	if String(data.get("skin_id", "")) in ["clockwork", "astral", "jade", "aurora"]:
		var actors: Array = get("actors")
		for actor: Dictionary in actors:
			if actor.get("root") == identity.get_parent():
				actor["kind"] = next
	promotion = next
	data["promotion"] = next
	return true
