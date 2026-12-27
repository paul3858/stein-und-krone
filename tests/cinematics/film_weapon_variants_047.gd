extends SceneTree
const Weapon := preload("res://cinematics/guardian_strike_assemblies.gd")
const STYLES := ["winter","coral","astral","porcelain","jade","aurora"]
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var mats: Array[StandardMaterial3D] = [StandardMaterial3D.new(), StandardMaterial3D.new(), StandardMaterial3D.new()]
	var failed := 0
	var count := 0
	for style: String in STYLES:
		for variant in range(3):
			var w := Weapon.new()
			root.add_child(w)
			w.configure(style, mats, variant)
			var source := Vector3(-2,0,0)
			var target := Vector3(1,0,0)
			var direction := Vector3.RIGHT
			var side := Vector3(0,0,1)
			w.sample_strike(0.35, source, target, 0.62, direction, side, variant)
			var wind: Array = []
			for joint: Node3D in w.pivots:
				wind.append(joint.transform)
			w.sample_strike(0.62, source, target, 0.62, direction, side, variant)
			var tip: Vector3 = w.weapon.transform * Vector3(0,0,1.48)
			if not tip.is_finite() or w.pivots.is_empty():
				failed += 1
			var aim: Vector3 = (w.weapon.basis * Vector3(0,0,1)).normalized()
			if aim.dot((target + Vector3.UP*0.86 - w.weapon.position).normalized()) < 0.999:
				failed += 1
			w.sample_strike(0.95, source, target, 0.62, direction, side, variant)
			w.sample_strike(0.35, source, target, 0.62, direction, side, variant)
			for i in range(w.pivots.size()):
				if not w.pivots[i].transform.is_equal_approx(wind[i]):
					failed += 1
			w.configure(style, mats, variant)
			w.free()
			count += 1
	print("WCA_WEAPONS cases=",count," failures=",failed)
	quit(1 if failed else 0)
