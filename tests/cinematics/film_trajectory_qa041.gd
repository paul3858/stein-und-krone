extends SceneTree

const Shots := preload("res://cinematics/shot_choreography.gd")
const World := preload("res://cinematics/world_base.gd")
const Lighting := preload("res://cinematics/film_hero_lighting.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
var failures := 0
var tracks := 0
var sample_count := 0
var minimum_speed := INF

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures < 12:
			push_error("QA-041 " + label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var lighting := Lighting.new()
	root.add_child(lighting)
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		for event: String in Manifest.EVENTS:
			var contact := World.contact_beat(event, skin)
			var label := skin + "/" + event
			var ei := Manifest.EVENTS.find(event)
			var at_contact := Vector3.ZERO
			for role: String in Manifest.ROLES:
				var timing: Vector4 = Shots.PHRASING[skin][ei]
				var role_motion: Vector4 = Shots.ROLE_DYNAMICS[role]
				var wind := timing.x + role_motion.x
				var previous := wind
				for i in range(1, 201):
					var p := lerpf(wind, contact, float(i) / 200.0)
					var mapped := Shots.strike_time(p, wind, contact, skin, event)
					var speed := (mapped - previous) / ((contact - wind) / 200.0)
					minimum_speed = minf(minimum_speed, speed)
					check(speed > 0.0 and mapped <= p + 0.00001, label + "/" + role + " clock")
					previous = mapped
					var pose := Shots.pose(skin, event, p, contact, role)
					check(Vector3(pose.body).is_finite() and Vector3(pose.turn).is_finite() and
						Vector3(pose.camera).is_finite() and is_finite(float(pose.light)), label + " finite")
					sample_count += 1
				var hit: Vector3 = Shots.pose(skin, event, contact, contact, role).body
				if role == Manifest.ROLES[0]:
					at_contact = hit
				else:
					check(hit.is_equal_approx(at_contact), label + " contact preserved " + role)
				tracks += 1
			lighting.configure(skin, true, event)
			var fill := lighting.get_child(0) as SpotLight3D
			for pair: Array in [[Vector3.ZERO, Vector3.ZERO], [Vector3.LEFT, Vector3.RIGHT],
				[Vector3.FORWARD, Vector3.BACK], [Vector3(1, 2, 1), Vector3(-3, 0, 4)]]:
				for p: float in [0.0, 0.23, 0.42, contact, 0.76, 0.92, 1.0]:
					lighting.sample(p, pair[0], pair[1], contact)
					var t := fill.transform
					check(t.is_finite() and absf(t.basis.determinant() - 1.0) < 0.001 and
						is_finite(fill.light_energy), label + " light transform")
					lighting.sample(0.1, pair[0], pair[1], contact)
					lighting.sample(p, pair[0], pair[1], contact)
					check(t.is_equal_approx(fill.transform), label + " light seek")
			lighting.configure(skin, false, event)
			check(lighting.get_child_count() == 0, label + " disabled light")
	lighting.free()
	print("QA-041 trajectory tracks=", tracks, " samples=", sample_count, " min_speed=", minimum_speed, " failures=", failures)
	quit(1 if failures or tracks != 300 else 0)
