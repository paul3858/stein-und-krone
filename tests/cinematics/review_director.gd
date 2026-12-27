extends SceneTree
## Independent lifecycle and classification checks for CINEMATIC-028.

const Director = preload("res://cinematics/director.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CINEMATIC-028 director " + label)

func _run() -> void:
	root.size = Vector2i(1280, 800)
	_check(Director.classify("", "", false, false) == "", "quiet move")
	_check(Director.classify("p", "", false, false) == "", "pawn capture")
	_check(Director.classify("b", "", false, false) == "", "bishop capture")
	_check(Director.classify("R", "", false, false) == "capture_rook", "rook capture")
	_check(Director.classify("q", "", false, false) == "capture_queen", "queen capture")
	_check(Director.classify("q", "n", false, false) == "promotion", "promotion over capture")
	_check(Director.classify("q", "n", true, true) == "mate", "mate over all other flags")
	_check(Director.classify("", "", true, false) == "castle", "castle")
	_check(Director.duration_for("unknown", "mate") == 0.0, "unknown skin duration")
	var director = Director.new()
	root.add_child(director)
	_check(not director.play({"skin_id": "unknown", "event": "mate"}, 12.0, 0.0), "invalid skin rejected")
	_check(not director.play({"skin_id": "stone", "event": "quiet"}, 12.0, 0.0), "invalid event rejected")
	for i in range(IDS.size() + EVENTS.size()):
		var id: String = IDS[i] if i < IDS.size() else "stone"
		var event: String = EVENTS[i % EVENTS.size()]
		var duration: float = Director.duration_for(id, event)
		_check(duration >= 10.0 and duration <= 19.0, id + "/" + event + " duration")
		var context := {"skin_id": id, "event": event, "attacker": "N", "victim": "Q" if event == "capture_queen" else "R",
			"promotion": "N", "white": i % 2 == 0, "intense_lights": false, "screen_shake": false}
		_check(director.play(context, duration, 0.0), id + "/" + event + " starts")
		if not director.active:
			continue
		_check(director.viewport != null and director.viewport.own_world_3d, id + " independent 3D world")
		_check(director.viewport.gui_disable_input, id + " no input capture")
		_check(director.viewport.size == Vector2i(1280, 800), id + " viewport dimensions")
		_check(director.transition.get_shader_parameter("edge_light") == 0.0, id + " light option")
		var world_ref: WeakRef = weakref(director.world)
		var viewport_ref: WeakRef = weakref(director.viewport)
		var player_ref: WeakRef
		if director.player != null:
			player_ref = weakref(director.player)
		for p: float in [0.0, 0.13, 0.5, 0.88, 1.0, -0.5, 1.5]:
			director.sample(p)
			_check(is_finite(director.progress) and director.progress >= 0.0 and director.progress <= 1.0,
				id + " progress clamped")
		_check(is_zero_approx(director.reveal), id + " reveal ends")
		director.close()
		director.close()
		_check(not director.active and not director.visible and director.world == null and director.viewport == null,
			id + " close is idempotent")
		await process_frame
		await process_frame
		_check(world_ref.get_ref() == null and viewport_ref.get_ref() == null, id + " viewport and world released")
		if player_ref != null:
			_check(player_ref.get_ref() == null, id + " audio released")
		cases += 1
	director.free()
	# Playback references are released by the audio mixer asynchronously.
	await create_timer(0.5).timeout
	print("CINEMATIC-028 director cases=", cases, " failures=", failures)
	quit(1 if failures or cases != IDS.size() + EVENTS.size() else 0)
