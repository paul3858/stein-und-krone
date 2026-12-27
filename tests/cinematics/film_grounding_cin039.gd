extends SceneTree
## Originale müssen während der sichtbaren Faltung auf der Spielfläche stehen.
## Die freien Wächterbahnen werden anhand ihrer Kontakt- und Rückkehrbedingungen
## geprüft, damit andere Zeitkurven keine festen Höhen voraussetzen.

const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const SKINS := ["jade", "aurora"]
var failures := 0
var ground_checks := 0
var action_checks := 0
var seek_checks := 0
var max_gap := 0.0
var max_action_delta := 0.0
var contact_checks := 0

func _initialize() -> void:
	_run.call_deferred()

## Match the same diagonal interpolation used by the basin's terrain mesh.
func _ice_surface(world, x: float, z: float) -> float:
	var step := 1.35
	var x0 := floorf(x / step) * step
	var z0 := floorf(z / step) * step
	var u := (x - x0) / step
	var v := (z - z0) / step
	var a: float = world._height(x0, z0)
	var b: float = world._height(x0 + step, z0)
	var c: float = world._height(x0, z0 + step)
	var d: float = world._height(x0 + step, z0 + step)
	if u + v <= 1.0:
		return a * (1.0 - u - v) + b * u + c * v
	return b * (1.0 - v) + d * (u + v - 1.0) + c * (1.0 - u)

func _ground(world, skin: String, point: Vector3) -> float:
	return -0.12 if skin == "jade" else _ice_surface(world, point.x, point.z)

func _horizontal_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _run() -> void:
	var peaks := {"jade": 0.0, "aurora": 0.0}
	for skin: String in SKINS:
		for e in range(EVENTS.size()):
			var event: String = EVENTS[e]
			for white: bool in [true, false]:
				for role: String in ["N", "Q"]:
					var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
					root.add_child(world)
					world.configure({"skin_id": skin, "event": event, "attacker": role,
						"victim": "R", "promotion": "Q", "white": white, "intense_lights": false})
					if world._identities.size() != 2:
						failures += 1
						push_error("CIN-039 missing identities %s/%s" % [skin, event])
						world.free()
						continue
					for p: float in [0.0, 0.08, 0.16, 0.96, 0.98, 1.0]:
						world.sample(p)
						for identity in world._identities:
							var actor: Node3D = identity.get_parent()
							# Exclude the deliberately disappearing piece in captures
							# and the pawn replaced during promotion.
							if identity.amount > 0.001 or actor.scale.x < 0.99 or not identity.normal_anchor.visible:
								continue
							var at: Vector3 = actor.position
							var ground: float = -0.12 if skin == "jade" else _ice_surface(world, at.x, at.z)
							var gap := absf(at.y - ground - 0.015)
							max_gap = maxf(max_gap, gap)
							ground_checks += 1
							if gap > 0.025:
								failures += 1
								push_error("CIN-039 ground %s/%s/%s p=%.3f gap=%.4f" % [skin, event, role, p, gap])
					# During the fold the original's foot remains grounded until its
					# height has shrunk to less than one fifth of the chess piece.
					for tick in range(101):
						var p := float(tick) / 100.0
						world.sample(p)
						for identity in world._identities:
							var actor: Node3D = identity.get_parent()
							if identity.amount > 0.58 or not identity.normal_anchor.visible or actor.scale.y < 0.99:
								continue
							var sole: Vector3 = world.to_local(identity.normal_anchor.global_position)
							var gap := absf(sole.y - _ground(world, skin, sole) - 0.015)
							max_action_delta = maxf(max_action_delta, gap)
							action_checks += 1
							if gap > 0.025:
								failures += 1
								push_error("CIN-039 folded sole %s/%s/%s p=%.3f gap=%.4f" % [skin, event, role, p, gap])
					if event in ["capture_rook", "capture_queen", "mate"]:
						world.sample(0.0)
						var initial := _horizontal_distance(world._actor_position(0), world._actor_position(1))
						var audio_contact: float = world.audio_contact_beat(event)
						world.sample(audio_contact)
						var separation := _horizontal_distance(world._actor_position(0), world._actor_position(1))
						var focus: Vector3 = world.to_local(world.sound_focus())
						contact_checks += 1
						# At contact the lead has closed by at least two board-piece
						# foot radii (the board's largest foot radius is 0.329).
						if initial - separation < 2.0 * 0.329 or _horizontal_distance(
								focus, world._actor_position(1)) > 0.329 or not world._action_rig.visible:
							failures += 1
							push_error("CIN-039 contact %s/%s/%s initial=%.3f hit=%.3f" % [skin, event, role, initial, separation])
					for p: float in [0.35, 0.45, 0.55, 0.65, 0.75]:
						world.sample(p)
						var lead: Node3D = world._identities[0].get_parent()
						peaks[skin] = maxf(float(peaks[skin]), lead.position.y)
					world.sample(0.52)
					var first: Transform3D = world._identities[0].get_parent().transform
					world.sample(0.94)
					world.sample(0.52)
					var second: Transform3D = world._identities[0].get_parent().transform
					seek_checks += 1
					if not first.is_equal_approx(second):
						failures += 1
						push_error("CIN-039 seek %s/%s" % [skin, event])
					world.free()
	for skin: String in SKINS:
		if float(peaks[skin]) < 1.0:
			failures += 1
			push_error("CIN-039 action arc missing " + skin)
	if ground_checks < 300 or action_checks < 1000 or contact_checks != 24 or seek_checks != 40:
		failures += 1
		push_error("CIN-039 incomplete coverage")
	print("CIN-039 grounding ground=", ground_checks, " action=", action_checks,
		" contact=", contact_checks, " seek=", seek_checks, " failures=", failures, " max_gap=", max_gap,
		" max_folded_sole_gap=", max_action_delta, " peaks=", peaks)
	quit(1 if failures else 0)
