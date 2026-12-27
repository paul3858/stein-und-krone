extends SceneTree
## Generate the subtle stone texture used by the menu navigation rail.

func _initialize() -> void:
	var cloud := FastNoiseLite.new()
	cloud.seed = 83
	cloud.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	cloud.frequency = 0.015
	cloud.fractal_octaves = 4
	var detail := FastNoiseLite.new()
	detail.seed = 147
	detail.noise_type = FastNoiseLite.TYPE_SIMPLEX
	detail.frequency = 0.034
	detail.fractal_octaves = 3
	var image := Image.create_empty(256, 768, false, Image.FORMAT_RGBA8)
	var dark := Color("#0a171c")
	var slate := Color("#173239")
	var vein := Color("#43b4bd")
	for y in image.get_height():
		for x in image.get_width():
			var u := float(x) / float(image.get_width() - 1)
			var v := float(y) / float(image.get_height() - 1)
			var warp := cloud.get_noise_2d(x * 0.65 + 51, y * 0.60)
			var grain := detail.get_noise_2d(x * 0.75, y * 0.72 + 91)
			var field := cloud.get_noise_2d(x * 0.72 + warp * 28, y * 0.48 + grain * 15)
			var ridge := absf(field + grain * 0.13)
			var edge := pow(absf(u - 0.5) * 2.0, 1.7)
			var emphasis := clampf(0.13 + edge * 0.58 + smoothstep(0.47, 0.97, v) * 0.62, 0.0, 1.0)
			var glow := (1.0 - smoothstep(0.025, 0.17, ridge)) * emphasis
			var filament := (1.0 - smoothstep(0.006, 0.027, ridge)) * emphasis
			var base := dark.lerp(slate, clampf(0.38 + warp * 0.19 + (1.0 - v) * 0.16, 0.0, 1.0))
			var strength := 0.32 + 0.48 * smoothstep(0.52, 0.97, v)
			base = base.lerp(vein, (glow * 0.23 + filament * 0.40) * strength)
			image.set_pixel(x, y, base)
	var status := ResourceSaver.save(ImageTexture.create_from_image(image),
		"res://menu_previews/rail_marble.res", ResourceSaver.FLAG_COMPRESS)
	quit(0 if status == OK else 1)
