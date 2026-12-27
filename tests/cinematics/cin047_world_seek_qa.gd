extends SceneTree
## World sampling must be deterministic after arbitrary backward seeks.
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const Base := preload("res://cinematics/world_base.gd")
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-047 SEEK " + label)

func _snapshot(world: Node3D) -> Array:
	var result: Array = [world.camera.transform]
	for identity in world._identities:
		var actor: Node3D = identity.get_parent()
		result.append(actor.transform)
		result.append(identity.guardian.transform)
		result.append(identity.visible)
		result.append(identity.amount)
	return result

func _same(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if a[i] is Transform3D:
			if not (a[i] as Transform3D).is_equal_approx(b[i]):
				return false
		elif a[i] is float:
			if not is_equal_approx(a[i], b[i]):
				return false
		elif a[i] != b[i]:
			return false
	return true

func _run() -> void:
	var build_us := 0
	var sample_us := 0
	for skin: String in WORLDS:
		for event: String in EVENTS:
			var variants: Array = []
			for variant in range(3):
				var world = load("res://cinematics/world_%s.gd" % skin).new()
				root.add_child(world)
				var start := Time.get_ticks_usec()
				world.configure({"skin_id": skin, "event": event, "attacker": "N",
					"victim": "Q", "promotion": "B", "white": true, "film_variant": variant})
				build_us += Time.get_ticks_usec() - start
				var label := "%s/%s/%d" % [skin, event, variant]
				_check(world._identities.size() >= 1, label + " identity")
				world.sample(0.55)
				var first := _snapshot(world)
				world.sample(0.25)
				world.sample(0.92)
				world.sample(0.55)
				_check(_same(first, _snapshot(world)), label + " seek")
				if variant == 0:
					var hit_time := Base.audio_contact_beat(event) + 0.012
					world.data["screen_shake"] = false
					world.sample(hit_time)
					var still: Transform3D = world.camera.transform
					world.data["screen_shake"] = true
					world.sample(hit_time)
					var kicked: Transform3D = world.camera.transform
					_check(not still.is_equal_approx(kicked), label + " shake enabled")
					world.sample(0.10)
					world.sample(hit_time)
					_check(kicked.is_equal_approx(world.camera.transform), label + " shake seek")
					world.sample(Base.audio_contact_beat(event))
					var contact_pose: Transform3D = world.camera.transform
					world.data["screen_shake"] = false
					world.sample(Base.audio_contact_beat(event))
					_check(contact_pose.is_equal_approx(world.camera.transform), label + " no pre-contact shake")
					world.data["screen_shake"] = true
				var signature: Array = []
				for p: float in [0.34, 0.46, 0.55, 0.67, 0.79]:
					world.sample(p)
					signature.append_array(_snapshot(world))
				for previous: Array in variants:
					_check(not _same(signature, previous), label + " distinct")
				variants.append(signature)
				start = Time.get_ticks_usec()
				for step in range(20):
					world.sample(float(step) / 19.0)
				sample_us += Time.get_ticks_usec() - start
				world.free()
				cases += 1
	print("CIN-047 QA world seek cases=", cases, " failures=", failures,
		" mean_build_ms=", float(build_us) / maxf(1, cases) / 1000.0,
		" mean_sample_ms=", float(sample_us) / maxf(1, cases * 20) / 1000.0)
	quit(1 if failures else 0)
