extends RefCounted
## Each film has a locally synthesized, time-aligned stereo score.

const DURATIONS := {
	"castle": 12.0, "promotion": 15.0, "capture_rook": 13.0,
	"capture_queen": 16.0, "mate": 19.0,
}
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
## These anchors match the contact positions in the stereo scores.
const CONTACT := {"castle": 0.55, "promotion": 0.58, "capture_rook": 0.54,
	"capture_queen": 0.61, "mate": 0.65}

static func duration_for(event: String) -> float:
	return float(DURATIONS.get(event, 12.0))

static func start(parent: Node, skin_id: String, event: String, seconds: float,
		effects_level: float, prepared_stream: AudioStream = null) -> AudioStreamPlayer:
	if not SKINS.has(skin_id) or not DURATIONS.has(event):
		return null
	var path := "res://audio/films/%s_%s.wav" % [skin_id, event]
	if not ResourceLoader.exists(path):
		return null
	var stream := prepared_stream
	if stream == null:
		stream = load(path) as AudioStream
	if stream == null:
		return null
	var player := AudioStreamPlayer.new()
	player.stream = stream
	# The scene may be shortened for a minor capture or retimed by the player.
	if seconds > 0.0 and stream.get_length() > 0.0:
		player.pitch_scale = clampf(stream.get_length() / seconds, 0.4, 3.0)
	parent.add_child(player)
	set_level(player, effects_level)
	player.play()
	return player

## Correct a large discontinuity after a delayed frame or explicit seek. Small
## mixer-clock differences are left alone to avoid audible restarts.
static func sync(player: AudioStreamPlayer, progress: float) -> void:
	if not is_instance_valid(player) or not player.playing or player.stream == null:
		return
	var length := player.stream.get_length()
	if length <= 0.0 or player.stream_paused:
		return
	var target := clampf(progress, 0.0, 0.999) * length
	var current := player.get_playback_position() + AudioServer.get_time_since_last_mix() * player.pitch_scale
	if absf(target - current) > 0.30:
		player.seek(target)

static func set_level(player: AudioStreamPlayer, level: float) -> void:
	if not is_instance_valid(player):
		return
	var volume := clampf(level, 0.0, 1.0) * 0.88
	player.volume_db = linear_to_db(maxf(volume, 0.0001))

## The score remains complete without this optional positional material layer.
static func create_spatial(parent: Node, skin_id: String, event: String, seconds: float,
		level: float, prepared_stream: AudioStream = null) -> AudioStreamPlayer2D:
	if not SKINS.has(skin_id) or not CONTACT.has(event):
		return null
	var stream := prepared_stream
	if stream == null:
		var path := "res://audio/film_hits/%s_%s.wav" % [skin_id, event]
		if not ResourceLoader.exists(path):
			return null
		stream = load(path) as AudioStream
	if stream == null:
		return null
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	# Keep distance attenuation negligible. The camera projection controls pan.
	player.max_distance = 1000000.0
	player.panning_strength = 0.75
	if seconds > 0.0:
		player.pitch_scale = clampf(duration_for(event) / seconds, 0.4, 3.0)
	parent.add_child(player)
	set_spatial_level(player, level)
	return player

static func set_spatial_level(player: AudioStreamPlayer2D, level: float) -> void:
	if is_instance_valid(player):
		player.volume_db = linear_to_db(maxf(clampf(level, 0.0, 1.0) * 0.88, 0.0001))

## Projected screen position follows the film camera. A seek into the cue starts
## at the corresponding sample, and seeking before it stops the cue.
static func sample_spatial(player: AudioStreamPlayer2D, event: String, progress: float,
		previous: float, screen_position: Vector2) -> void:
	if not is_instance_valid(player) or player.stream == null or not CONTACT.has(event):
		return
	player.position = screen_position
	var anchor: float = CONTACT[event]
	var elapsed := (progress - anchor) * duration_for(event)
	if elapsed < 0.0 or elapsed >= player.stream.get_length():
		if player.playing:
			player.stop()
		return
	var jump := previous < anchor or progress < previous or (progress - previous) * duration_for(event) > 0.30
	if jump:
		player.play(elapsed)
