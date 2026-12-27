extends SceneTree
## Checks the transformation arc and its integration in every cinematic world.

const Base := preload("res://cinematics/world_base.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("ACTION-029 " + label)

func _run() -> void:
	for id: String in WORLDS:
		for event: String in EVENTS:
			var label := id + "/" + event
			var previous_time := 0.0
			var changed_speed := false
			for step in range(1, 1001):
				var raw := float(step) / 1000.0
				var time := Base.tempo_progress(raw, event, id)
				_check(is_finite(time) and time >= previous_time and time <= 1.00001,
					label + " forward timing")
				changed_speed = changed_speed or absf(time - raw) > 0.01
				previous_time = time
			_check(changed_speed and is_equal_approx(previous_time, 1.0), label + " tempo")
			for index in range(2):
				var last := 0.0
				for step in range(101):
					var p := float(step) / 100.0
					var amount := Base.identity_amount(p, event, id, index)
					_check(is_finite(amount) and amount >= 0.0 and amount <= 1.0, label + " range")
					if p <= 0.50:
						_check(amount + 0.00001 >= last, label + " opening")
					elif p >= 0.53:
						_check(amount <= last + 0.00001, label + " closing")
					last = amount
				_check(is_zero_approx(Base.identity_amount(0.0, event, id, index)), label + " start")
				_check(is_equal_approx(Base.identity_amount(0.55, event, id, index), 1.0), label + " guardian")
				_check(is_zero_approx(Base.identity_amount(1.0, event, id, index)), label + " restored")
			var script := load("res://cinematics/world_%s.gd" % id) as GDScript
			if script == null:
				_check(false, label + " world")
				continue
			var world = script.new()
			root.add_child(world)
			world.configure({"skin_id": id, "event": event, "attacker": "N", "victim": "Q",
				"promotion": "B", "white": true, "intense_lights": true})
			_check(world._identities.size() == 2, label + " identities")
			for p: float in [0.0, 0.19, 0.33, 0.55, 0.82, 0.95, 1.0, 0.33]:
				world.sample(p)
			world.free()
			cases += 1
	print("ACTION-029 rhythm cases=", cases, " failures=", failures)
	quit(1 if failures or cases != WORLDS.size() * EVENTS.size() else 0)
