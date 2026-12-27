extends SceneTree
## Measures the generated PCM files directly, independently of Godot's audio
## import cache. Contact-window metrics are reported for listening review.

const Base := preload("res://cinematics/world_base.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const SECONDS := {"castle": 12.0, "promotion": 15.0, "capture_rook": 13.0, "capture_queen": 16.0, "mate": 19.0}
var failures := 0
var count := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-033 audio " + label)

func _run() -> void:
	var hashes := {}
	for event: String in EVENTS:
		var contact: float = Base.audio_contact_beat(event)
		for skin: String in SKINS:
			var path := "res://audio/films/%s_%s.wav" % [skin, event]
			var file := FileAccess.open(path, FileAccess.READ)
			_check(file != null, path + " exists")
			if file == null:
				continue
			var bytes := file.get_buffer(file.get_length())
			file.close()
			_check(bytes.size() > 44, path + " header length")
			if bytes.size() <= 44:
				continue
			_check(bytes.slice(0, 4).get_string_from_ascii() == "RIFF" and bytes.slice(8, 12).get_string_from_ascii() == "WAVE", path + " RIFF")
			_check(bytes.decode_u16(20) == 1 and bytes.decode_u16(22) == 2 and bytes.decode_u16(34) == 16, path + " PCM16 stereo")
			var rate := bytes.decode_u32(24)
			if rate <= 0:
				_check(false, path + " sample rate")
				continue
			var frames := (bytes.size() - 44) / 4
			_check(absf(float(frames) / rate - float(SECONDS[event])) < 0.02, path + " duration")
			var hash := FileAccess.get_sha256(path)
			_check(not hash.is_empty() and not hashes.has(hash), path + " unique")
			hashes[hash] = true
			var peak := 0.0
			var power := 0.0
			var stereo_delta := 0.0
			var before := 0.0
			var hit := 0.0
			var hit_samples := 0
			var before_samples := 0
			var samples := 0
			# Every eighth frame provides an inexpensive energy estimate.
			for frame in range(0, frames, 8):
				var l := float(bytes.decode_s16(44 + frame * 4)) / 32768.0
				var r := float(bytes.decode_s16(46 + frame * 4)) / 32768.0
				peak = maxf(peak, maxf(absf(l), absf(r)))
				var energy := (l * l + r * r) * 0.5
				power += energy
				stereo_delta += absf(l - r)
				samples += 1
				var t := float(frame) / float(frames)
				if t >= contact - 0.022 and t < contact - 0.008:
					before += energy
					before_samples += 1
				if t >= contact and t < contact + 0.014:
					hit += energy
					hit_samples += 1
			var rms := sqrt(power / maxf(1.0, samples))
			_check(peak < 0.97 and rms > 0.001, path + " safe audible level")
			_check(stereo_delta / maxf(1.0, samples) > 0.00001, path + " stereo")
			print("ACTION-033 ", skin, "/", event, " peak=", snappedf(peak, 0.001), " rms=", snappedf(rms, 0.001),
				" pre=", snappedf(sqrt(before / maxf(1.0, before_samples)), 0.001), " contact=", snappedf(sqrt(hit / maxf(1.0, hit_samples)), 0.001))
			count += 1
	print("ACTION-033 audio files=", count, " failures=", failures)
	quit(1 if failures or count != SKINS.size() * EVENTS.size() else 0)
