extends SceneTree
## Unabhängige Stichprobe der filmischen Regie, Lichtoptionen und Klangpegel.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const Shots := preload("res://cinematics/shot_choreography.gd")
const Lighting := preload("res://cinematics/film_hero_lighting.gd")
const Response := preload("res://cinematics/film_physical_events.gd")
const Score := preload("res://cinematics/film_audio.gd")
const Foley := preload("res://cinematics/film_foley.gd")
const World := preload("res://cinematics/world_base.gd")

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("QA-040 " + label)

func same_pose(a: Dictionary, b: Dictionary) -> bool:
	for key: String in ["body", "turn", "camera"]:
		if not Vector3(a[key]).is_equal_approx(Vector3(b[key])):
			return false
	return is_equal_approx(float(a.light), float(b.light))

func _run() -> void:
	var source := Vector3(-1.5, 0.04, 0.0)
	var target := Vector3(1.5, 0.04, 0.0)
	var lighting := Lighting.new()
	var response := Response.new()
	root.add_child(lighting)
	root.add_child(response)
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		for event: String in Manifest.EVENTS:
			var label := skin + "/" + event
			var contact: float = Score.CONTACT[event]
			var scene_contact := World.contact_beat(event, skin)
			check(is_equal_approx(World.audio_contact_beat(event), contact), label + " audio anchor")
			check(is_equal_approx(World.tempo_progress(contact, event, skin), scene_contact), label + " mapped contact")
			var last := -1.0
			for tick in range(1001):
				var mapped := World.tempo_progress(float(tick) / 1000.0, event, skin)
				check(is_finite(mapped) and mapped >= last - 0.000001 and mapped >= 0.0 and mapped <= 1.0,
					label + " monotone clock")
				last = mapped
			check(is_equal_approx(World.tempo_progress(0.0, event, skin), 0.0)
				and is_equal_approx(last, 1.0), label + " clock endpoints")
			var opening := Shots.pose(skin, event, 0.0, contact)
			var impact := Shots.pose(skin, event, contact, contact)
			var ending := Shots.pose(skin, event, 1.0, contact)
			for key: String in ["body", "turn", "camera"]:
				check(Vector3(opening[key]).length() < 0.001 and Vector3(ending[key]).length() < 0.001,
					label + " neutral " + key)
			check(not Vector3(impact.body).is_zero_approx(), label + " readable contact")
			var role_poses: Array[Dictionary] = []
			for role: String in Manifest.ROLES:
				var role_pose := Shots.pose(skin, event, 0.47, contact, role)
				for prior: Dictionary in role_poses:
					check(not same_pose(prior, role_pose), label + " distinct role " + role)
				role_poses.append(role_pose)
			var previous: Dictionary = Shots.pose(skin, event, 0.37, contact)
			for i in range(101):
				var p := float(i) / 100.0
				var pose := Shots.pose(skin, event, p, contact)
				for key: String in ["body", "turn", "camera"]:
					check(Vector3(pose[key]).is_finite(), label + " finite " + key)
				check(is_finite(float(pose.light)), label + " finite light")
			check(same_pose(previous, Shots.pose(skin, event, 0.37, contact)), label + " seek")

			lighting.configure(skin, false)
			lighting.sample(contact, source, target, contact)
			check(lighting.get_child_count() == 0, label + " disabled fill")
			lighting.configure(skin, true, event)
			var light := lighting.get_child(0) as SpotLight3D
			check(light != null and not light.shadow_enabled, label + " fill setup")
			if light != null:
				lighting.sample(contact, source, target, contact)
				var at_hit := light.transform
				var energy := light.light_energy
				check(energy > 0.0 and energy < 20.0, label + " fill level")
				lighting.sample(1.0, source, target, contact)
				check(is_zero_approx(light.light_energy), label + " fill fade")
				lighting.sample(contact, source, target, contact)
				check(light.transform.is_equal_approx(at_hit) and is_equal_approx(light.light_energy, energy),
					label + " fill seek")

			response.configure(skin, event, false)
			response.sample(contact, source, target, contact)
			var mesh := response.get_node_or_null("MaterialResponse") as MeshInstance3D
			check(mesh != null and mesh.material_override is ShaderMaterial, label + " physical material")
			if mesh != null and mesh.material_override is ShaderMaterial:
				var material := mesh.material_override as ShaderMaterial
				check(is_zero_approx(float(material.get_shader_parameter("light_gain"))), label + " no emission")
				var roughness := float(material.get_shader_parameter("roughness"))
				var metalness := float(material.get_shader_parameter("metalness"))
				check(roughness >= 0.0 and roughness <= 1.0 and metalness >= 0.0 and metalness <= 1.0,
					label + " physical parameters")
			response.configure(skin, event, true)
			response.sample(contact, source, target, contact)
			mesh = response.get_node_or_null("MaterialResponse") as MeshInstance3D
			if mesh != null and mesh.material_override is ShaderMaterial:
				var lit := mesh.material_override as ShaderMaterial
				var gain := float(lit.get_shader_parameter("light_gain"))
				check(is_finite(gain) and gain >= 0.0 and gain <= 2.0, label + " emission bounds")
			else:
				check(false, label + " lit material")

			var player := Foley.new()
			root.add_child(player)
			var configured := player.configure(skin, event, Score.duration_for(event), 1.0)
			check(configured, label + " foley configure")
			if configured:
				var voices: Array = player.get("_voices")
				var cues: Array = Foley.cues_for(skin, event)
				var runtime_cues: Array = player.get("_cues")
				check(voices.size() == cues.size() + 1 and voices.size() == runtime_cues.size(), label + " foley voices")
				var hits := 0
				var accent: AudioStreamPlayer2D
				for i in range(voices.size()):
					var voice := voices[i] as AudioStreamPlayer2D
					check(voice != null and voice.volume_db <= 0.0, label + " foley headroom")
					if int(runtime_cues[i][1]) == 5:
						accent = voice
						check(absf(float(runtime_cues[i][0]) * 0.001 - contact) < 0.002, label + " accent anchor")
					if int(runtime_cues[i][1]) == 3 and absf(float(runtime_cues[i][0]) * 0.001 - contact) < 0.002:
						hits += 1
				check(hits == 1, label + " aligned contact cue")
				check(accent != null and accent.stream != null, label + " accent available")
				player.sample(contact + 0.001, Vector2.ZERO, Vector2(100, 0))
				check(accent != null and accent.playing, label + " accent plays at contact")
				# AudioServer needs a mix cycle after play() before pausing.
				if cases == 0:
					await create_timer(0.08).timeout
				player.set_paused(true)
				check(bool(player.get("_paused")), label + " pause requested")
				if cases == 0:
					await create_timer(0.08).timeout
					check(accent != null and accent.stream_paused, label + " accent paused after mixer update")
					if accent != null:
						var cursor := accent.get_playback_position()
						await create_timer(0.12).timeout
						check(absf(accent.get_playback_position() - cursor) < 0.035, label + " accent frozen")
				player.set_paused(false)
				player.set_level(0.0)
				for voice: AudioStreamPlayer2D in voices:
					check(voice.volume_db <= -79.0, label + " foley mute")
				player.sample(0.0, Vector2.ZERO, Vector2(100, 0))
				check(accent == null or not accent.playing, label + " backward seek stops accent")
				player.sample(1.0, Vector2.ZERO, Vector2(100, 0))
				for voice: AudioStreamPlayer2D in voices:
					check(not voice.playing, label + " skip stops voice")
			player.free()
			cases += 1
	lighting.free()
	response.free()
	print("QA-040 film cases=", cases, " failures=", failures)
	quit(1 if failures or cases != 50 else 0)
