extends SceneTree
## Resource and duration checks for the 50 film scores. Requires Godot import.

const Audio = preload("res://cinematics/film_audio.gd")
const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "mate", "capture_rook", "capture_queen"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CINEMATIC-028 audio " + label)

func _run() -> void:
	var hashes := {}
	var checked := 0
	var parent := Node.new()
	root.add_child(parent)
	for id: String in IDS:
		for event: String in EVENTS:
			var path := "res://audio/films/%s_%s.wav" % [id, event]
			_check(ResourceLoader.exists(path), path + " imported")
			if not ResourceLoader.exists(path):
				continue
			var stream := load(path) as AudioStream
			_check(stream != null, path + " stream")
			if stream == null:
				continue
			_check(absf(stream.get_length() - Audio.duration_for(event)) <= 0.1, path + " duration " + str(stream.get_length()))
			var hash := FileAccess.get_sha256(path)
			_check(not hash.is_empty() and not hashes.has(hash), path + " distinct score")
			hashes[hash] = true
			var player := Audio.start(parent, id, event, Audio.duration_for(event), 0.5)
			_check(player != null and player.stream != null, path + " playable")
			if player != null:
				Audio.set_level(player, 0.0)
				_check(player.volume_db < -70.0, path + " muted")
				player.stop()
				player.queue_free()
			checked += 1
		# The audio mixer releases playback references asynchronously.
		await create_timer(0.12).timeout
	parent.free()
	await create_timer(0.5).timeout
	print("CINEMATIC-028 audio streams=", checked, " distinct=", hashes.size(), " failures=", failures)
	quit(1 if failures or checked != IDS.size() * EVENTS.size() else 0)
