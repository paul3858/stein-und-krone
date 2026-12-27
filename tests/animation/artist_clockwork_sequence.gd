extends SceneTree
## Deterministic staging and restoration checks for Clockwork's temporary models.

const Sequence = preload("res://clockwork_sequence.gd")
const Piece = preload("res://stone_piece.gd")

var failures := 0
var cues: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("CLOCKWORK ARTIST " + label)

func _piece(symbol: String, at: Vector3, parent: Node3D) -> Node3D:
	var piece := Piece.new()
	piece.symbol = symbol
	piece.position = at
	parent.add_child(piece)
	return piece

func _cue(name: String, _strength: float, _pitch: float) -> void:
	cues.append(name)

func _run() -> void:
	var long_stop := Sequence.capture_stop(Vector3(-3, 0, 0), Vector3(3, 0, 0), Vector3(3, 0, 0), "N", "r")
	_check(is_equal_approx(long_stop.x, 3.0 - 0.56 - 0.66 - 0.025), "long move stops at both feet")
	var adjacent := Sequence.capture_stop(Vector3(-1, 0, 0), Vector3.ZERO, Vector3.ZERO, "Q", "r")
	_check(adjacent.is_equal_approx(Vector3(-1, 0, 0)), "adjacent stop stays on move")
	var passant := Sequence.capture_stop(Vector3(-2, 0, -2), Vector3.ZERO, Vector3(0, 0, -1), "P", "p")
	_check(absf(Vector2(passant.x, passant.z + 1.0).length() - 1.145) < 0.0001, "en passant uses victim square")
	var board := Node3D.new()
	root.add_child(board)
	var actor := _piece("Q", Vector3(-2, 0.015, 0), board)
	var victim := _piece("q", Vector3(1, 0.015, 0), board)
	var rook := _piece("R", Vector3(-3, 0.015, -3), board)
	var promoted := _piece("N", Vector3(1, 0.015, 0), board)
	promoted.hide()
	var king := _piece("k", Vector3(2, 0.015, 2), board)
	var attacker := _piece("B", Vector3(-1, 0.015, -1), board)
	var neighbor := _piece("p", Vector3(0, 0.015, 1), board)
	var far := _piece("p", Vector3(3, 0.015, 3), board)
	var pieces := [actor, victim, rook, promoted, king, attacker, neighbor, far]
	var original := {}
	for piece: Node3D in pieces:
		original[piece] = [piece.transform, piece.visible]
	var seq := Sequence.new()
	board.add_child(seq)
	seq.cue.connect(_cue)
	var base := {"actor": actor, "victim": victim, "source": actor.position,
		"target": victim.position, "capture_position": victim.position, "attacker_symbol": "Q",
		"victim_symbol": "q", "colors": PackedColorArray([Color.GOLD, Color.AQUAMARINE]),
		"occupied": PackedVector3Array([rook.position, king.position, attacker.position, neighbor.position, far.position]),
		"background_pieces": [neighbor, far], "camera_position": Vector3(4, 9, 12)}
	for kind: String in ["capture", "castle", "promotion", "mate"]:
		var data := base.duplicate()
		if kind == "castle":
			data.victim = null
			data.rook = rook
			data.rook_source = rook.position
			data.rook_target = Vector3(-1, 0.015, -3)
		if kind == "promotion" or kind == "mate":
			data.promoted = promoted
			data.promotion_symbol = "N"
		if kind == "mate":
			data.mated_king = king
			data.attacker = attacker
			data.attack_position = attacker.position
			data.king_position = king.position
		cues.clear()
		seq.setup(kind, data)
		if kind != "castle":
			seq.sample(0.52)
			var guard: Node3D = seq.guardian
			var foe: Node3D = seq.auxiliary
			var separation := Vector2(guard.position.x - foe.position.x, guard.position.z - foe.position.z).length()
			_check(separation + 0.0001 >= 0.66 * guard.scale.x + 0.66 * foe.scale.x,
				kind + " feet do not overlap at contact")
		seq.sample(0.65)
		_check(not victim.visible if kind != "castle" else victim.visible, kind + " victim visibility")
		_check(neighbor.scale.x < 0.2 and far.scale.x < 1.0, kind + " background staging")
		var guard_transform: Transform3D = seq.guardian.transform
		var cue_count := cues.size()
		seq.sample(0.2)
		seq.sample(0.65)
		_check(seq.guardian.transform.is_equal_approx(guard_transform), kind + " reversible sampling")
		_check(cues.size() == cue_count, kind + " no repeated cues")
		seq.sample(1.0)
		seq.close()
		seq.close()
		for piece: Node3D in pieces:
			var state: Array = original[piece]
			_check(piece.transform.is_equal_approx(state[0]) and piece.visible == state[1], kind + " exact restore " + piece.name)
	var gentle := base.duplicate()
	gentle.gentle = true
	seq.setup("capture", gentle)
	seq.sample(0.6)
	_check(not victim.visible and actor.position.is_equal_approx(base.target), "reduced motion")
	seq.close()
	board.free()
	print("CLOCKWORK ARTIST failures=", failures)
	quit(1 if failures else 0)
