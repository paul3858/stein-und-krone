extends SceneTree
## Run with --headless --path . --script res://tests/ui/chess_symbols_test.gd

const Icons = preload("res://chess_ui_icons.gd")
const Hud = preload("res://demo_hud.gd")
const Profile = preload("res://polish_profile.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("CHESS SYMBOLS: " + message)


func _run() -> void:
	var signatures: Dictionary = {}
	for symbol: String in "KQRBNPkqrbnp":
		var texture := Icons.piece(symbol)
		_check(texture != null, "texture for " + symbol)
		if texture == null:
			continue
		_check(texture == Icons.piece(symbol), "cached texture for " + symbol)
		_check(texture.get_width() == 96 and texture.get_height() == 96, "size for " + symbol)
		var image := texture.get_image()
		if image != null and not image.is_empty():
			var signature := hash(image.get_data())
			_check(not signatures.has(signature), "distinct drawing for " + symbol)
			signatures[signature] = symbol
			_check(not image.is_invisible(), "visible drawing for " + symbol)
	_check(Icons.piece("") == null and Icons.piece("x") == null, "invalid symbols rejected")
	_check(Icons.pause() != null and Icons.pause() == Icons.pause(), "pause icon cached")
	var icon := Icons.rect(Icons.piece("K"), Vector2(18, 18))
	_check(icon.texture == Icons.piece("K") and icon.mouse_filter == Control.MOUSE_FILTER_IGNORE, "icon control")
	icon.free()

	var hud := Hud.new()
	hud.polish = Profile.new()
	root.add_child(hud)
	await process_frame
	_check(hud.pause_button.text == "Pause" and hud.pause_button.icon == Icons.pause(), "pause button")
	hud.set_match("Weiß", "", false, false, true, false, false, false, true, true)
	_check(hud.turn_badge.texture == Icons.piece("k"), "turn badge contrast on light surface")
	for index in range(4):
		var button: Button = hud.promotion_buttons[index]
		_check(button.icon == Icons.piece("QRBN"[index]), "white promotion icon %d" % index)
		_check(button.text == ["Dame", "Turm", "Läufer", "Springer"][index], "promotion label %d" % index)
	hud.set_match("Schwarz", "", false, false, false, false, false, false, false, false)
	hud.set_match("Schwarz", "", false, false, true, false, false, false, false, false)
	_check(hud.turn_badge.texture == Icons.piece("K"), "turn badge contrast on dark surface")
	for index in range(4):
		_check(hud.promotion_buttons[index].icon == Icons.piece("qrbn"[index]), "black promotion icon %d" % index)
	hud.queue_free()
	await process_frame
	print("CHESS SYMBOLS TEST: ", failures, " failures")
	quit(0 if failures == 0 else 1)
