extends SceneTree
## Test cue alignment, positioning, pause, seek and cleanup on real players.
const Foley := preload("res://cinematics/film_foley.gd")
const Score := preload("res://cinematics/film_audio.gd")
const Worlds := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("CIN-039 Foley runtime " + label)

func _run() -> void:
	var cases := 0
	var start := Vector2(10, 30)
	var end := Vector2(110, 50)
	for skin: String in Worlds:
		var streams := Foley.prepare(skin)
		check(streams.size() == 5, skin + " prepared streams")
		for event: String in Events:
			var label := skin + "/" + event
			var cues := Foley.cues_for(skin, event)
			check(cues.size() >= 4, label + " phrases")
			var contact := float(Score.CONTACT[event])
			var contact_count := 0
			var previous := -1.0
			for cue: Array in cues:
				var p := float(cue[0]) * 0.001
				check(p >= previous and p >= 0.0 and p < 1.0, label + " ordered cues")
				check(int(cue[1]) >= 0 and int(cue[1]) < 5 and float(cue[2]) >= 0.0
					and float(cue[2]) <= 1.0, label + " cue bounds")
				if int(cue[1]) == 3 and absf(p - contact) < 0.002:
					contact_count += 1
				previous = p
			check(contact_count == 1, label + " contact cue")
			var player = Foley.new()
			root.add_child(player)
			var configured: bool = player.configure(skin, event, Score.duration_for(event), 0.8, streams)
			check(configured, label + " configure")
			if not configured:
				player.free()
				continue
			var voices: Array = player.get("_voices")
			check(voices.size() == cues.size(), label + " voices")
			player.sample(contact + 0.001, start, end)
			for i in range(voices.size()):
				var voice := voices[i] as AudioStreamPlayer2D
				check(voice.position.is_equal_approx(start.lerp(end, float(cues[i][2]))),
					label + " spatial cue " + str(i))
				if absf(float(cues[i][0]) * 0.001 - contact) < 0.002:
					check(voice.playing, label + " contact plays")
			var probe: AudioStreamPlayer2D
			if cases == 0:
				for i in range(cues.size()):
					if int(cues[i][1]) == 3:
						probe = voices[i] as AudioStreamPlayer2D
				probe.play(0.10)
				await create_timer(0.08).timeout
				check(probe.get_playback_position() >= 0.10, label + " probe started")
			player.set_paused(true)
			check(bool(player.get("_paused")), label + " pause state")
			if cases == 0:
				var initial := probe.get_playback_position()
				await create_timer(0.05).timeout
				initial = probe.get_playback_position()
				await create_timer(0.15).timeout
				var final := probe.get_playback_position()
				print("CIN-039 pause probe paused=", probe.stream_paused, " playing=", probe.playing,
					" position delta=", final - initial)
				check(probe.stream_paused, label + " mixer paused")
				check(absf(final - initial) < 0.035, label + " playback frozen")
			player.set_paused(false)
			player.set_level(0.0)
			for voice: AudioStreamPlayer2D in voices:
				check(voice.volume_db <= -79.0, label + " mute")
			player.sample(0.0, start, end)
			for i in range(voices.size()):
				if int(cues[i][0]) > 0:
					check(not (voices[i] as AudioStreamPlayer2D).playing, label + " backward seek")
			player.sample(1.0, start, end)
			for voice: AudioStreamPlayer2D in voices:
				check(not voice.playing, label + " skip stops")
			var first: WeakRef = weakref(voices[0])
			player.free()
			check(first.get_ref() == null, label + " released voices")
			cases += 1
	# AudioServer releases playback references on the next mix, after nodes free.
	await create_timer(0.35).timeout
	print("CIN-039 Foley runtime cases=", cases, " failures=", failures)
	quit(1 if failures or cases != 50 else 0)
