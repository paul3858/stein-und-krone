extends SceneTree
## Full-screen menu layout and focus regression.

const Front = preload("res://menu_front.gd")
const Pack = preload("res://presentation_pack.gd")

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MENU LAYOUT: " + message)

func _run() -> void:
	var packs: Array[Pack] = []
	for id: String in ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]:
		packs.append(load("res://" + id + "_presentation.tres"))
	var front := Front.new()
	front.skin_choices = packs
	front.headline_font = ThemeDB.fallback_font
	front.size = Vector2(1256, 708)
	root.add_child(front)
	front.set_preferences(true, false)
	front.show_front(true, false)
	await process_frame
	var studio = front.studio
	# Resize while the gallery is visible, as in the browser.
	front.open_play()
	for frame in range(3):
		await process_frame
	front.size = Vector2(390, 720)
	for frame in range(4):
		await process_frame
	_check_card_widths(studio, "1256 → 390")
	for extent: Vector2 in [Vector2(320, 320), Vector2(360, 540), Vector2(390, 720), Vector2(640, 480), Vector2(800, 600), Vector2(1280, 800), Vector2(1920, 1080)]:
		front.open_home()
		front.size = extent
		await process_frame
		var bounds := Rect2(Vector2.ZERO, extent)
		for control: Control in [studio.play_nav, studio.resume, studio.settings_button]:
			_check(bounds.encloses(control.get_global_rect()), "home action in bounds " + str(extent))
		_check(studio.home_view.is_visible_in_tree() and not studio.shelf.is_visible_in_tree(), "home " + str(extent))
		front.open_play()
		await process_frame
		await process_frame
		_check(not studio.home_view.is_visible_in_tree() and studio.shelf.is_visible_in_tree(), "gallery " + str(extent))
		_check(bounds.encloses(studio.shelf.get_global_rect()), "gallery bounds " + str(extent))
		for control: Control in [studio.skin_nav, studio.action, studio.scroller]:
			_check(bounds.encloses(control.get_global_rect()), "gallery control bounds " + str(extent))
		_check_card_widths(studio, str(extent))
		studio.buttons["aurora"].grab_focus()
		await process_frame
		await process_frame
		_check(root.gui_get_focus_owner() == studio.buttons["aurora"], "last card focus " + str(extent))
		var scroll_bounds: Rect2 = studio.scroller.get_global_rect()
		var last_bounds: Rect2 = studio.buttons["aurora"].get_global_rect()
		_check(scroll_bounds.grow(1.5).encloses(last_bounds),
			"last card fully reachable %s: %s vs %s" % [extent, last_bounds, scroll_bounds])
	_check(studio.buttons.size() == packs.size(), "all cards present")
	front.queue_free()
	await process_frame
	print("MENU STUDIO TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)

func _check_card_widths(studio, context: String) -> void:
	var viewport: Rect2 = studio.scroller.get_global_rect()
	var scrollbar: VScrollBar = studio.scroller.get_v_scroll_bar()
	var right_edge := viewport.end.x - (scrollbar.size.x if scrollbar.visible else 0.0)
	_check(studio.get_global_rect().grow(0.5).encloses(viewport),
		"scroll viewport inside gallery %s: %s vs %s" % [context, viewport, studio.get_global_rect()])
	var visited: Array[Rect2] = []
	for button: Button in studio.buttons.values():
		var bounds := button.get_global_rect()
		_check(bounds.position.x >= viewport.position.x - 0.5 and bounds.end.x <= right_edge + 0.5,
			"card horizontally inside scroll viewport %s: %s vs %s, right %.1f" % [context, bounds, viewport, right_edge])
		for previous: Rect2 in visited:
			_check(not bounds.intersects(previous), "cards do not overlap %s: %s vs %s" % [context, bounds, previous])
		visited.append(bounds)
