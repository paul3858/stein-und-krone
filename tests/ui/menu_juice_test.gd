extends SceneTree
## Check card motion and reduced-motion behavior.

const Front = preload("res://menu_front.gd")
const Pack = preload("res://presentation_pack.gd")

var failures := 0
var preview_sounds := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MENU MOTION: " + message)

func _run() -> void:
	var packs: Array[Pack] = [load("res://stone_presentation.tres"), load("res://forest_presentation.tres")]
	var front := Front.new()
	front.skin_choices = packs
	front.headline_font = ThemeDB.fallback_font
	front.size = Vector2(1280, 800)
	root.add_child(front)
	front.preview_feedback.connect(func() -> void: preview_sounds += 1)
	front.show_front(false, false)
	front.open_play()
	await process_frame
	var studio = front.studio
	studio.buttons["forest"].grab_focus()
	await create_timer(0.25).timeout
	_check(preview_sounds == 1, "focused card gives one feedback sound")
	var picture := studio.buttons["forest"].get_node("Picture") as TextureRect
	studio._motion_to(picture, 1.025)
	await create_timer(0.25).timeout
	_check(picture.scale.x > 1.0, "card motion")
	front.set_preview_suspended(true)
	_check(picture.scale == Vector2.ONE, "suspension resets motion")
	front.set_preview_suspended(false)
	front.set_preferences(true, false)
	_check(not studio.intense_lights, "reduced lighting reaches menu")
	studio._motion_to(picture, 1.025)
	_check(picture.scale == Vector2.ONE, "reduced motion")
	studio.buttons["forest"].pressed.emit()
	_check(front.selected_skin == "forest", "selection remains usable")
	var mark := studio.buttons["forest"].get_node("SelectionMark") as TextureRect
	_check(mark != null and mark.texture != null and mark.visible, "selection marked")
	front.queue_free()
	await process_frame
	print("MENU JUICE TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)
