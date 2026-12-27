extends SceneTree
## Headless checks of authored motion, localized lighting and prepared Foley.
## Run with the Godot console and --headless --audio-driver Dummy.

const Direction := preload("res://cinematics/shot_choreography.gd")
const Lighting := preload("res://cinematics/film_hero_lighting.gd")
const Foley := preload("res://cinematics/film_foley.gd")
const Score := preload("res://cinematics/film_audio.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const World := preload("res://cinematics/world_base.gd")
const Roles := ["P", "N", "B", "R", "Q", "K"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 24:
			push_error("ART-040 " + label)

func _run() -> void:
	var cases := 0
	var samples := 0
	var light := Lighting.new()
	root.add_child(light)
	for skin: String in Score.SKINS:
		var base: Array = Foley.prepare(skin)
		check(base.size() == 5, skin + " base voices")
		for event: String in Score.CONTACT:
			var label := skin + "/" + event
			var contact := World.contact_beat(event, skin)
			var signatures := {}
			for role: String in Roles:
				var previous_body := Vector3.ZERO
				var previous_turn := Vector3.ZERO
				var signature := ""
				for i in range(161):
					var p := float(i) / 160.0
					var pose := Direction.pose(skin, event, p, contact, role)
					var body: Vector3 = pose.body
					var turn: Vector3 = pose.turn
					var camera: Vector3 = pose.camera
					check(body.is_finite() and turn.is_finite() and camera.is_finite(),
						label + "/" + role + " finite")
					check(body.length() < 0.80 and turn.length() < 1.25,
						label + "/" + role + " bounds")
					if i > 0:
						check(body.distance_to(previous_body) < 0.24 and turn.distance_to(previous_turn) < 0.34,
							label + "/" + role + " continuity")
					if i in [51, 65, 77, 95]:
						signature += str(body) + str(turn)
					if i == 0 or i == 160:
						check(body.is_zero_approx() and turn.is_zero_approx(), label + " original pose")
					previous_body = body
					previous_turn = turn
					samples += 1
				check(not signatures.has(signature), label + "/" + role + " distinct movement")
				signatures[signature] = true
			light.configure(skin, false, event)
			check(light.get_child_count() == 0, label + " disabled light")
			light.configure(skin, true, event)
			var fill := light.get_child(0) as SpotLight3D
			check(fill != null and not fill.shadow_enabled, label + " shadowless fill")
			var source := Vector3(-1.5, 0.1, 0.0)
			var target := Vector3(1.5, 0.1, 0.0)
			light.sample(0.32, source, target, contact)
			var before := fill.light_energy
			light.sample(contact, source, target, contact)
			var peak := fill.light_energy
			var transform := fill.transform
			var color := fill.light_color
			check(peak > before and peak < 8.0, label + " contact lighting")
			light.sample(1.0, source, target, contact)
			check(is_zero_approx(fill.light_energy), label + " lighting return")
			light.sample(contact, source, target, contact)
			check(fill.transform.is_equal_approx(transform) and fill.light_color.is_equal_approx(color)
				and is_equal_approx(fill.light_energy, peak), label + " lighting seek")
			var path := Manifest.foley_accent_path(skin, event)
			check(not path.is_empty() and ResourceLoader.exists(path), label + " accent path")
			var accent := load(path) as AudioStream
			check(accent != null and accent.get_length() > 0.4, label + " accent stream")
			var player := Foley.new()
			root.add_child(player)
			check(player.configure(skin, event, Score.duration_for(event), 0.8, base, "N"),
				label + " legacy five streams")
			var legacy: Array = player.get("_cues")
			check(not legacy.any(func(cue: Array) -> bool: return int(cue[1]) == 5),
				label + " legacy has no accent")
			var prepared := base.duplicate()
			prepared.append(accent)
			check(player.configure(skin, event, Score.duration_for(event), 0.8, prepared, "Q"),
				label + " prepared accent")
			var cues: Array = player.get("_cues")
			var voices: Array = player.get("_voices")
			var anchors := 0
			var previous := -1
			for i in range(cues.size()):
				var cue: Array = cues[i]
				check(int(cue[0]) >= previous, label + " sorted cues")
				previous = int(cue[0])
				check((voices[i] as AudioStreamPlayer2D).stream != null, label + " stream present")
				if int(cue[1]) in [3, 5]:
					check(is_equal_approx(float(cue[0]) * 0.001, float(Score.CONTACT[event])),
						label + " synchronized contact")
					anchors += 1
			check(anchors == 2, label + " exactly two contact voices")
			player.set_level(0.0)
			for voice: AudioStreamPlayer2D in voices:
				check(voice.volume_db <= -79.0, label + " muted")
			player.sample(1.0, Vector2.ZERO, Vector2.ONE)
			for voice: AudioStreamPlayer2D in voices:
				check(not voice.playing, label + " skip cleanup")
			player.free()
			cases += 1
	light.free()
	print("ART-040 regie/audio cases=", cases, " motion_samples=", samples, " failures=", failures)
	quit(1 if failures or cases != 50 else 0)
