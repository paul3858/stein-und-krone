extends SceneTree
## Verifies locally generated accents and event-specific selection.

const Cues = preload("res://clockwork_cue_audio.gd")
var failures := 0

class AudioProbe extends RefCounted:
	var registered := {}
	var played := {}

	func register_effect(key: String, stream: AudioStream, _voices: int) -> void:
		registered[key] = stream

	func play_limited_effect(key: String, group: PackedStringArray, limit: int,
			strength: float, pitch: float) -> void:
		played = {"key": key, "group": group, "limit": limit, "strength": strength, "pitch": pitch}

func _initialize() -> void:
	var hashes := {}
	for key: String in Cues.BANK:
		var stream := Cues.BANK[key] as AudioStreamWAV
		if stream == null or stream.get_length() <= 0.0 or stream.data.is_empty():
			_fail("Leerer Klang " + key)
			continue
		var fingerprint := hash(stream.data)
		if hashes.has(fingerprint):
			_fail("Doppelter Klang " + key)
		hashes[fingerprint] = key
	for symbol: String in ["p", "n", "b", "r", "q", "k"]:
		if Cues.select_cue("strike", "capture", symbol.to_upper(), "q") != "strike_" + symbol:
			_fail("Angreiferklang " + symbol)
	for entry: Array in [
		["strike", "castle", "K", "", "castle_bolt"],
		["dismantle", "capture", "N", "r", "dismantle_rook"],
		["dismantle", "mate", "B", "Q", "dismantle_queen"],
		["crown", "mate", "Q", "", "mate_resolve"],
		["crown", "promotion", "P", "", "promotion_rise"],
		["unknown", "capture", "", "", "unknown"],
	]:
		if Cues.select_cue(entry[0], entry[1], entry[2], entry[3]) != entry[4]:
			_fail("Klangwahl " + str(entry))
	var probe := AudioProbe.new()
	Cues.install(probe)
	Cues.play(probe, "strike", 4.0, 0.1, "castle", "K", "")
	if (probe.registered.size() != Cues.BANK.size() or probe.played.get("key") != Cues.PREFIX + "castle_bolt"
			or probe.played.get("limit") != Cues.VOICES or probe.played.get("strength") != 1.0
			or not is_equal_approx(probe.played.get("pitch", 0.0), 0.7)):
		_fail("Wiedergabegrenzen")
	print("CLOCKWORK AUDIO clips=", hashes.size(), " failures=", failures)
	quit(1 if failures else 0)

func _fail(message: String) -> void:
	failures += 1
	push_error(message)
