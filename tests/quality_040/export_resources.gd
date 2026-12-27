extends SceneTree
## Verify dynamically loaded presentation resources in the project or a PCK.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")

func _initialize() -> void:
	var paths := PackedStringArray()
	paths.append("res://cinematics/film_grounding.gd")
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		paths.append("res://cinematics/world_%s.gd" % skin)
		paths.append(Manifest.albedo_path(skin))
		paths.append(Manifest.normal_path(skin))
		paths.append(Manifest.reflection_path(skin))
		paths.append_array(Manifest.room_paths(skin))
		for role: String in Manifest.ROLES:
			paths.append(Manifest.sculpture_path(skin, role))
		for voice in range(5):
			paths.append(Manifest.foley_path(skin, voice))
		for event: String in Manifest.EVENTS:
			paths.append(Manifest.physical_path(skin, event))
			paths.append(Manifest.foley_accent_path(skin, event))
			paths.append("res://audio/films/%s_%s.wav" % [skin, event])
			paths.append("res://audio/film_hits/%s_%s.wav" % [skin, event])
	var failures := 0
	for path: String in paths:
		if path.is_empty() or not ResourceLoader.exists(path):
			failures += 1
			push_error("QUALITY-040 missing resource " + path)
		elif path.begins_with("res://audio/film_foley/accents/"):
			var stream := ResourceLoader.load(path) as AudioStream
			if stream == null or stream.get_length() <= 0.05:
				failures += 1
				push_error("QUALITY-040 invalid accent " + path)
	print("QUALITY-040 runtime resources=", paths.size(), " failures=", failures)
	quit(1 if failures else 0)
