extends SceneTree
## Verify the per-theme contact and fracture banks and playback fallback.

const AudioController = preload("res://stone_audio.gd")
const THEMES := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const PIECES := ["p", "n", "b", "r", "q"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("PIECE SOUND: " + label)

func _run() -> void:
	var hashes := {}
	for theme: String in THEMES:
		var sounds = load("res://%s_sounds.tres" % theme)
		var pack = load("res://%s_presentation.tres" % theme)
		_check(pack != null and pack.sounds == sounds, theme + " presentation sound set")
		_check(sounds != null and sounds.piece_bank != null, theme + " bank")
		if sounds == null or sounds.piece_bank == null:
			continue
		var audio = AudioController.new()
		audio.persistent_settings = false
		audio.sound_set = sounds
		root.add_child(audio)
		var events: Array = []
		audio.effect_started.connect(func(clip: String, strength: float, pitch: float) -> void:
			events.append([clip, strength, pitch]))
		for event: String in ["kontakt", "splitter"]:
			for piece: String in PIECES:
				var key := event + "_" + piece
				var stream: AudioStreamWAV = sounds.piece_bank.clips.get(key) as AudioStreamWAV
				_check(stream != null, theme + " " + key + " stream")
				if stream == null:
					continue
				_check(stream.get_length() >= 0.119 and stream.get_length() <= 0.901, theme + " " + key + " duration")
				var data_hash := hash(stream.data)
				_check(not hashes.has(data_hash), theme + " " + key + " unique audio")
				hashes[data_hash] = true
				audio.play_piece_effect(event, piece.to_upper(), 0.6, 0.9)
				_check(not events.is_empty() and events.back() == [key, 0.6, 0.9], theme + " " + key + " selected")
				_check(is_equal_approx(audio.effects[key].volume_db, linear_to_db(0.72 * 0.6)), theme + " " + key + " gain")
		audio.play_piece_effect("kontakt", "?", 0.5)
		_check(events.back()[0] == "kontakt", theme + " fallback")
		var count := events.size()
		audio.set_levels(0.0, 0.0)
		audio.play_piece_effect("splitter", "Q")
		_check(events.size() == count, theme + " mute")
		for player: AudioStreamPlayer in audio.effects.values():
			_check(not player.playing, theme + " muted player stopped")
		audio.stop_playback()
		audio.queue_free()
		await process_frame
	# Older or custom sound sets without a bank retain the generic sounds.
	var legacy = load("res://stone_sounds.tres").duplicate()
	legacy.piece_bank = null
	var fallback = AudioController.new()
	fallback.persistent_settings = false
	fallback.sound_set = legacy
	root.add_child(fallback)
	var fallback_events: Array = []
	fallback.effect_started.connect(func(clip: String, _strength: float, _pitch: float) -> void:
		fallback_events.append(clip))
	fallback.play_piece_effect("splitter", "N")
	_check(fallback_events == ["splitter"], "missing bank fallback")
	fallback.stop_playback()
	fallback.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("PIECE SOUND TEST failures=", failures, " unique streams=", hashes.size())
	quit(0 if failures == 0 else 1)
