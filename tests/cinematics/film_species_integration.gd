extends SceneTree

const Identity := preload("res://cinematics/film_identity.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	var count := 0
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		for role: String in Manifest.ROLES:
			var path := Manifest.species_path(skin, role)
			check(ResourceLoader.exists(path), "Missing " + path)
			for light_side: bool in [true, false]:
				var actor := Node3D.new()
				root.add_child(actor)
				var identity := Identity.new()
				identity.setup(actor, role, light_side, Callable(), skin)
				check(identity._sculpture_style == 3, "Fallback used: " + path)
				var form: Node3D = identity.themed_form
				var model := form.get_node_or_null("SpeciesModel")
				check(model != null, "Missing model: " + path)
				if model != null:
					check(not model.find_children("*", "MeshInstance3D", true, false).is_empty(), "Empty: " + path)
				for p: float in [0.0, 0.3, 0.65, 1.0, 0.4, 0.0]:
					identity.sample(p, p, p)
				check(is_finite(form.scale.x), "Invalid transform: " + path)
				actor.free()
				count += 1
	print("FILM_SPECIES_INTEGRATION cases=", count, " failures=", failures)
	quit(1 if failures else 0)
