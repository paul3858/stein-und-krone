extends SceneTree
## Tests the authored tracks independently of the rendering server.

const Direction := preload("res://cinematics/shot_choreography.gd")
const Skins := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _initialize() -> void:
	var signatures: Dictionary = {}
	var samples := 0
	for skin: String in Skins:
		for event: String in Events:
			var label := skin + "/" + event
			var contact := _contact(event, skin)
			var start := Direction.pose(skin, event, 0.0, contact)
			var finish := Direction.pose(skin, event, 1.0, contact)
			_check(Vector3(start.body).is_zero_approx() and Vector3(start.camera).is_zero_approx(),
				label + " opening")
			_check(Vector3(start.turn).is_zero_approx() and Vector3(finish.turn).is_zero_approx(),
				label + " original orientation")
			_check(Vector3(finish.body).is_zero_approx() and Vector3(finish.camera).is_zero_approx(),
				label + " return")
			var signature := ""
			var previous_body := Vector3.ZERO
			var previous_camera := Vector3.ZERO
			var previous_turn := Vector3.ZERO
			for i in range(201):
				var p := float(i) / 200.0
				var pose := Direction.pose(skin, event, p, contact)
				var body: Vector3 = pose.body
				var camera: Vector3 = pose.camera
				var turn: Vector3 = pose.turn
				var light := float(pose.light)
				_check(body.is_finite() and camera.is_finite() and turn.is_finite() and is_finite(light),
					label + " finite")
				_check(body.length() < 0.80 and camera.length() < 1.30 and absf(light) < 0.60,
					label + " bounds at " + str(p))
				_check(turn.length() < 1.25, label + " angular bound at " + str(p))
				if i > 0:
					_check(body.distance_to(previous_body) < 0.17 and camera.distance_to(previous_camera) < 0.20,
						label + " continuity at " + str(p))
					_check(turn.distance_to(previous_turn) < 0.26, label + " angular continuity at " + str(p))
				if i in [40, 86, 128, 158]:
					signature += str(body) + str(camera) + str(turn) + str(light)
				previous_body = body
				previous_camera = camera
				previous_turn = turn
				samples += 1
			_check(not signatures.has(signature), label + " unique")
			signatures[signature] = true
			var peak := Direction.pose(skin, event, contact, contact)
			_check(Vector3(peak.camera).length() > 0.20, label + " contact framing")
			_check(Direction.pose(skin, event, 0.43, contact) == Direction.pose(skin, event, 0.43, contact),
				label + " seek")
	print("CIN-039 authored tracks=", signatures.size(), " samples=", samples, " failures=", failures)
	quit(1 if failures or signatures.size() != Skins.size() * Events.size() else 0)

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		if failures <= 12:
			push_error("CIN-039 tracks " + label)

func _contact(event: String, skin: String) -> float:
	if skin == "clockwork":
		return {"castle": 0.64, "promotion": 0.62, "capture_rook": 0.55,
			"capture_queen": 0.59, "mate": 0.65}[event]
	var fluid := skin in ["coral", "astral", "porcelain", "jade", "aurora"]
	if event == "capture_rook":
		return 0.57 if fluid else 0.54
	if event == "capture_queen":
		return 0.65 if fluid else 0.60
	return 0.62 if fluid else 0.64
