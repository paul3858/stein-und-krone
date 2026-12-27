extends SceneTree
## MENU-FULL-004. Run with --headless --path . --script res://tests/ui/menu_flow_test.gd

const Front = preload("res://menu_front.gd")
const Pack = preload("res://presentation_pack.gd")

var failures := 0
var new_count := 0
var resume_count := 0
var settings_count := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("MENU FLOW: " + message)

func _accept_focused() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "ui_accept"
		event.pressed = pressed
		root.push_input(event)

func _run() -> void:
	var packs: Array[Pack] = []
	for id: String in ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]:
		packs.append(load("res://" + id + "_presentation.tres"))
	var front := Front.new()
	front.skin_choices = packs
	front.headline_font = ThemeDB.fallback_font
	front.size = Vector2(1280, 800)
	root.add_child(front)
	front.play_new.connect(func() -> void: new_count += 1)
	front.play_continue.connect(func() -> void: resume_count += 1)
	front.open_settings.connect(func(_opener: Button) -> void: settings_count += 1)
	front.set_preferences(true, true)
	front.show_front(true, false)
	await process_frame
	var studio = front.studio
	_check(studio.play_nav.is_visible_in_tree(), "home shows Spielen")
	_check(studio.settings_button.is_visible_in_tree() and studio.resume.is_visible_in_tree(), "home actions")
	_check(not studio.shelf.is_visible_in_tree() and not studio.action.is_visible_in_tree(), "selection hidden on home")
	_check(front.find_children("*", "SubViewport", true, false).is_empty(), "no 3D viewport in menu")
	_check(front.find_children("*", "Node3D", true, false).is_empty(), "no 3D scene in menu")
	studio.resume.pressed.emit()
	studio.settings_button.pressed.emit()
	_check(resume_count == 1 and settings_count == 1 and new_count == 0, "home actions")
	studio.play_nav.grab_focus()
	_accept_focused()
	await process_frame
	_check(front.in_play_menu and studio.shelf.is_visible_in_tree(), "Spielen opens selection")
	var initial_mark := studio.buttons["stone"].get_node("SelectionMark") as TextureRect
	_check(initial_mark != null and initial_mark.texture != null and initial_mark.visible,
		"selected card has a visible drawn mark")
	_check(not studio.play_nav.is_visible_in_tree() and not studio.settings_button.is_visible_in_tree(), "home hidden in selection")
	_check(not studio.resume.is_visible_in_tree() and new_count == 0, "selection does not start")
	studio.buttons["forest"].grab_focus()
	_accept_focused()
	await process_frame
	_check(front.selected_skin == "forest" and new_count == 0, "choose skin without starting")
	var forest_mark := studio.buttons["forest"].get_node("SelectionMark") as TextureRect
	_check(forest_mark != null and forest_mark.visible and not initial_mark.visible,
		"drawn mark follows selection")
	studio.skin_nav.pressed.emit()
	await process_frame
	_check(not front.in_play_menu and not studio.shelf.is_visible_in_tree(), "back returns home")
	studio.play_nav.pressed.emit()
	await process_frame
	studio.action.pressed.emit()
	_check(new_count == 1 and resume_count == 1, "explicit start")
	for extent: Vector2 in [Vector2(320, 320), Vector2(390, 720), Vector2(640, 480), Vector2(800, 600), Vector2(1920, 1080)]:
		front.open_home()
		front.size = extent
		await process_frame
		_check(not studio.shelf.is_visible_in_tree(), "home after resize " + str(extent))
		front.open_play()
		await process_frame
		var bounds := Rect2(Vector2.ZERO, studio.size)
		_check(bounds.encloses(studio.shelf.get_rect()), "selection in bounds " + str(extent))
		_check(studio.shelf.get_global_rect().encloses(studio.action.get_global_rect()), "start in bounds " + str(extent))
		_check(studio.action.is_visible_in_tree() and studio.skin_nav.is_visible_in_tree(), "selection actions " + str(extent))
		_check(front.selected_skin == "forest", "selection survives resize " + str(extent))
	_check(studio.buttons.size() == packs.size(), "all skins available")
	front.open_home()
	front.show_front(false, false)
	await process_frame
	_check(not studio.resume.is_visible_in_tree(), "no resume without save")
	front.queue_free()
	await process_frame
	print("MENU FLOW TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)
