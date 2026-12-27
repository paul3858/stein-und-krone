extends SceneTree
## Verify menu feedback levels against the percentage-based effects setting.

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MENU AUDIO: " + message)

func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var hud = game.hud
	hud.effects_slider.set_value_no_signal(50)
	hud._ui_sound()
	_check(is_equal_approx(hud.feedback_player.volume_db, linear_to_db(0.5 * 0.17)), "menu click gain")
	hud._ui_preview_sound()
	_check(is_equal_approx(hud.feedback_player.volume_db, linear_to_db(0.5 * 0.075)), "preview gain")
	hud.feedback_player.stop()
	hud.effects_slider.set_value_no_signal(0)
	hud._ui_sound()
	_check(not hud.feedback_player.playing, "muted effects stay silent")
	game.queue_free()
	await process_frame
	await create_timer(0.3).timeout
	print("MENU AUDIO TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)
