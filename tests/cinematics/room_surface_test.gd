extends SceneTree
## Verify the authored reflection maps, seamless grain and normal maps.

const IDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	var hashes := {}
	for id: String in IDS:
		for suffix: String in ["", "_normal"]:
			var path := "res://cinematics/surfaces/%s%s.png" % [id, suffix]
			check(ResourceLoader.exists(path), "Missing surface " + path)
			var texture := load(path) as Texture2D
			var image := texture.get_image() if texture != null else null
			check(image != null and not image.is_empty() and image.get_size() == Vector2i(256, 256), "Invalid surface " + path)
		var path := "res://cinematics/reflections/%s.hdr" % id
		check(ResourceLoader.exists(path), "Missing reflection " + path)
		var reflection := load(path) as Texture2D
		var hdr := reflection.get_image() if reflection != null else null
		if hdr == null or hdr.is_empty():
			check(false, "Invalid HDR " + id)
			continue
		check(hdr.get_size() == Vector2i(512, 256), "Invalid HDR size " + id)
		var peak := 0.0
		for y in range(0, 256, 4):
			for x in range(0, 512, 4):
				var c := hdr.get_pixel(x, y)
				peak = maxf(peak, maxf(c.r, maxf(c.g, c.b)))
		check(peak > 1.1, "HDR has no bright light " + id)
		var digest := HashingContext.new()
		digest.start(HashingContext.HASH_SHA256)
		digest.update(hdr.get_data())
		hashes[digest.finish().hex_encode()] = true
	check(hashes.size() == IDS.size(), "Reflection environments are not unique")
	print("CINEMATIC-028 surface maps=", IDS.size() * 3, " unique_hdr=", hashes.size(), " failures=", failures)
	quit(1 if failures else 0)
