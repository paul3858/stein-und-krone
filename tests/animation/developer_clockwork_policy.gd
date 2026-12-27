extends SceneTree
## Film selection and legacy Clockwork audio budget checks.

const Director = preload("res://cinematics/director.gd")
const Audio = preload("res://stone_audio.gd")
const Cues = preload("res://clockwork_cue_audio.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CLOCKWORK POLICY " + label)

func _run() -> void:
	_check(Director.classify("", "", false, false) == "", "quiet move")
	_check(Director.classify("n", "", false, false) == "", "ordinary capture")
	_check(Director.classify("r", "", false, false) == "capture_rook", "rook capture")
	_check(Director.classify("Q", "", false, false) == "capture_queen", "queen capture")
	_check(Director.classify("", "", true, false) == "castle", "castle")
	_check(Director.classify("q", "", true, true) == "mate", "mate takes priority")
	_check(Director.classify("r", "q", false, false) == "promotion", "promotion capture")
	_check(Director.classify("q", "q", false, true) == "mate", "promotion mate")
	for skin: String in Director.SKINS:
		for event: String in Director.EVENT_SECONDS:
			_check(Director.duration_for(skin, event) > 0.0, skin + " " + event + " duration")
	_check(Director.duration_for("unknown", "mate") == 0.0, "unknown skin")
	_check(Director.duration_for("clockwork", "unknown") == Director.EVENT_SECONDS.castle, "unknown event duration fallback")

	var audio := Audio.new()
	audio.persistent_settings = false
	root.add_child(audio)
	Cues.install(audio)
	var count := audio.effects.size()
	Cues.install(audio)
	_check(audio.effects.size() == count, "registration is idempotent")
	for piece: String in ["p", "n", "b", "r", "q", "k"]:
		_check(Cues.select_cue("strike", "capture", piece.to_upper(), "q") == "strike_" + piece, "attacker cue " + piece)
	_check(Cues.select_cue("strike", "castle", "k", "") == "castle_bolt", "castle cue")
	_check(Cues.select_cue("dismantle", "capture", "n", "R") == "dismantle_rook", "rook cue")
	_check(Cues.select_cue("dismantle", "capture", "n", "Q") == "dismantle_queen", "queen cue")
	_check(Cues.select_cue("crown", "mate", "n", "") == "mate_resolve", "mate cue")
	_check(Cues.select_cue("crown", "promotion", "p", "") == "promotion_rise", "promotion cue")
	Cues.play(audio, "strike", 0.6, 1.0, "capture", "N", "q")
	_check(audio.effects[Cues.PREFIX + "strike_n"].playing, "selected cue plays")
	audio.stop_effects()
	for key: String in Cues.BANK:
		Cues.play(audio, key, 0.6, 1.0)
	var active := 0
	for key: String in Cues.BANK:
		if audio.effects[Cues.PREFIX + key].playing:
			active += 1
	_check(active > 0 and active <= Cues.VOICES, "voice limit")
	audio.stop_effects()
	for key: String in Cues.BANK:
		_check(not audio.effects[Cues.PREFIX + key].playing, "stop " + key)
	audio.set_levels(0.0, 0.0)
	Cues.play(audio, "crown", 1.0, 1.0)
	_check(not audio.effects[Cues.PREFIX + "crown"].playing, "muted")
	audio.stop_playback()
	await create_timer(0.5).timeout
	audio.queue_free()
	await process_frame
	await process_frame
	print("CLOCKWORK POLICY failures=", failures)
	quit(1 if failures else 0)
