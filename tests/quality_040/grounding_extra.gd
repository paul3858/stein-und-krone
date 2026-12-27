extends SceneTree
## Independent checks for the compensation of the Jade and Aurora guardians.

const Choreo := preload("res://cinematics/shot_choreography.gd")
const Base := preload("res://cinematics/world_base.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]

class JadeProbe extends "res://cinematics/world_jade.gd":
	var checks := 0
	var max_error := 0.0
	func _pose(a: Dictionary, pos: Vector3, amount: float, twist: float, unfold: float) -> void:
		super._pose(a, pos, amount, twist, unfold)
		var actor: Node3D = a.root
		var opening := phase(film, 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
		var weight := 1.0 - smoothstep(0.06, 0.80, opening)
		var authored_y := lerpf(pos.y - 0.22, -0.105 + maxf(0.0, pos.y - 0.85), weight)
		for identity in _identities:
			if identity.get_parent() == actor:
				var actual_y: float = actor.position.y + identity.guardian.position.y * actor.scale.y
				max_error = maxf(max_error, absf(actual_y - authored_y))
				checks += 1
				break

class AuroraProbe extends "res://cinematics/world_aurora.gd":
	var checks := 0
	var max_error := 0.0
	func _pose(a: Dictionary, pos: Vector3, amount: float, spin: float, spread: float) -> void:
		super._pose(a, pos, amount, spin, spread)
		var actor: Node3D = a.root
		var opening := phase(film, 0.22, 0.43) * (1.0 - phase(film, 0.73, 0.90))
		var weight := 1.0 - smoothstep(0.06, 0.80, opening)
		var authored_y := lerpf(pos.y - 0.35, _height(pos.x, pos.z) + 0.015 + maxf(0.0, pos.y - 0.60), weight)
		for identity in _identities:
			if identity.get_parent() == actor:
				var actual_y: float = actor.position.y + identity.guardian.position.y * actor.scale.y
				max_error = maxf(max_error, absf(actual_y - authored_y))
				checks += 1
				break

var failures := 0
var seek_checks := 0
var gate_checks := 0
var compensation_checks := 0
var maximum_error := 0.0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 12:
			push_error("QA-040 grounding " + label)

func snapshot(world) -> Array:
	var result := []
	for identity in world._identities:
		result.append([identity.get_parent().global_transform, identity.guardian.global_transform,
			identity.normal_anchor.global_transform, identity.visible])
	return result

func _run() -> void:
	var cases := 0
	for skin: String in ["jade", "aurora"]:
		for event: String in EVENTS:
			for white: bool in [true, false]:
				for role: String in ["N", "Q"]:
					var world = JadeProbe.new() if skin == "jade" else AuroraProbe.new()
					root.add_child(world)
					world.configure({"skin_id": skin, "event": event, "attacker": role, "victim": "R",
						"promotion": "Q", "white": white, "intense_lights": false})
					var samples := [0.0, 0.12, 0.22, 0.28, 0.34, 0.40, 0.43, 0.46, 0.52, 0.60,
						0.68, 0.72, 0.76, 0.80, 0.86, 0.90, 0.95, 1.0]
					var forward := []
					for p: float in samples:
						world.sample(p)
						forward.append(snapshot(world))
						var scene_p: float = Base.tempo_progress(p, event, skin)
						if scene_p <= 0.405 or scene_p >= 0.76:
							var pose: Dictionary = Choreo.pose(skin, event, scene_p, Base.contact_beat(event, skin), role)
							check(pose.body.length() < 0.00001 and absf(pose.turn.x) < 0.00001 and absf(pose.turn.z) < 0.00001,
								"offset gate %s/%s/%s %.3f" % [skin, event, role, p])
							gate_checks += 1
					for i in range(samples.size() - 1, -1, -1):
						world.sample(samples[i])
						var backward := snapshot(world)
						for j in range(backward.size()):
							for k in range(3):
								check(backward[j][k].is_equal_approx(forward[i][j][k]),
									"seek %s/%s/%s %.3f actor=%d transform=%d" % [skin, event, role, samples[i], j, k])
							seek_checks += 1
					compensation_checks += world.checks
					maximum_error = maxf(maximum_error, world.max_error)
					check(world.max_error < 0.00002, "guardian trajectory %s/%s/%s error=%f" % [skin, event, role, world.max_error])
					world.free()
					cases += 1
	print("QA-040 extra grounding cases=", cases, " compensation=", compensation_checks,
		" gates=", gate_checks, " seek_actors=", seek_checks, " max_error=", maximum_error, " failures=", failures)
	quit(1 if failures or cases != 40 or compensation_checks < 1000 or seek_checks < 1000 else 0)
