extends SceneTree
## Checks the lightweight film fill, including disabled lighting and seeking.

const Lighting := preload("res://cinematics/film_hero_lighting.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CIN-039 lighting " + message)

func _run() -> void:
	var lighting := Lighting.new()
	root.add_child(lighting)
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		lighting.configure(skin, false)
		check(lighting.get_child_count() == 0, "disabled " + skin)
		lighting.configure(skin, true)
		var light := lighting.get_child(0) as SpotLight3D
		check(light != null and not light.shadow_enabled, "unexpected shadow " + skin)
		if light == null:
			continue
		for event: String in Manifest.EVENTS:
			var contact: float = {"castle": 0.55, "promotion": 0.58, "capture_rook": 0.54,
				"capture_queen": 0.61, "mate": 0.65}[event]
			var source := Vector3(-1.5, 0.1, 0.0)
			var target := Vector3(1.5, 0.1, 0.0)
			lighting.sample(contact, source, target, contact)
			var pose := light.transform
			var energy := light.light_energy
			check(energy > 0.0 and energy < 8.0, "energy " + skin + "/" + event)
			lighting.sample(0.94, source, target, contact)
			lighting.sample(contact, source, target, contact)
			check(light.transform.is_equal_approx(pose) and is_equal_approx(light.light_energy, energy),
				"seek " + skin + "/" + event)
			lighting.sample(1.0, source, target, contact)
			check(is_zero_approx(light.light_energy), "return " + skin + "/" + event)
	lighting.free()
	print("CIN-039 lighting failures=", failures)
	quit(1 if failures else 0)
