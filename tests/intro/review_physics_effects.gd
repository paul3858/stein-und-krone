extends SceneTree
## Independent checks for material bursts, gravity, limits and light settings.

const Effects = preload("res://match_intro_effects.gd")
const STYLES := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("PHYSICS REVIEW " + label)

func _run() -> void:
	var times: Array[int] = []
	for id: String in STYLES:
		for lit: bool in [true, false]:
			var effects = Effects.new()
			root.add_child(effects)
			effects.configure(id, PackedColorArray([Color.CORAL, Color.GOLD]), lit)
			var child_count: int = effects.get_child_count()
			effects.burst(Vector3(1, 0, 2), 1.0, true)
			_check(effects.fragments.size() >= 4, id + " creates fragments")
			_check((effects.rings.size() > 0) == lit, id + " light setting controls rings")
			var p: Dictionary = effects.fragments[0]
			var v: Vector3 = p.velocity
			var initial: Vector3 = p.position
			effects.advance(0.01)
			var now: Dictionary = effects.fragments[0]
			if not bool(p.floating):
				_check(is_equal_approx(float(now.velocity.y), v.y - 0.0981), id + " gravity")
			_check(Vector3(now.position).distance_to(initial) > 0.0, id + " fragments move")
			for i in range(48):
				effects.burst(Vector3.ZERO, 1.5, true)
			_check(effects.fragments.size() <= Effects.MAX_FRAGMENTS, id + " fragment cap")
			_check(effects.rings.size() <= Effects.MAX_RINGS, id + " ring cap")
			_check(effects.get_child_count() == child_count, id + " batched effects")
			# Measure the saturated effect update in headless mode, without GPU claims.
			for i in range(30):
				var before := Time.get_ticks_usec()
				effects.advance(1.0 / 120.0)
				times.append(Time.get_ticks_usec() - before)
			for part: Dictionary in effects.fragments:
				if not bool(part.floating):
					_check(float(part.position.y) >= float(part.floor) - 0.0001, id + " floor collision")
			effects.finale(Vector3.ZERO)
			effects.advance(0.1)
			if lit:
				_check(effects.finale_light.light_energy > 0.0, id + " finale light")
			else:
				_check(effects.finale_light == null, id + " light disabled")
			effects.advance(1.0)
			_check(effects.fragments.is_empty() and effects.rings.is_empty(), id + " effects expire")
			effects.clear_effects()
			_check(not effects.visible, id + " effects hidden on clear")
			effects.free()
	times.sort()
	print("PHYSICS EFFECTS checks=", STYLES.size() * 2, " saturated headless update us median=", times[int(times.size() / 2.0)],
		" p95=", times[int(times.size() * 0.95)], " max=", times.back(), " failures=", failures)
	quit(1 if failures else 0)
