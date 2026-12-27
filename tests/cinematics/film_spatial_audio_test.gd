extends SceneTree
## Tests contact stems, timing and screen-space panning without listening.

const FilmAudio := preload("res://cinematics/film_audio.gd")
const WorldBase := preload("res://cinematics/world_base.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("IMPACT-034 spatial audio " + label)

func _run() -> void:
	var hashes := {}
	for skin: String in FilmAudio.SKINS:
		for event: String in FilmAudio.CONTACT:
			var path := "res://audio/film_hits/%s_%s.wav" % [skin, event]
			var file := FileAccess.open(path, FileAccess.READ)
			_check(file != null, path + " exists")
			if file == null:
				continue
			var header := file.get_buffer(44)
			_check(header.size() == 44, path + " header")
			if header.size() != 44:
				continue
			_check(header.slice(0, 4).get_string_from_ascii() == "RIFF"
				and header.decode_u16(22) == 1 and header.decode_u16(34) == 16,
				path + " mono PCM")
			var rate := int(header.decode_u32(24))
			_check(rate > 0 and file.get_length() == 44 + int(round(1.2 * rate)) * 2,
				path + " duration")
			var pcm := file.get_buffer(file.get_length() - 44)
			file.close()
			_check_mix(skin, event, rate, pcm)
			var hash := FileAccess.get_sha256(path)
			_check(not hash.is_empty() and not hashes.has(hash), path + " unique")
			hashes[hash] = true
			_check(is_equal_approx(float(FilmAudio.CONTACT[event]), WorldBase.audio_contact_beat(event)),
				event + " contact anchor")
			_check(load(path) is AudioStream, path + " import")
	var parent := Node2D.new()
	root.add_child(parent)
	var player := FilmAudio.create_spatial(parent, "clockwork", "capture_queen", 16.0, 1.0)
	_check(is_instance_valid(player), "create")
	if is_instance_valid(player):
		var anchor: float = FilmAudio.CONTACT["capture_queen"]
		FilmAudio.sample_spatial(player, "capture_queen", anchor - 0.01, 0.0, Vector2(30, 70))
		_check(not player.playing, "silent before contact")
		FilmAudio.sample_spatial(player, "capture_queen", anchor + 0.001, anchor - 0.01, Vector2(90, 70))
		_check(player.playing and player.position == Vector2(90, 70), "contact and projection")
		FilmAudio.sample_spatial(player, "capture_queen", anchor - 0.01, anchor + 0.001, Vector2(20, 70))
		_check(not player.playing, "seek before contact stops cue")
		FilmAudio.sample_spatial(player, "capture_queen", anchor + 0.02, anchor - 0.01, Vector2(50, 70))
		_check(player.playing, "seek into cue")
		FilmAudio.set_spatial_level(player, 0.0)
		_check(player.volume_db <= -79.0, "mute")
		FilmAudio.sample_spatial(player, "capture_queen", anchor + 0.10, anchor + 0.02, Vector2.ZERO)
		_check(not player.playing, "cue end")
	parent.free()
	print("IMPACT-034 spatial audio files=", hashes.size(), " failures=", failures)
	quit(1 if failures or hashes.size() != 50 else 0)

## Check the cue against the stereo score at the loudest possible pan.
func _check_mix(skin: String, event: String, rate: int, pcm: PackedByteArray) -> void:
	var path := "res://audio/films/%s_%s.wav" % [skin, event]
	var score := FileAccess.open(path, FileAccess.READ)
	_check(score != null and rate > 0, path + " score")
	if score == null or rate <= 0:
		return
	var frame := roundi(float(FilmAudio.CONTACT[event]) * FilmAudio.duration_for(event) * rate)
	score.seek(44 + frame * 4)
	var stereo := score.get_buffer(int(pcm.size() / 2) * 4)
	score.close()
	_check(stereo.size() == int(pcm.size() / 2) * 4, path + " mix range")
	if stereo.size() != int(pcm.size() / 2) * 4:
		return
	var peak := 0
	var power := 0.0
	for i in range(int(pcm.size() / 2)):
		var cue := int(pcm.decode_s16(i * 2))
		var left := int(stereo.decode_s16(i * 4))
		var right := int(stereo.decode_s16(i * 4 + 2))
		peak = maxi(peak, maxi(absi(left + cue), absi(right + cue)))
		power += float(cue * cue)
	_check(peak < 32768, path + " no clipping at extreme pan")
	_check(power / maxf(1.0, float(pcm.size() / 2)) > 1.0, path + " audible cue")
