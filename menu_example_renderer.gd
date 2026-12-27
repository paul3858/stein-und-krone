extends Node

signal cue(name: String, strength: float, pitch: float)

const Pack = preload("res://presentation_pack.gd")
const Profile = preload("res://polish_profile.gd")
const Prefs = preload("res://visual_preferences.gd")
const Rules = preload("res://chess_rules.gd")
const Stage = preload("res://chess_stage.gd")
const StoneSkin = preload("res://stone_skin.gd")
const Piece = preload("res://stone_piece.gd")
const Example = preload("res://menu_example.gd")
const Clip = preload("res://menu_example_clip.gd")
const FRAMING := Vector2i(640, 368)

var polish: Profile
var gallery := SubViewport.new()
var camera := Camera3D.new()
var scene: Node3D
var movers: Node3D
var effects: Node3D
var skin: StoneSkin
var example: Example
var move: Rules.Move
var moving: Piece
var captured: Piece
var promoted: Piece
var actor_symbol := ""
var target_symbol := ""
var start := Vector3.ZERO
var goal := Vector3.ZERO
var direction := Vector3.ZERO
var duration := 1.0
var contact := 0.53
var audio_level := 0.72
var active_id := ""
var revision := 0
var loop: Tween


func _ready() -> void:
	gallery.own_world_3d = true
	gallery.gui_disable_input = true
	gallery.size = FRAMING
	gallery.msaa_3d = Viewport.MSAA_2X
	gallery.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(gallery)
	gallery.add_child(camera)
	camera.current = true
	camera.near = 0.10
	camera.far = 58.0


func start_example(pack: Pack, bright: bool) -> void:
	if active_id == pack.id or pack.menu_example == null or DisplayServer.get_name() == "headless":
		return
	stop()
	example = pack.menu_example
	var position: Rules = Rules.from_fen(example.position)
	move = position.find_notation(example.move)
	if move == null:
		push_warning("Ungültiger Beispielzug für " + pack.display_name)
		return
	active_id = pack.id
	var session := revision
	actor_symbol = position.board[move.source]
	target_symbol = position.board.get(move.capture, "")
	start = Stage.square(move.source.x, move.source.y)
	goal = Stage.square(move.target.x, move.target.y)
	direction = (goal - start).normalized()
	duration = example.seconds
	contact = 0.40 if not move.promotion.is_empty() else (0.50 if not target_symbol.is_empty() else 0.72)
	_build_scene(pack, position, bright)
	_reset_move()
	gallery.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await RenderingServer.frame_post_draw
	if session == revision:
		_play_move()


func set_audio(level: float) -> void:
	audio_level = clampf(level, 0.0, 1.0)
	if is_instance_valid(skin):
		skin.audio.set_levels(audio_level * polish.menu_example_volume, 0.0)


func fit_display(extent: Vector2) -> void:
	if extent.x < 16.0 or extent.y < 16.0:
		return
	var aspect := clampf(extent.aspect(), 1.2, 5.2)
	var height := mini(FRAMING.y, roundi(FRAMING.x / aspect))
	var width := roundi(height * aspect)
	var resolution := Vector2i(width, height)
	if gallery.size != resolution:
		gallery.size = resolution


func stop() -> void:
	revision += 1
	active_id = ""
	if loop != null:
		loop.kill()
		loop = null
	gallery.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if is_instance_valid(scene):
		skin.audio.stop_playback()
		gallery.remove_child(scene)
		scene.queue_free()
		scene = null
		skin = null


func _build_scene(pack: Pack, position: Rules, bright: bool) -> void:
	scene = Node3D.new()
	gallery.add_child(scene)
	var stage: Stage = pack.stage_script.new()
	stage.palette = pack.palette
	scene.add_child(stage)
	effects = Node3D.new()
	movers = Node3D.new()
	scene.add_child(effects)
	scene.add_child(movers)
	skin = pack.skin_script.new()
	skin.menu_preview = true
	skin.effects = effects
	skin.stage = stage
	skin.polish = polish
	skin.preferences = Prefs.new()
	skin.preferences.intense_lights = bright
	skin.preferences.screen_shake = false
	skin.motions = pack.motions
	skin.sound_set = pack.sounds
	skin.hall_script = pack.arena_script
	skin.arena_set = pack.arenas
	scene.add_child(skin)
	skin.audio.effect_started.connect(cue.emit)
	skin.hall.set_gameplay(true, bright)
	set_audio(audio_level)
	for square in position.board:
		if square not in [move.source, move.capture]:
			_piece(position.board[square], Stage.square(square.x, square.y), scene)
	var center := start.lerp(goal, 0.60)
	var key := SpotLight3D.new()
	scene.add_child(key)
	key.position = center + Vector3(-2.10, 4.0, 2.45)
	key.look_at(center + Vector3.UP * 0.50)
	key.light_color = pack.palette.key_color.lerp(pack.ui_accent.lightened(0.45), 0.29)
	key.light_energy = 0.91 if bright else 0.38
	key.spot_range = 9.0
	key.spot_angle = 33.0
	_frame(0.0)
	skin.hall.orient(camera.position)


func _piece(symbol: String, point: Vector3, parent: Node3D) -> Piece:
	var figure := skin.stage.make_piece(symbol)
	parent.add_child(figure)
	skin.rest_piece(figure, symbol, point)
	return figure


func _reset_move() -> void:
	for group in [movers, effects]:
		for node in group.get_children():
			group.remove_child(node)
			node.queue_free()
	moving = _piece(actor_symbol, start, movers)
	captured = null
	promoted = null
	if not target_symbol.is_empty():
		captured = _piece(target_symbol, Stage.square(move.capture.x, move.capture.y), movers)
	if not move.promotion.is_empty():
		var symbol := move.promotion.to_upper() if Rules.white(actor_symbol) else move.promotion
		promoted = _piece(symbol, goal, movers)
		promoted.hide()
	_frame(0.0)


func _play_move() -> void:
	loop = create_tween().bind_node(scene)
	loop.tween_interval(Clip.PREROLL)
	loop.tween_callback(_start_move)
	var previous := 0.0
	for tick in example.mechanical_beats:
		if tick > previous and tick < contact:
			loop.tween_method(_animate, previous, tick, duration * (tick - previous))
			loop.tween_callback(skin.audio.play_effect.bind("tritt", 0.24, 1.11 + tick * 0.12))
			previous = tick
	loop.tween_method(_animate, previous, contact, duration * (contact - previous))
	loop.tween_callback(_make_contact)
	if promoted == null:
		loop.tween_method(_animate, contact, 1.0, duration * (1.0 - contact))
	else:
		var reveal := contact + 0.10
		loop.tween_method(_animate, contact, reveal, duration * (reveal - contact))
		loop.tween_callback(func() -> void: skin.renewal(goal, actor_symbol, duration * 0.49))
		loop.tween_method(_animate, reveal, 0.91, duration * (0.91 - reveal))
		loop.tween_callback(func() -> void: skin.promotion_landing(goal, promoted.symbol, 0.27))
		loop.tween_method(_animate, 0.91, 1.0, duration * 0.09)


func _start_move() -> void:
	skin.move_sound(actor_symbol, captured != null)
	if actor_symbol.to_lower() == "n" and skin.impact_style() == StoneSkin.ImpactStyle.STONE:
		skin.audio.play_effect("tritt", 0.27, 1.16)
	if captured != null:
		skin.attack_trace(start, goal, actor_symbol, duration * contact)


func _animate(phase: float) -> void:
	var striking := captured != null
	var hit := goal - direction * polish.capture_contact_gap if striking else goal
	skin.move_piece(moving, actor_symbol, start, hit, phase, contact, striking)
	if striking:
		var after := skin.capture_follow_through((phase - contact) * duration, (1.0 - contact) * duration)
		moving.position += (goal - hit) * after
		if phase < contact:
			var bracing := smoothstep(contact - polish.capture_reaction_seconds / duration, contact, phase)
			var point := Stage.square(move.capture.x, move.capture.y)
			skin.react_to_capture(captured, point, direction, bracing)
	if phase >= contact:
		if promoted == null:
			skin.contact_pose(moving, clampf(inverse_lerp(contact, contact + 0.26, phase), 0.0, 1.0), false, direction)
		elif phase >= contact + 0.10:
			skin.promotion_pose(moving, promoted, smoothstep(contact + 0.10, 0.94, phase), false)
	_frame(phase)


func _make_contact() -> void:
	if captured != null:
		var weight: float = {"q": 0.93, "r": 0.61, "b": 0.27, "n": 0.23}.get(target_symbol.to_lower(), 0.18)
		var point := Stage.square(move.capture.x, move.capture.y)
		var remaining := duration * (1.0 - contact) + 0.22
		skin.animate_capture(captured, point, target_symbol, weight, minf(0.86, remaining), direction)
		skin.capture_imprint(point, direction, weight, remaining, target_symbol)
	elif promoted == null:
		skin.landing(goal, actor_symbol, 0.30, direction)


func _frame(phase: float) -> void:
	var turn := smoothstep(0.08, 0.93, phase)
	var move_in := smoothstep(0.05, contact, phase)
	var angle := deg_to_rad(example.angle + example.sweep * turn)
	var focus := start.lerp(goal, lerpf(0.52, 0.74, move_in))
	focus.y = 0.67 + (0.24 * turn if promoted != null else 0.0)
	var range := maxf(4.29, 3.64 + start.distance_to(goal) * 0.33) - move_in * 0.34
	camera.fov = lerpf(43.0, 39.0, move_in)
	camera.position = focus + Vector3(sin(angle) * range, lerpf(2.35, 1.94, turn), cos(angle) * range)
	camera.look_at(focus)
