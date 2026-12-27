extends Node3D
## Temporary Clockwork staging. The caller owns rules, history, camera and the final commit.

signal cue(name: String, strength: float, pitch: float)

const Guardians = preload("res://clockwork_guardians.gd")
const BoardEffects = preload("res://clockwork_sequence_effects.gd")
const CONTACT := 0.52

## The shared radius matches the clockwork guardian's foot geometry.
static func base_radius(symbol: String) -> float:
	return 0.66 if symbol.to_lower() in ["r", "q", "k"] else 0.56

## First intersection with the victim's foot, clipped to the actual move.
## En passant uses the real victim square rather than assuming it is the target.
static func capture_stop(source: Vector3, destination: Vector3, victim_position: Vector3,
		attacker_symbol: String, victim_symbol: String) -> Vector3:
	var path := destination - source
	path.y = 0.0
	var length := path.length()
	if length < 0.0001 or not victim_position.is_finite():
		return destination
	var direction := path / length
	var offset := victim_position - source
	offset.y = 0.0
	var along := offset.dot(direction)
	var sideways_sq := maxf(0.0, offset.length_squared() - along * along)
	var radius := base_radius(attacker_symbol) + base_radius(victim_symbol) + 0.025
	if sideways_sq >= radius * radius:
		return destination
	var entry := along - sqrt(maxf(0.0, radius * radius - sideways_sq))
	var distance := clampf(entry, 0.0, length)
	var result := source + direction * distance
	result.y = lerpf(source.y, destination.y, distance / length)
	return result

static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

var spec: Dictionary = {}
var kind := "capture"
var snapshots: Dictionary[Node3D, Dictionary] = {}
var actor: Node3D
var victim: Node3D
var rook: Node3D
var promoted: Node3D
var mated_king: Node3D
var attacker: Node3D
var background: Array[Node3D] = []
var guardian: Node3D
var auxiliary: Node3D
var promotion_guardian: Node3D
var effects: BoardEffects
var fired: Dictionary = {}
var active := false
var gentle := false
var start := Vector3.ZERO
var target := Vector3.ZERO
var capture_at := Vector3.ZERO
var rook_start := Vector3.ZERO
var rook_end := Vector3.ZERO
var king_at := Vector3.ZERO
var attack_at := Vector3.ZERO
var visual_start := Vector3.ZERO

## The caller adds this node to the game at identity before setup(). Positions are
## in game space, with the board at y=0.015. setup() never changes game data.
func setup(action: String, data: Dictionary) -> void:
	close()
	for child: Node in get_children():
		child.free()
	spec = data.duplicate()
	kind = action if action in ["capture", "castle", "promotion", "mate"] else "capture"
	actor = spec.get("actor") as Node3D
	victim = spec.get("victim") as Node3D
	rook = spec.get("rook") as Node3D
	promoted = spec.get("promoted") as Node3D
	mated_king = spec.get("mated_king") as Node3D
	attacker = spec.get("attacker", actor) as Node3D
	for piece: Node3D in [actor, victim, rook, promoted, mated_king, attacker]:
		_remember(piece)
	background.clear()
	for piece: Node3D in spec.get("background_pieces", []):
		if is_instance_valid(piece) and not snapshots.has(piece):
			_remember(piece)
			background.append(piece)
	start = spec.get("source", Vector3.ZERO)
	target = spec.get("target", start)
	visual_start = actor.position if is_instance_valid(actor) else start
	capture_at = spec.get("capture_position", target)
	if not capture_at.is_finite():
		capture_at = target
	rook_start = spec.get("rook_source", start)
	rook_end = spec.get("rook_target", target)
	king_at = spec.get("king_position", target)
	attack_at = spec.get("attack_position", target)
	if not attack_at.is_finite():
		attack_at = target
	gentle = bool(spec.get("gentle", false)) or bool(spec.get("reduced_motion", false))
	fired.clear()
	active = true
	show()
	if not gentle:
		var colors: PackedColorArray = spec.get("colors", PackedColorArray([Color("#d0a669"), Color("#fff0c8")]))
		guardian = _guardian(String(spec.get("attacker_symbol", "K")), colors)
		if is_instance_valid(victim):
			auxiliary = _guardian(String(spec.get("victim_symbol", "Q")), colors)
		elif is_instance_valid(rook):
			auxiliary = _guardian("R" if _white(actor) else "r", colors)
		if is_instance_valid(promoted):
			promotion_guardian = _guardian(String(spec.get("promotion_symbol", "Q")), colors)
		effects = BoardEffects.new()
		add_child(effects)
		effects.configure(kind, spec)
	sample(0.0)

func _remember(piece: Node3D) -> void:
	if is_instance_valid(piece) and not snapshots.has(piece):
		snapshots[piece] = {"transform": piece.transform, "visible": piece.visible}

func _white(piece: Node3D) -> bool:
	if not is_instance_valid(piece):
		return true
	var symbol: String = piece.get("symbol")
	return symbol == symbol.to_upper()

func _guardian(symbol: String, colors: PackedColorArray) -> Node3D:
	var result: Node3D = Guardians.create(symbol, colors, bool(spec.get("intense_lights", true)))
	add_child(result)
	result.hide()
	return result

func _yaw(from: Vector3, to: Vector3) -> float:
	var direction := to - from
	return atan2(direction.x, direction.z) if direction.length_squared() > 0.0001 else 0.0

func _piece_at(piece: Node3D, point: Vector3, visible_now: bool, lean := 0.0, axis := Vector3.RIGHT) -> void:
	if not is_instance_valid(piece) or not snapshots.has(piece):
		return
	var original: Transform3D = snapshots[piece].transform
	piece.transform = original
	piece.position = point
	if absf(lean) > 0.00001:
		piece.basis = original.basis * Basis(axis.normalized(), lean)
	piece.visible = visible_now

func _scale_piece(piece: Node3D, amount: float) -> void:
	if not is_instance_valid(piece) or not snapshots.has(piece):
		return
	piece.basis = piece.basis.scaled_local(Vector3.ONE * maxf(0.001, amount))
	piece.visible = piece.visible and amount > 0.005

func _pose_guard(model: Node3D, point: Vector3, yaw: float, unfold: float, action: float, time: float, height: float = 0.0) -> void:
	if not is_instance_valid(model):
		return
	model.show()
	model.position = point + Vector3.UP * height
	model.rotation = Vector3(0, yaw, 0)
	model.scale = Vector3.ONE
	Guardians.pose(model, clampf(unfold, 0.0, 1.0), clampf(action, 0.0, 1.0), clampf(time, 0.0, 1.0))

## Sampling is deterministic. Cue crossings are consumed once per setup, so
## seeking backwards for a preview does not replay sounds.
func sample(progress: float) -> void:
	if not active:
		return
	var p := clampf(progress, 0.0, 1.0)
	if gentle:
		_sample_gentle(p)
		return
	var unpack := smoothstep(0.035, 0.25, p) * (1.0 - smoothstep(0.79, 0.98, p))
	var advance := smoothstep(0.25, CONTACT, p)
	var follow := smoothstep(CONTACT + 0.025, 0.76, p)
	var direction := target - start
	direction.y = 0.0
	var dir := direction.normalized() if direction.length_squared() > 0.0001 else Vector3.FORWARD
	var yaw := _yaw(start, target)
	var symbol := String(spec.get("attacker_symbol", "K")).to_lower()
	var profile := {"p": Vector3(0.055, 0.055, 0.0), "n": Vector3(0.10, 0.30, 0.20),
		"b": Vector3(0.085, 0.085, -0.13), "r": Vector3(0.15, 0.035, 0.0),
		"q": Vector3(0.09, 0.10, 0.10), "k": Vector3(0.13, 0.055, -0.04)}.get(symbol, Vector3(0.1, 0.06, 0)) as Vector3
	var halt := (capture_stop(start, target, capture_at, String(spec.get("attacker_symbol", "K")),
		String(spec.get("victim_symbol", "Q"))) if is_instance_valid(victim) else target)
	var travel := visual_start.lerp(halt, advance) + (target - halt) * follow
	var windup := smoothstep(0.08, 0.23, p) * (1.0 - smoothstep(0.23, 0.36, p))
	travel -= dir * profile.x * windup
	travel += dir.cross(Vector3.UP) * profile.z * sin(PI * advance)
	var lift := sin(PI * advance) * profile.y + sin(PI * follow) * 0.018
	var action := clampf(advance * 0.78 + follow * 0.22, 0.0, 1.0)
	var emerge := smoothstep(0.035, 0.23, p)
	var settle := smoothstep(0.79, 0.99, p)
	var guard_size := emerge * (1.0 - settle)
	if is_instance_valid(promoted):
		guard_size = emerge * (1.0 - smoothstep(0.71, 0.86, p))
	# Adjacent squares can be closer than the combined diameter of two guards.
	# Let the victim recoil slightly and scale both feet just enough to stay clear.
	var victim_form := smoothstep(0.25, 0.42, p) if is_instance_valid(victim) else 0.0
	var break_age := smoothstep(CONTACT, 0.79, p)
	var victim_point := capture_at
	var fit := 1.0
	if is_instance_valid(victim):
		var radius_a := base_radius(String(spec.get("attacker_symbol", "K")))
		var radius_v := base_radius(String(spec.get("victim_symbol", "Q")))
		var away := capture_at - halt
		away.y = 0.0
		var separation := away.length()
		away = away.normalized() if separation > 0.0001 else dir
		var recoil := minf(0.10, maxf(0.0, radius_a + radius_v - separation) * 0.45)
		victim_point += away * recoil * smoothstep(0.28, 0.47, p)
		# The impact carries the disassembled assemblies in the attack direction.
		# The actor follows into the vacated square without collapsing at its centre.
		victim_point += (target - halt) * follow
		var base_remaining := 1.0 - smoothstep(0.0, 0.48, break_age)
		var requested := radius_a * guard_size + radius_v * victim_form * base_remaining
		if base_remaining > 0.0001 and requested > 0.0001:
			fit = minf(1.0, maxf(0.01, _flat_distance(travel, victim_point) - 0.025) / requested)
	# Actual pieces remain the authoritative models at the start and end.
	_piece_at(actor, visual_start, p < 0.23)
	_scale_piece(actor, 1.0 - emerge)
	if p >= 0.79 and not is_instance_valid(promoted):
		_piece_at(actor, target, true)
		_scale_piece(actor, settle)
	if is_instance_valid(guardian):
		if guard_size > 0.005:
			_pose_guard(guardian, travel, yaw + profile.z * sin(PI * advance), unpack, action, p, lift)
			guardian.scale = Vector3.ONE * guard_size * fit
		else:
			guardian.hide()
	if is_instance_valid(victim):
		var warning := smoothstep(0.45, CONTACT, p)
		_piece_at(victim, victim_point, victim_form < 1.0, -0.035 * warning)
		_scale_piece(victim, 1.0 - victim_form)
		if is_instance_valid(auxiliary):
			if victim_form > 0.005 and p < 0.79:
				var victim_unfold := smoothstep(0.25, 0.47, p)
				_pose_guard(auxiliary, victim_point, _yaw(victim_point, start), victim_unfold, warning, p)
				auxiliary.scale = Vector3.ONE * victim_form * fit
				_dismantle(auxiliary, break_age)
			else:
				auxiliary.hide()
	if is_instance_valid(rook):
		var rook_move := smoothstep(0.26, 0.65, p)
		var rook_point := rook_start.lerp(rook_end, rook_move)
		_piece_at(rook, rook_end if p >= 0.79 else rook_start, p < 0.23 or p >= 0.79)
		_scale_piece(rook, 1.0 - emerge if p < 0.79 else settle)
		if is_instance_valid(auxiliary):
			if guard_size > 0.005:
				_pose_guard(auxiliary, rook_point, _yaw(rook_start, rook_end), unpack, rook_move, p,
					sin(PI * rook_move) * 0.055)
				auxiliary.scale = Vector3.ONE * guard_size
			else:
				auxiliary.hide()
	if is_instance_valid(promoted):
		_piece_at(promoted, target, p >= 0.88)
		_scale_piece(promoted, smoothstep(0.88, 1.0, p))
		if is_instance_valid(promotion_guardian):
			var form := smoothstep(0.70, 0.85, p) * (1.0 - smoothstep(0.88, 1.0, p))
			if form > 0.005:
				_pose_guard(promotion_guardian, target, yaw, form, smoothstep(0.70, 0.94, p), p)
				promotion_guardian.scale = Vector3.ONE * form
			else:
				promotion_guardian.hide()
	if is_instance_valid(mated_king):
		var response := smoothstep(CONTACT, 0.72, p) * (1.0 - smoothstep(0.82, 0.99, p))
		_piece_at(mated_king, king_at, true, 0.075 * response)
	if kind == "mate" and is_instance_valid(attacker) and attacker not in [actor, rook, promoted]:
		var response := smoothstep(0.53, 0.71, p) * (1.0 - smoothstep(0.78, 0.98, p))
		_piece_at(attacker, attack_at + Vector3.UP * 0.035 * response, true, -0.035 * response)
	# Pull nearby pieces down towards the board during the close-up, then restore
	# their exact transforms. This prevents intersecting neighbouring silhouettes.
	var clear := smoothstep(0.10, 0.36, p) * (1.0 - smoothstep(0.77, 0.98, p))
	for piece: Node3D in background:
		if not is_instance_valid(piece) or not snapshots.has(piece):
			continue
		var original: Dictionary = snapshots[piece]
		var transform_before: Transform3D = original.transform
		var distance := Vector2(transform_before.origin.x - target.x, transform_before.origin.z - target.z).length()
		var proximity := 1.0 - smoothstep(2.0, 5.0, distance)
		var scale_factor := 1.0 - clear * lerpf(0.32, 0.96, proximity)
		piece.transform = transform_before
		piece.basis = transform_before.basis.scaled_local(Vector3.ONE * scale_factor)
		piece.visible = bool(original.visible) and scale_factor > 0.025
	if is_instance_valid(effects):
		effects.sample(p, victim_point, is_instance_valid(victim))
	_cues(p)

## The victim's articulated assemblies separate, spin and fall. The remaining
## base collapses last; no captured figure returns during the sequence.
func _dismantle(model: Node3D, age: float) -> void:
	var joints := model.get_children()
	var strike := String(spec.get("attacker_symbol", "K")).to_lower()
	var spread := float({"p": 0.70, "n": 1.30, "b": 1.08, "r": 0.88, "q": 1.22, "k": 1.0}.get(strike, 1.0))
	for i in range(joints.size()):
		var joint := joints[i] as Node3D
		if joint == null:
			continue
		var is_base := String(joint.name) == "Sockel"
		var delay := 0.22 if is_base else float(i % 4) * 0.025
		var t := clampf((age - delay) / (1.0 - delay), 0.0, 1.0)
		if is_base:
			# The foot retracts first, releasing the target square to the attacker.
			joint.scale *= maxf(0.001, 1.0 - smoothstep(0.0, 0.48, age))
			continue
		var angle := float(i) * 2.399963
		# Knight leaps scatter wider, straight rook impacts remain compact, and
		# bishops turn the loose assemblies as they fall.
		if strike == "b":
			angle += t * 1.8
		var radial := Vector3(cos(angle), 0, sin(angle))
		var seconds := t * 0.50
		joint.position += radial * (0.45 + float(i % 3) * 0.15) * seconds * spread
		joint.position.y = maxf(0.035, joint.position.y + (0.65 + float(i % 3) * 0.3) * seconds - 4.905 * seconds * seconds)
		joint.rotation += Vector3(1.7 * cos(angle), 2.1, 1.7 * sin(angle)) * seconds
		joint.scale *= maxf(0.001, 1.0 - smoothstep(0.49, 1.0, t))

func _sample_gentle(p: float) -> void:
	var landed := p >= CONTACT
	_piece_at(actor, target if landed else visual_start, not landed or not is_instance_valid(promoted))
	if is_instance_valid(victim):
		_piece_at(victim, capture_at, not landed)
	if is_instance_valid(rook):
		_piece_at(rook, rook_end if landed else rook_start, true)
	if is_instance_valid(promoted):
		_piece_at(promoted, target, landed)
	if is_instance_valid(mated_king):
		_piece_at(mated_king, king_at, true)
	if landed:
		_emit_once("lock", 0.42, 0.93)

func _emit_once(name: String, strength: float, pitch: float) -> void:
	if fired.has(name):
		return
	fired[name] = true
	cue.emit(name, strength, pitch)

func _cues(p: float) -> void:
	if p >= 0.035:
		_emit_once("mechanism", 0.35, 0.84)
	if p >= 0.12:
		_emit_once("unfold", 0.49, 1.02)
	if p >= CONTACT:
		_emit_once("strike", 0.65, 0.91)
		if is_instance_valid(victim):
			_emit_once("dismantle", 0.58, 0.87)
	if p >= 0.71 and (kind in ["mate", "promotion"]):
		_emit_once("crown", 0.52, 1.08)
	if p >= 0.79:
		_emit_once("fold", 0.40, 0.95)
	if p >= 0.95:
		_emit_once("lock", 0.44, 0.89)

## Safe to call repeatedly, including before setup or after an interrupted move.
func close() -> void:
	if not active:
		hide()
		return
	active = false
	for piece: Node3D in snapshots:
		if is_instance_valid(piece):
			var original: Dictionary = snapshots[piece]
			piece.transform = original.transform
			piece.visible = original.visible
	snapshots.clear()
	hide()
