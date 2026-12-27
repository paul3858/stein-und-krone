extends SceneTree
## Film controls initialize without emitting, persist via the signal and
## remain focusable at laptop and narrow viewport sizes.
const Hud := preload("res://demo_hud.gd")
const Polish := preload("res://polish_profile.gd")
var failures := 0
var events: Array = []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FILM SETTINGS " + label)

func _run() -> void:
	var hud := Hud.new()
	hud.polish = Polish.new()
	root.add_child(hud)
	hud.film_preferences_changed.connect(func(speed: float, intensity: float) -> void:
		events.append([speed, intensity]))
	hud.set_film_preferences(1.25, 0.35)
	_check(events.is_empty(), "restore has no signal")
	_check(is_equal_approx(hud.film_speed_slider.value, 125.0) and
		is_equal_approx(hud.film_intensity_slider.value, 35.0), "restore values")
	hud.film_speed_slider.value = 75
	hud.film_intensity_slider.value = 80
	_check(events.size() == 2 and is_equal_approx(events[0][0], 0.75) and
		is_equal_approx(events[0][1], 0.35) and is_equal_approx(events[1][1], 0.80), "independent values")
	hud.set_film_preferences(9.0, -4.0)
	_check(hud.film_speed_slider.value == 150 and hud.film_intensity_slider.value == 0, "clamping")
	for viewport: Vector2i in [Vector2i(360, 540), Vector2i(640, 480), Vector2i(1280, 800)]:
		root.size = viewport
		await process_frame
		hud._show_modal(Hud.Modal.SETTINGS, hud.tabs[2])
		hud._select_settings_tab(2, false)
		await process_frame
		_check(hud.film_speed_slider.is_visible_in_tree() and hud.film_intensity_slider.is_visible_in_tree(),
			"film controls visible " + str(viewport))
		_check(hud.film_speed_slider.focus_mode != Control.FOCUS_NONE and
			hud.film_intensity_slider.focus_mode != Control.FOCUS_NONE, "keyboard focus")
		var panel: Control = hud.panels[Hud.Modal.SETTINGS]
		_check(panel.position.x >= 0 and panel.position.y >= 0 and
			panel.position.x + panel.size.x <= root.size.x + 1 and
			panel.position.y + panel.size.y <= root.size.y + 1, "panel fits " + str(viewport))
		if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless" and viewport.x in [360, 1280]:
			hud.set_film_preferences(1.0, 0.80)
			await create_timer(0.4).timeout
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/cin047-film-settings-%d.png" % viewport.x)
		hud._close_modal(true, false)
	hud.free()
	print("FILM SETTINGS failures=", failures)
	quit(1 if failures else 0)
