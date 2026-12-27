extends SceneTree
## Verify paths that are loaded dynamically by the film director and studio.
## The same list can run in a packaged build using --script if included there.
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const Worlds := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const Roles := ["P", "N", "B", "R", "Q", "K"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const Core := ["film_asset_manifest", "film_board_models", "film_guardian_sculpture_a", "film_guardian_sculpture_b",
	"film_physical_events", "film_foley", "shot_choreography", "film_identity", "director",
	"film_preparation", "world_base"]

func _initialize() -> void:
	var paths := PackedStringArray()
	for script: String in Core:
		paths.append("res://cinematics/%s.gd" % script)
	paths.append("res://cinematics/physical_039/material_response.gdshader")
	paths.append("res://cinematics/stone_cliffs_039/cliff_surface.gdshader")
	for skin: String in Worlds:
		paths.append_array(Manifest.room_paths(skin))
		paths.append("res://cinematics/world_%s.gd" % skin)
		paths.append(Manifest.normal_path(skin))
		paths.append(Manifest.albedo_path(skin))
		for role: String in Roles:
			paths.append(Manifest.sculpture_path(skin, role))
		for voice in range(5):
			paths.append(Manifest.foley_path(skin, voice))
		for event: String in Events:
			paths.append("res://cinematics/physical_039/meshes/%s_%s.res" % [skin, event])
	var failures := 0
	for path: String in paths:
		if path.is_empty() or not ResourceLoader.exists(path) or ResourceLoader.load(path) == null:
			failures += 1
			push_error("CIN-039 missing runtime resource " + path)
	print("CIN-039 runtime resources=", paths.size(), " failures=", failures)
	quit(1 if failures else 0)
