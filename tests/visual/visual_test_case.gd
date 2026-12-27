extends SceneTree

var failures := 0
var test_paths: Array[String] = []


func create_game(test_name: String):
	var game = load("res://main.tscn").instantiate()
	var prefix := "user://qa-visual-%s-%s" % [test_name, OS.get_process_id()]
	game.save_path = prefix + "-partie.json"
	game.visual_settings_path = prefix + "-darstellung.cfg"
	game.audio_settings_path = prefix + "-ton.cfg"
	test_paths.assign([game.save_path, game.visual_settings_path, game.audio_settings_path])
	root.add_child(game)
	return game


func check(condition: bool, label: String) -> void:
	if condition:
		return
	failures += 1
	if failures <= 20:
		print("FEHLER ", label)


func select_skin(game, pack) -> bool:
	game._prepare_match_start(pack, true)
	var deadline := Time.get_ticks_msec() + 45000
	while game.starting_match or game.skin == null or game.skin.hall.rooms.size() < 4:
		if Time.get_ticks_msec() >= deadline:
			check(false, "%s Startzeit überschritten" % pack.id)
			return false
		await process_frame
	check(game.current_skin.id == pack.id, "%s Skinwechsel" % pack.id)
	return true


func finish_test(game, label: String) -> void:
	print(label, " Fehler=", failures)
	await game._close_game()
	for path: String in test_paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	quit(1 if failures > 0 else 0)
