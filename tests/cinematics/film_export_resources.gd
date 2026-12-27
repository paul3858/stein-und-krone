extends SceneTree
## Prüft aus einem exportierten Paket die dynamisch geladenen Filmressourcen.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const CORE := ["director", "film_preparation", "film_identity", "film_audio", "world_base", "room_air",
	"clockwork_escapement", "film_piece_sculpture", "film_timeline", "fragment_trajectory",
	"clockwork_film_detail", "world_film_details", "guardian_forms", "guardian_actions"]
const PIECES := ["p", "n", "b", "r", "q", "k"]
const Clockwork := preload("res://cinematics/world_clockwork.gd")

func _initialize() -> void:
	var paths: Array[String] = []
	for world: String in WORLDS:
		paths.append("res://cinematics/world_%s.gd" % world)
		paths.append("res://cinematics/surfaces/%s.png" % world)
		paths.append("res://cinematics/surfaces/%s_normal.png" % world)
		for event: String in EVENTS:
			paths.append("res://audio/films/%s_%s.wav" % [world, event])
			paths.append("res://audio/film_hits/%s_%s.wav" % [world, event])
		for piece: String in PIECES:
			paths.append("res://cinematics/sculptures/%s_%s.res" % [world, piece])
	for name: String in CORE:
		paths.append("res://cinematics/%s.gd" % name)
	for group in range(Clockwork.HALL_BAKE_LAYOUT.size()):
		for finish: String in Clockwork.HALL_BAKE_LAYOUT[group]:
			paths.append("%s/%02d-%s.res" % [Clockwork.HALL_BAKE_DIR, group, finish])
	var failures := 0
	for path: String in paths:
		if not ResourceLoader.exists(path) or ResourceLoader.load(path) == null:
			failures += 1
			push_error("Fehlende Filmressource " + path)
	print("FILM EXPORT resources=", paths.size(), " failures=", failures)
	quit(1 if failures else 0)
