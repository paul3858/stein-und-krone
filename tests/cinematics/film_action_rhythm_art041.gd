extends SceneTree
## Contact timing, reflected light and Foley headroom for every world.

const Direction := preload("res://cinematics/shot_choreography.gd")
const Lighting := preload("res://cinematics/film_hero_lighting.gd")
const Foley := preload("res://cinematics/film_foley.gd")
const Score := preload("res://cinematics/film_audio.gd")
const World := preload("res://cinematics/world_base.gd")

var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("ART-041 " + label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var lighting := Lighting.new()
	root.add_child(lighting)
	var samples := 0
	var moved := 0
	var protected := 0
	for skin: String in Foley.SKINS:
		var streams: Array = Foley.prepare(skin)
		for event: String in Foley.EVENTS:
			var label := skin + "/" + event
			var contact := World.contact_beat(event, skin)
			var wind := 0.42
			var last := wind
			for i in range(1, 201):
				var p := lerpf(wind, contact, float(i) / 200.0)
				var q := Direction.strike_time(p, wind, contact, skin, event)
				check(q > last and q <= contact + 0.00001, label + " monotonic")
				check(q <= p + 0.00001, label + " delayed release")
				last = q
				samples += 1
			check(is_equal_approx(last, contact), label + " contact retained")
			check(is_equal_approx(Direction.strike_time(0.9, wind, contact, skin, event), 0.9),
				label + " return unchanged")
			lighting.configure(skin, true, event)
			var fill := lighting.get_child(0) as SpotLight3D
			lighting.sample(contact, Vector3.ZERO, Vector3.RIGHT, contact)
			var hit_energy := fill.light_energy
			check(hit_energy > 0.0 and hit_energy < 8.0, label + " hit light")
			for i in range(101):
				lighting.sample(float(i) / 100.0, Vector3.ZERO, Vector3.RIGHT, contact)
				check(fill.light_energy >= 0.0 and fill.light_energy < 8.0, label + " light bounds")
			lighting.sample(1.0, Vector3.ZERO, Vector3.RIGHT, contact)
			check(is_zero_approx(fill.light_energy), label + " light ends")
			var score_contact: float = Score.CONTACT[event]
			var seconds: float = Score.duration_for(event)
			for cue: Array in Foley.cues_for(skin, event):
				var stream := streams[int(cue[1])] as AudioStream
				var gain := Foley.movement_gain(skin, event, cue, stream, seconds, score_contact)
				check(gain >= 0.72 and gain <= 1.0, label + " gain bounds")
				if int(cue[1]) == 3:
					check(is_equal_approx(gain, 1.0), label + " impact protected")
					protected += 1
				elif gain < 0.999:
					moved += 1
			var long_stream := AudioStreamWAV.new()
			long_stream.format = AudioStreamWAV.FORMAT_16_BITS
			long_stream.mix_rate = 22050
			var data := PackedByteArray()
			data.resize(22050 * 2)
			long_stream.data = data
			var near_cue := [int((score_contact - 0.02) * 1000.0), 1, 0.5, 0.7, 0]
			check(Foley.movement_gain(skin, event, near_cue, long_stream, seconds, score_contact) < 1.0,
				label + " overlap attenuates")
			var hit_cue := [int(score_contact * 1000.0), 5, 1.0, 0.7, 0]
			check(is_equal_approx(Foley.movement_gain(skin, event, hit_cue, long_stream, seconds, score_contact), 1.0),
				label + " accent protected")
	lighting.free()
	print("ART-041 rhythm samples=", samples, " attenuated=", moved,
		" contacts=", protected, " failures=", failures)
	quit(1 if failures or moved == 0 else 0)
