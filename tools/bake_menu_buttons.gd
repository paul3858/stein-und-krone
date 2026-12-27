extends SceneTree
## Generate the small metallic textures used by the primary menu action.

func _initialize() -> void:
	for state in ["normal", "hover", "pressed"]:
		var image := Image.create_empty(192, 64, false, Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				var p := Vector2(x + 0.5, y + 0.5)
				var q := (p - Vector2(96, 32)).abs() - Vector2(86, 22)
				var distance := Vector2(maxf(q.x, 0), maxf(q.y, 0)).length() + minf(maxf(q.x, q.y), 0.0) - 10.0
				var v := p.y / 64.0
				var tint := Color("#f4d791").lerp(Color("#b67b32"), smoothstep(0.10, 0.92, v))
				tint = tint.lerp(Color("#fff0b9"), exp(-pow((v - 0.23) * 8.0, 2.0)) * 0.32)
				tint = tint.lightened(0.10) if state == "hover" else tint
				tint = tint.darkened(0.12) if state == "pressed" else tint
				var edge := Color("#fff1c1").lerp(Color("#79501f"), smoothstep(0.18, 0.93, v))
				tint = tint.lerp(edge, smoothstep(-3.2, -1.0, distance))
				tint.a = 1.0 - smoothstep(-0.9, 0.2, distance)
				image.set_pixel(x, y, tint)
		var texture := ImageTexture.create_from_image(image)
		var error := ResourceSaver.save(texture, "res://menu_previews/button_%s.res" % state, ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			quit(1)
			return
	quit()
