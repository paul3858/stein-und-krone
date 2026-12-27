extends SceneTree
## Graphical regression for switched previews. Requires Forward+ or Compatibility.

const Hero = preload("res://menu_hero_scene.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Der Menü-Bildtest benötigt einen Grafikrenderer.")
		quit(2)
		return
	root.size = Vector2i(992, 800)
	var hero = Hero.new()
	root.add_child(hero)
	hero.size = Vector2(992, 800)
	var previous: Image
	for id: String in ["stone", "forest", "forge", "winter", "clockwork", "coral",
			"astral", "porcelain", "jade", "aurora", "stone"]:
		hero.show_pack(load("res://%s_presentation.tres" % id))
		for frame in range(14):
			await RenderingServer.frame_post_draw
		if hero.viewport_3d.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			_fail(id + " did not settle")
		var settled := _sample(hero.viewport_3d)
		hero.viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		for frame in range(5):
			await RenderingServer.frame_post_draw
		var reference := _sample(hero.viewport_3d)
		hero.viewport_3d.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var error := _difference(settled, reference)
		if error > 0.025:
			_fail("%s settled image differs from continuous render by %.4f" % [id, error])
		if previous != null and _difference(previous, reference) < 0.01:
			_fail(id + " did not change the preview")
		previous = reference
		hero.show_pack(null)
	print("MENU RENDER TEST: ", failures, " failures")
	hero.queue_free()
	quit(0 if failures == 0 else 1)

func _sample(viewport: SubViewport) -> Image:
	var image := viewport.get_texture().get_image()
	image.resize(96, 64, Image.INTERPOLATE_BILINEAR)
	return image

func _difference(a: Image, b: Image) -> float:
	var total := 0.0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			total += absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)
	return total / float(a.get_width() * a.get_height() * 3)

func _fail(message: String) -> void:
	failures += 1
	push_error("MENU RENDER: " + message)
