extends Node

signal effect_started(clip: String, strength: float, pitch: float)

const DEFAULT_PATH := "user://ton.cfg"
const SoundSet = preload("res://sound_set.gd")

var settings_path := DEFAULT_PATH
var persistent_settings := true
var sound_set: SoundSet = preload("res://stone_sounds.tres")
var effects_level := 0.72
var ambience_level := 0.24
var effects: Dictionary[String, AudioStreamPlayer] = {}
var hall: AudioStreamPlayer
var ambience_requested := false
var cinematic_depth := 0.0
var save_delay: Timer
var hall_start: Timer
var settings_dirty := false
var stopping := false


func _ready() -> void:
	var settings := ConfigFile.new()
	if persistent_settings and settings.load(settings_path) == OK:
		effects_level = _read_level(settings, "effekte", effects_level)
		ambience_level = _read_level(settings, "atmosphaere", ambience_level)
	for clip: String in sound_set.clips:
		_add_effect(clip, sound_set.clips[clip])
	if sound_set.piece_bank != null:
		for clip: String in sound_set.piece_bank.clips:
			_add_effect(clip, sound_set.piece_bank.clips[clip])
	hall = AudioStreamPlayer.new()
	hall.stream = sound_set.ambience
	add_child(hall)
	hall_start = Timer.new()
	hall_start.one_shot = true
	hall_start.wait_time = 0.12
	hall_start.timeout.connect(hall.play.bind(0.0))
	add_child(hall_start)
	save_delay = Timer.new()
	save_delay.one_shot = true
	save_delay.process_mode = Node.PROCESS_MODE_ALWAYS
	save_delay.wait_time = 0.25
	save_delay.timeout.connect(store_levels)
	add_child(save_delay)

func _add_effect(clip: String, stream: AudioStream) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.max_polyphony = 2
	player.set_meta("strength", 1.0)
	add_child(player)
	effects[clip] = player

## Register an optional local sound once for this skin's audio lifetime.
func register_effect(clip: String, stream: AudioStream, polyphony := 2) -> void:
	if effects.has(clip) or stream == null:
		return
	_add_effect(clip, stream)
	effects[clip].max_polyphony = maxi(1, polyphony)

## Keep overlapping sounds from a named group within a shared voice budget.
func play_limited_effect(clip: String, group: PackedStringArray, limit: int,
		strength := 1.0, pitch := 1.0) -> void:
	if stopping or effects_level == 0.0 or not effects.has(clip):
		return
	var active: Array[AudioStreamPlayer] = []
	for key: String in group:
		if effects.has(key) and effects[key].playing:
			active.append(effects[key])
	active.sort_custom(func(a: AudioStreamPlayer, b: AudioStreamPlayer) -> bool:
		return int(a.get_meta("cue_started", 0)) < int(b.get_meta("cue_started", 0)))
	while active.size() >= maxi(limit, 1):
		active.pop_front().stop()
	effects[clip].set_meta("cue_started", Time.get_ticks_usec())
	play_effect(clip, strength, pitch)


func set_ambience_playing(value: bool) -> void:
	ambience_requested = value
	_update_hall()


func set_cinematic_depth(amount: float) -> void:
	cinematic_depth = amount
	hall.volume_db = _hall_gain()


func set_levels(new_effects: float, new_ambience: float) -> void:
	effects_level = clampf(new_effects, 0.0, 1.0)
	ambience_level = clampf(new_ambience, 0.0, 1.0)
	for player in effects.values():
		player.volume_db = _gain(effects_level * float(player.get_meta("strength")))
		if effects_level == 0.0:
			player.stop()
	_update_hall()
	if persistent_settings:
		settings_dirty = true
		save_delay.start()


func store_levels() -> void:
	if not settings_dirty:
		return
	var settings := ConfigFile.new()
	settings.set_value("ton", "effekte", effects_level)
	settings.set_value("ton", "atmosphaere", ambience_level)
	var temporary := "%s.%s.tmp" % [settings_path, OS.get_process_id()]
	if settings.save(temporary) != OK:
		return
	if DirAccess.rename_absolute(temporary, settings_path) == OK:
		settings_dirty = false
	else:
		DirAccess.remove_absolute(temporary)


func _exit_tree() -> void:
	stop_playback()
	store_levels()


func stop_playback() -> int:
	var playback := hall.get_stream_playback() if hall.has_stream_playback() else null
	var playback_id := playback.get_instance_id() if playback != null else 0
	stopping = true
	ambience_requested = false
	hall_start.stop()
	hall.stop()
	stop_effects()
	return playback_id


func stop_effects() -> void:
	for player in effects.values():
		player.stop()


func play_effect(clip: String, strength: float = 1.0, pitch: float = 1.0) -> void:
	if stopping or effects_level == 0.0 or not effects.has(clip):
		return
	var player := effects[clip]
	player.set_meta("strength", strength)
	player.volume_db = _gain(effects_level * strength)
	player.pitch_scale = pitch * randf_range(0.975, 1.025)
	player.play()
	effect_started.emit(clip, strength, pitch)

func play_piece_effect(clip: String, symbol: String, strength: float = 1.0, pitch: float = 1.0) -> void:
	var specific := "%s_%s" % [clip, symbol.to_lower()]
	play_effect(specific if effects.has(specific) else clip, strength, pitch)


func _update_hall() -> void:
	hall.volume_db = _hall_gain()
	if not stopping and ambience_requested and ambience_level > 0.0:
		if not hall.playing and hall_start.is_stopped():
			hall_start.start()
	else:
		hall_start.stop()
		if hall.playing:
			hall.stop()


func _gain(level: float) -> float:
	return linear_to_db(maxf(level, 0.0001))


func _hall_gain() -> float:
	return _gain(ambience_level * lerpf(1.0, 0.49, cinematic_depth))

func _read_level(settings: ConfigFile, key: String, fallback: float) -> float:
	var saved: Variant = settings.get_value("ton", key, fallback)
	return clampf(float(saved), 0.0, 1.0) if saved is float or saved is int else fallback
