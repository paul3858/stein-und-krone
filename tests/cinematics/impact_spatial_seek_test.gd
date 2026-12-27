extends SceneTree
## Exercise the actual AudioStreamPlayer2D state across contact and seeks.
## Use --audio-driver Dummy for automated runs. Mixer timing varies by host.

const FilmAudio := preload("res://cinematics/film_audio.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("IMPACT-034 spatial seek " + label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var cases := 0
	for event: String in EVENTS:
		var player := FilmAudio.create_spatial(root, "clockwork", event,
			FilmAudio.duration_for(event), 0.5)
		_check(player != null and player.stream != null, event + " stream")
		if player == null:
			continue
		var anchor: float = FilmAudio.CONTACT[event]
		var seconds: float = FilmAudio.duration_for(event)
		var pos := Vector2(220, 180)
		FilmAudio.sample_spatial(player, event, anchor - 0.01, anchor - 0.02, pos)
		_check(not player.playing, event + " quiet before contact")
		FilmAudio.sample_spatial(player, event, anchor + 0.10 / seconds, anchor - 0.01, pos)
		_check(player.playing and player.position == pos, event + " start and position")
		await create_timer(0.10).timeout
		var first := player.get_playback_position()
		_check(first >= 0.035 and first <= 0.40, event + " starts at cue offset")
		# Normal small frame steps must not restart the currently playing cue.
		FilmAudio.sample_spatial(player, event, anchor + 0.12 / seconds,
			anchor + 0.10 / seconds, pos + Vector2(80, 0))
		_check(player.position == pos + Vector2(80, 0), event + " follows camera")
		_check(player.get_playback_position() >= first - 0.04, event + " no restart")
		FilmAudio.sample_spatial(player, event, anchor + 0.70 / seconds,
			anchor + 0.12 / seconds, pos)
		await create_timer(0.10).timeout
		var forward := player.get_playback_position()
		_check(forward >= 0.62 and forward <= 1.05, event + " forward seek")
		FilmAudio.sample_spatial(player, event, anchor + 0.22 / seconds,
			anchor + 0.70 / seconds, pos)
		await create_timer(0.10).timeout
		var backward := player.get_playback_position()
		_check(backward >= 0.15 and backward <= 0.55 and backward < forward,
			event + " backward seek")
		FilmAudio.sample_spatial(player, event, anchor - 0.01,
			anchor + 0.22 / seconds, pos)
		_check(not player.playing, event + " stop on rewind before contact")
		FilmAudio.sample_spatial(player, event, anchor + 1.30 / seconds,
			anchor - 0.01, pos)
		_check(not player.playing, event + " no playback after cue")
		player.stop()
		player.queue_free()
		cases += 1
	# Audio-server references are released on a later mix cycle.
	await create_timer(0.6).timeout
	print("IMPACT-034 spatial seek cases=", cases, " failures=", failures)
	quit(1 if failures or cases != EVENTS.size() else 0)
