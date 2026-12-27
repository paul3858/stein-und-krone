extends SceneTree
## Tests the Foley library, event anchors and transport without an audio device.

const Foley := preload("res://cinematics/film_foley.gd")
const Audio := preload("res://cinematics/film_audio.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-039 Foley " + label)

func _run() -> void:
	var hashes := {}
	var phrases := {}
	for skin: String in Foley.SKINS:
		var streams := Foley.prepare(skin)
		check(streams.size() == 5, skin + " prepare")
		for i in range(5):
			var path := "res://audio/film_foley/%s_%d.wav" % [skin, i]
			var file := FileAccess.open(path, FileAccess.READ)
			check(file != null, path + " source")
			if file == null:
				continue
			var header := file.get_buffer(44)
			check(header.size() == 44, path + " header")
			if header.size() != 44:
				continue
			check(header.slice(0, 4).get_string_from_ascii() == "RIFF"
				and header.decode_u16(22) == 1 and header.decode_u16(34) == 16,
				path + " mono PCM")
			var rate := int(header.decode_u32(24))
			check(rate == 24000 and file.get_length() > 44 + rate, path + " duration")
			var pcm := file.get_buffer(file.get_length() - 44)
			var peak := 0
			var power := 0.0
			for sample_index in range(0, pcm.size(), 2):
				var v := int(pcm.decode_s16(sample_index))
				peak = maxi(peak, absi(v))
				power += float(v * v)
			check(peak <= 20501 and peak >= 20490 and power / maxf(1.0, pcm.size() / 2.0) > 500.0,
				path + " normalized and audible")
			var hash := FileAccess.get_sha256(path)
			check(not hash.is_empty() and not hashes.has(hash), path + " unique")
			hashes[hash] = true
		for event: String in Foley.EVENTS:
			var cues := Foley.cues_for(skin, event)
			check(cues.size() >= 5 and cues.size() <= 9, skin + "/" + event + " budget")
			var last := -1
			var used := {}
			var hit := false
			for cue: Array in cues:
				check(cue.size() == 5, skin + "/" + event + " cue shape")
				if cue.size() != 5:
					continue
				var at := int(cue[0])
				var voice := int(cue[1])
				check(at > last and at > 0 and at < 1000 and voice >= 0 and voice < 5
					and float(cue[2]) >= 0.0 and float(cue[2]) <= 1.0
					and float(cue[3]) > 0.0 and float(cue[3]) <= 1.1
					and absf(float(cue[4])) <= 3.0, skin + "/" + event + " range")
				last = at
				used[voice] = true
				if voice == 3:
					hit = absi(at - roundi(float(Audio.CONTACT[event]) * 1000.0)) <= 1
			check(used.size() == 5 and hit, skin + "/" + event + " material and anchor")
			var key := str(cues)
			check(not phrases.has(key), skin + "/" + event + " unique phrase")
			phrases[key] = true
	var foley := Foley.new()
	root.add_child(foley)
	check(not foley.configure("unknown", "mate", 19.0, 1.0), "invalid world")
	check(foley.configure("clockwork", "capture_queen", 16.0, 0.8, Foley.prepare("clockwork")), "configure")
	foley.sample(0.0, Vector2(30, 50), Vector2(400, 50))
	check(not _playing(foley), "silent before cues")
	foley.sample(0.611, Vector2(30, 50), Vector2(400, 50))
	check(_playing(foley), "seek into contact")
	await create_timer(0.08).timeout
	foley.set_paused(true)
	await create_timer(0.20).timeout
	var paused_active := false
	for player: AudioStreamPlayer2D in foley.get_children():
		paused_active = paused_active or player.stream_paused
	check(paused_active, "active voice paused after mixer update")
	foley.sample(0.612, Vector2.ZERO, Vector2.ONE)
	foley.set_paused(false)
	foley.sample(0.612, Vector2.ZERO, Vector2.ONE)
	check(_playing(foley), "resume from film progress")
	foley.set_level(0.0)
	for player: AudioStreamPlayer2D in foley.get_children():
		check(player.volume_db <= -79.0, "mute")
	foley.sample(0.0, Vector2.ZERO, Vector2.ONE)
	check(not _playing(foley), "seek backwards stops cues")
	foley.sample(0.611, Vector2.ZERO, Vector2.ONE)
	foley.stop()
	check(not _playing(foley), "skip stops all voices")
	foley.free()
	await create_timer(0.35).timeout
	print("CIN-039 Foley samples=", hashes.size(), " phrases=", phrases.size(), " failures=", failures)
	quit(1 if failures != 0 or hashes.size() != 50 or phrases.size() != 50 else 0)

func _playing(foley: Node) -> bool:
	for player: AudioStreamPlayer2D in foley.get_children():
		if player.playing:
			return true
	return false
