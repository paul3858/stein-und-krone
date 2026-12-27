extends SceneTree
## Verify the five themed sound sets and the existing audio controls.

const AudioController = preload("res://stone_audio.gd")
const THEMES := ["coral", "astral", "porcelain", "jade", "aurora"]
const OLD_THEMES := ["stone", "forest", "forge", "winter", "clockwork"]
const ACTIONS := ["tritt", "schaben", "kontakt", "splitter", "schach", "rochade",
	"umwandlung", "matt", "damenbruch", "auftritt", "sieg"]
const PIECES := ["p", "n", "b", "r", "q"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("THEME SOUND: " + label)

func _run() -> void:
	var hashes := {}
	for theme: String in THEMES:
		var sounds = load("res://%s_sounds.tres" % theme)
		var pack = load("res://%s_presentation.tres" % theme)
		_check(sounds != null and pack != null and pack.sounds == sounds, theme + " assignment")
		if sounds == null:
			continue
		var loop := sounds.ambience as AudioStreamWAV
		_check(loop != null, theme + " ambience")
		if loop != null:
			_check(loop.loop_mode == AudioStreamWAV.LOOP_FORWARD, theme + " loop mode")
			_check(loop.loop_begin == 0 and loop.loop_end > 0, theme + " loop boundaries")
			_check(loop.get_length() >= 23.9 and loop.get_length() <= 24.1, theme + " duration")
			_check(loop.stereo, theme + " stereo")
			_check(not hashes.has(hash(loop.data)), theme + " unique ambience")
			hashes[hash(loop.data)] = true
		for action: String in ACTIONS:
			var stream := sounds.clips.get(action) as AudioStreamWAV
			_check(stream != null, theme + " " + action + " stream")
			if stream == null:
				continue
			_check(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, theme + " " + action + " one shot")
			_check(stream.get_length() > 0.1 and stream.get_length() < 2.0, theme + " " + action + " duration")
			_check(not hashes.has(hash(stream.data)), theme + " " + action + " unique")
			hashes[hash(stream.data)] = true
		_check(sounds.piece_bank != null and sounds.piece_bank.clips.has("kontakt_q")
			and sounds.piece_bank.clips.has("splitter_n"), theme + " piece bank")
		var audio = AudioController.new()
		audio.persistent_settings = false
		audio.sound_set = sounds
		root.add_child(audio)
		var heard: Array[String] = []
		audio.effect_started.connect(func(clip: String, _strength: float, _pitch: float) -> void: heard.append(clip))
		audio.set_levels(0.5, 0.6)
		audio.set_ambience_playing(true)
		await create_timer(0.3).timeout
		_check(audio.hall.playing, theme + " ambience starts")
		_check(is_equal_approx(audio.hall.volume_db, linear_to_db(0.6)), theme + " ambience level")
		audio.set_cinematic_depth(1.0)
		_check(is_equal_approx(audio.hall.volume_db, linear_to_db(0.6 * 0.49)), theme + " cinematic level")
		audio.play_effect("rochade", 0.7)
		_check(heard == ["rochade"], theme + " event playback")
		_check(is_equal_approx(audio.effects["rochade"].volume_db, linear_to_db(0.35)), theme + " effect level")
		# Exercise every event through the same controller used during a game.
		# Check the selected stream as well as the emitted event and active player.
		for action: String in ACTIONS:
			var previous_count := heard.size()
			audio.play_effect(action, 0.4)
			_check(heard.size() == previous_count + 1 and heard.back() == action,
				theme + " " + action + " dispatched")
			_check(audio.effects.has(action) and audio.effects[action].stream == sounds.clips[action],
				theme + " " + action + " correct stream")
			_check(audio.effects[action].playing, theme + " " + action + " playing")
		for action: String in ["kontakt", "splitter"]:
			for piece: String in PIECES:
				var key := action + "_" + piece
				var voice := sounds.piece_bank.clips.get(key) as AudioStreamWAV
				_check(voice != null, theme + " " + key + " bank voice")
				if voice == null:
					continue
				_check(voice.get_length() >= 0.119 and voice.get_length() <= 0.901,
					theme + " " + key + " duration")
				_check(not hashes.has(hash(voice.data)), theme + " " + key + " unique")
				hashes[hash(voice.data)] = true
				audio.play_piece_effect(action, piece.to_upper(), 0.4)
				_check(not heard.is_empty() and heard.back() == key, theme + " " + key + " selected")
				_check(audio.effects[key].stream == voice, theme + " " + key + " bank stream")
		audio.play_piece_effect("kontakt", "?", 0.4)
		_check(heard.back() == "kontakt" and audio.effects["kontakt"].stream == sounds.clips["kontakt"],
			theme + " fallback")
		audio.set_levels(0.0, 0.0)
		_check(not audio.hall.playing and not audio.effects["rochade"].playing, theme + " mute")
		audio.set_levels(0.5, 0.6)
		await create_timer(0.3).timeout
		_check(audio.hall.playing, theme + " ambience resumes")
		audio.set_ambience_playing(false)
		_check(not audio.hall.playing, theme + " ambience stops")
		audio.stop_playback()
		audio.queue_free()
		await process_frame
	for theme: String in OLD_THEMES:
		var sounds = load("res://%s_sounds.tres" % theme)
		var loop := sounds.ambience as AudioStreamWAV if sounds != null else null
		_check(loop != null and loop.loop_mode == AudioStreamWAV.LOOP_FORWARD, theme + " legacy loop")
	await _check_playback_wrap()
	print("THEME SOUND TEST failures=", failures, " unique streams=", hashes.size())
	quit(1 if failures else 0)

func _check_playback_wrap() -> void:
	# Four times normal speed crosses a 24-second loop in six real seconds.
	var players: Dictionary[String, AudioStreamPlayer] = {}
	var previous: Dictionary[String, float] = {}
	var wrapped := {}
	var finished := {}
	for theme: String in THEMES:
		var sounds = load("res://%s_sounds.tres" % theme)
		var player := AudioStreamPlayer.new()
		player.stream = sounds.ambience
		player.pitch_scale = 4.0
		player.volume_db = -60.0
		root.add_child(player)
		player.finished.connect(func() -> void: finished[theme] = true)
		players[theme] = player
		previous[theme] = 0.0
		player.play()
	for i in range(75):
		await create_timer(0.1).timeout
		for theme: String in THEMES:
			var position := players[theme].get_playback_position()
			if position + 1.0 < previous[theme]:
				wrapped[theme] = true
			previous[theme] = position
	for theme: String in THEMES:
		var player := players[theme]
		_check(wrapped.has(theme) and player.playing and not finished.has(theme), theme + " playback wraps")
		player.stop()
		player.queue_free()
	await process_frame
	# Let the audio mixer release the stopped playbacks before the test exits.
	await create_timer(0.7).timeout
