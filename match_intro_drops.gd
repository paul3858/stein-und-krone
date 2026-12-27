extends Node
## Owns the visual entrance only. Board coordinates and rules are unchanged.

signal finished

const SCENE_SECONDS := 3.0
const PAWN_SPACING := 0.31
const PAWN_DURATION := 0.86
const PIECE_ORDER := ["p", "b", "n", "r", "q", "k"]
const PIECE_DURATIONS := [0.86, 0.98, 0.98, 1.04, 1.12, 1.26]
const CONTACT_FRACTION := 0.64
const FINAL_SECONDS := 0.58
const Effects = preload("res://match_intro_effects.gd")
const WEIGHTS := {"p": 0.52, "b": 0.68, "n": 0.87, "r": 1.24, "q": 1.12, "k": 1.38}
const RESTITUTION := {"stone": 0.17, "forest": 0.23, "forge": 0.14, "winter": 0.25,
	"clockwork": 0.20, "coral": 0.22, "astral": 0.19, "porcelain": 0.24,
	"jade": 0.21, "aurora": 0.25}

var skin: Node
var reveal: Node3D
var mechanism: Node3D
var scenery: Array[Dictionary] = []
var figures: Array[Dictionary] = []
var impacts: Array[Dictionary] = []
var effects: Effects
var skin_id := "stone"
var final_start := 0.0
var final_played := false
var elapsed := 0.0
var end_time := 0.0
var running := false
var prepared := false

func _ready() -> void:
	set_process(false)

## The caller has already positioned and oriented every figure at its resting square.
func prepare(p_skin: Node, pieces: Dictionary, p_skin_id: String = "stone") -> void:
	finish()
	skin = p_skin
	skin_id = p_skin_id if RESTITUTION.has(p_skin_id) else "stone"
	elapsed = 0.0
	final_played = false
	end_time = SCENE_SECONDS
	scenery.clear()
	figures.clear()
	impacts.clear()
	prepared = true
	if is_instance_valid(skin) and skin_id == "clockwork" and skin.hall != null:
		var arena: Node3D = skin.hall.base
		if is_instance_valid(arena) and arena.has_method("set_intro_drive_speed"):
			mechanism = arena
			mechanism.call("set_intro_drive_speed", 0.0)
	if is_instance_valid(skin) and skin.hall != null and skin.hall.base != null:
		reveal = skin.hall.base.scenery_reveal
	if is_instance_valid(reveal):
		reveal.set_intro_held(true)
		var groups: Array = _ordered_scenery(reveal.groups)
		var count := groups.size()
		for i in range(count):
			var group: Node3D = groups[i]
			if not is_instance_valid(group):
				continue
			var start := 0.08 + 2.00 * float(i) / float(maxi(1, count - 1))
			var duration := 1.02 if count > 1 else 1.65
			var height := 0.5 * Effects.GRAVITY * pow(duration * CONTACT_FRACTION, 2)
			scenery.append({"node": group, "rest": group.transform, "start": start,
				"duration": duration, "height": height, "weight": 1.0,
				"tilt": 0.014 if i % 2 == 0 else -0.014})
			_impulse(start + duration * CONTACT_FRACTION, "tritt", "", 0.22, 0.88 + 0.035 * float(i % 4))
	var phase := SCENE_SECONDS
	for kind in range(PIECE_ORDER.size()):
		var symbol: String = PIECE_ORDER[kind]
		var squares: Array[Vector2i] = []
		for square: Vector2i in pieces:
			var piece = pieces[square]
			if is_instance_valid(piece) and String(piece.symbol).to_lower() == symbol:
				squares.append(square)
		squares.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			return a.x < b.x if a.x != b.x else a.y < b.y)
		var pair_index := -1
		var last_file := -1
		var last_start := phase
		var duration: float = PIECE_DURATIONS[kind]
		for square in squares:
			# Matching files land together for both colours.
			if square.x != last_file:
				pair_index += 1
				last_file = square.x
				last_start = phase + (float(pair_index) * PAWN_SPACING if kind == 0 else 0.0)
				if kind == 0 or pair_index == 0:
					var strength := 0.30 + float(kind) * 0.045
					_impulse(last_start + duration * CONTACT_FRACTION, "kontakt", symbol, strength, 1.04 - float(kind) * 0.045)
			var piece: Node3D = pieces[square]
			var weight: float = WEIGHTS[symbol]
			figures.append({"node": piece, "rest": piece.transform, "start": last_start,
				"duration": duration, "height": 0.5 * Effects.GRAVITY * pow(duration * CONTACT_FRACTION, 2),
				"weight": weight, "symbol": symbol,
				"tilt": (0.15 if square.y < 4 else -0.15) / sqrt(weight)})
			piece.hide()
		if not squares.is_empty():
			phase = last_start + duration
	final_start = phase - 0.08
	end_time = final_start + FINAL_SECONDS
	if is_instance_valid(skin):
		effects = Effects.new()
		add_child(effects)
		effects.configure(skin_id, skin.impact_colors(), skin.preferences.intense_lights)

## The authored groups may already contain merged meshes. Rank their actual
## bounds once so the large structures arrive before the smaller ornaments.
func _ordered_scenery(groups: Array) -> Array:
	var ranked: Array[Dictionary] = []
	for i in range(groups.size()):
		var group: Node3D = groups[i]
		if not is_instance_valid(group):
			continue
		var bounds := AABB()
		var found := false
		var inverse := group.global_transform.affine_inverse()
		for mesh: GeometryInstance3D in group.find_children("*", "GeometryInstance3D", true, false):
			var local: AABB = (inverse * mesh.global_transform) * mesh.get_aabb()
			bounds = bounds.merge(local) if found else local
			found = true
		var size := bounds.size
		var score := maxf(size.y, 0.05) * sqrt(maxf(size.x * size.z, 0.01))
		ranked.append({"node": group, "score": score, "index": i})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a.index) < float(b.index) if is_equal_approx(float(a.score), float(b.score)) else float(a.score) > float(b.score))
	var ordered := []
	for entry: Dictionary in ranked:
		ordered.append(entry.node)
	return ordered

func _impulse(at: float, clip: String, symbol: String, strength: float, pitch: float) -> void:
	impacts.append({"at": at, "clip": clip, "symbol": symbol, "strength": strength,
		"pitch": pitch, "played": false})

## finish() also resumes any caller awaiting play().
func play() -> void:
	if not prepared or running:
		return
	running = true
	elapsed = 0.0
	_update_nodes()
	set_process(true)
	await finished

func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	if is_instance_valid(mechanism):
		mechanism.call("set_intro_drive_speed", smoothstep(0.10, SCENE_SECONDS, elapsed))
		if elapsed >= SCENE_SECONDS:
			mechanism = null
	_update_nodes()
	if is_instance_valid(effects):
		effects.advance(delta)
	for impact: Dictionary in impacts:
		if not impact.played and elapsed >= float(impact.at):
			impact.played = true
			_play_impact(impact)
	if not final_played and elapsed >= final_start:
		final_played = true
		if is_instance_valid(effects):
			effects.finale(Vector3(0, 0.025, 0))
		if is_instance_valid(skin):
			skin.audio.play_effect("sieg", 0.42, 0.92)
		_react_scenery(0.0)
	if final_played:
		_react_scenery(clampf((elapsed - final_start) / FINAL_SECONDS, 0.0, 1.0))
	if elapsed >= end_time:
		finish()

func _update_nodes() -> void:
	for entry: Dictionary in scenery:
		_drop(entry, false)
	for entry: Dictionary in figures:
		_drop(entry, true)

func _drop(entry: Dictionary, figure: bool) -> void:
	var node: Node3D = entry.node
	if not is_instance_valid(node):
		return
	var rest: Transform3D = entry.rest
	var age := (elapsed - float(entry.start)) / float(entry.duration)
	if age < 0.0:
		if node.visible:
			node.hide()
		return
	if not node.visible:
		node.show()
	if age >= 1.0:
		if not bool(entry.get("settled", false)):
			node.transform = rest
			if figure:
				node.pose(0.0, 0.0)
			entry.settled = true
		return
	# Height and contact time obey h = g*t²/2. Rebound velocity is the
	# impact velocity multiplied by the material's restitution coefficient.
	var height: float = entry.height
	var duration: float = entry.duration
	var fall_time := duration * CONTACT_FRACTION
	var t := age * duration
	var weight: float = entry.weight
	var restitution := clampf(float(RESTITUTION[skin_id]) / sqrt(weight), 0.08, 0.27)
	var lift := 0.0
	var lean := 0.0
	var gesture := 0.0
	if t < fall_time:
		lift = maxf(0.0, height - 0.5 * Effects.GRAVITY * t * t)
		lean = float(entry.tilt) * (1.0 - t / fall_time * 0.72)
		gesture = sin(PI * t / fall_time) * 0.23
	else:
		var after := t - fall_time
		var rebound_speed := Effects.GRAVITY * fall_time * restitution
		var flight := 2.0 * rebound_speed / Effects.GRAVITY
		if after < flight:
			lift = maxf(0.0, rebound_speed * after - 0.5 * Effects.GRAVITY * after * after)
			lean = float(entry.tilt) * 0.28 * cos(PI * after / flight) * (1.0 - after / flight)
			gesture = sin(PI * after / flight) * 0.32 * weight
	if figure and String(entry.symbol) == "k":
		var model = node
		var crown := smoothstep(CONTACT_FRACTION - 0.16, CONTACT_FRACTION + 0.03, age) * (1.0 - smoothstep(0.93, 1.0, age))
		model.pose(crown, 1.4 if skin.preferences.intense_lights else 0.0)
	elif figure:
		node.pose(gesture, 1.4 if skin.preferences.intense_lights else 0.0)
	node.transform = rest
	node.position += Vector3.UP * lift
	node.rotate_object_local(Vector3.RIGHT, lean)
	node.rotate_object_local(Vector3.FORWARD, lean * 0.36)
	if figure and t < fall_time:
		var twist := 0.46 if String(entry.symbol) == "n" else (-0.22 if String(entry.symbol) == "b" else 0.0)
		node.rotate_object_local(Vector3.UP, twist * pow(1.0 - t / fall_time, 2.0))

func _play_impact(impact: Dictionary) -> void:
	if not is_instance_valid(skin) or skin.audio == null:
		return
	var symbol: String = impact.symbol
	if symbol.is_empty():
		skin.audio.play_effect(impact.clip, impact.strength, impact.pitch)
		for entry: Dictionary in scenery:
			if is_equal_approx(float(entry.start) + float(entry.duration) * CONTACT_FRACTION, float(impact.at)):
				var group: Node3D = entry.node
				if is_instance_valid(group) and is_instance_valid(effects):
					effects.burst(group.global_position, 0.78)
	else:
		skin.audio.play_piece_effect(impact.clip, symbol, impact.strength, impact.pitch)
		if symbol in ["q", "k"]:
			skin.audio.play_effect("auftritt", 0.26, impact.pitch)
		# One sound per pair, with physical fragments at both landing points.
		for entry: Dictionary in figures:
			var node: Node3D = entry.node
			if is_instance_valid(node) and String(node.symbol).to_lower() == symbol and \
					is_equal_approx(float(entry.start) + float(entry.duration) * CONTACT_FRACTION, float(impact.at)):
				if is_instance_valid(effects):
					effects.burst(node.global_position, float(entry.weight))

## The final wave travels out from the board to the arena. All transforms
## are rebuilt from their saved rest pose, so nothing drifts after a skip.
func _react_scenery(progress: float) -> void:
	var time := clampf(progress, 0.0, 1.0)
	for entry: Dictionary in scenery:
		var group: Node3D = entry.node
		if not is_instance_valid(group):
			continue
		var rest: Transform3D = entry.rest
		group.transform = rest
		var distance := Vector2(group.global_position.x, group.global_position.z).length()
		var delay := clampf(distance / 24.0, 0.0, 0.36)
		var response := clampf((time - delay) / (1.0 - delay), 0.0, 1.0)
		var ripple := sin(TAU * response) * pow(1.0 - response, 2.0) * 0.012
		group.rotate_object_local(Vector3.RIGHT, ripple)
		group.rotate_object_local(Vector3.FORWARD, -ripple * 0.6)
	for entry: Dictionary in figures:
		if String(entry.symbol) == "k":
			var king = entry.node
			if is_instance_valid(king):
				king.pose(sin(PI * pow(time, 0.7)), 1.4 if skin.preferences.intense_lights else 0.0)

## Restores all transforms and releases visibility, including when skipped mid-fall.
func finish() -> void:
	var was_running := running
	running = false
	set_process(false)
	if is_instance_valid(mechanism):
		mechanism.call("set_intro_drive_speed", 1.0)
	mechanism = null
	if prepared:
		for entry: Dictionary in scenery + figures:
			var node: Node3D = entry.node
			if is_instance_valid(node):
				node.transform = entry.rest
				node.show()
				if entry.has("symbol"):
					node.pose(0.0, 0.0)
		if is_instance_valid(reveal):
			reveal.set_intro_held(false)
	if is_instance_valid(effects):
		effects.clear_effects()
		effects.queue_free()
	effects = null
	reveal = null
	skin = null
	prepared = false
	if was_running:
		finished.emit()
