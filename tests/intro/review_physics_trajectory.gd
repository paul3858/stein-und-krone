extends SceneTree
## Samples the authored fall and rebound without relying on wall-clock timing.

const Drops = preload("res://match_intro_drops.gd")
const STYLES := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]

class TestPiece extends Node3D:
	var last_pose := Vector2.ZERO
	func pose(amount: float, intensity: float) -> void:
		last_pose = Vector2(amount, intensity)

class TestPreferences extends RefCounted:
	var intense_lights := true

class TestSkin extends Node:
	var preferences := TestPreferences.new()

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("TRAJECTORY " + label)

func _run() -> void:
	var drops = Drops.new()
	var skin := TestSkin.new()
	drops.skin = skin
	var piece := TestPiece.new()
	var rest := Transform3D(Basis(Vector3.UP, 0.6), Vector3(2.0, 0.12, -3.0))
	for style: String in STYLES:
		drops.skin_id = style
		for i in range(Drops.PIECE_ORDER.size()):
			var symbol: String = Drops.PIECE_ORDER[i]
			var duration: float = Drops.PIECE_DURATIONS[i]
			var contact: float = duration * Drops.CONTACT_FRACTION
			var entry := {"node": piece, "rest": rest, "start": 1.0, "duration": duration,
				"height": 0.5 * 9.81 * contact * contact, "weight": Drops.WEIGHTS[symbol],
				"symbol": symbol, "tilt": 0.15}
			var tag := style + " " + symbol
			piece.show()
			drops.elapsed = 0.9
			drops._drop(entry, true)
			_check(not piece.visible, tag + " hidden before start")
			drops.elapsed = 1.0
			drops._drop(entry, true)
			_check(piece.visible and absf(piece.position.y - rest.origin.y - float(entry.height)) < 0.0001, tag + " initial height")
			drops.elapsed = 1.0 + contact * 0.5
			drops._drop(entry, true)
			_check(absf(piece.position.y - rest.origin.y - float(entry.height) * 0.75) < 0.0001, tag + " ballistic fall")
			drops.elapsed = 1.0 + contact
			drops._drop(entry, true)
			_check(absf(piece.position.y - rest.origin.y) < 0.0001, tag + " contact")
			var restitution := clampf(float(Drops.RESTITUTION[style]) / sqrt(float(entry.weight)), 0.08, 0.27)
			drops.elapsed = 1.0 + contact + contact * restitution
			drops._drop(entry, true)
			var bounce_height := 0.5 * 9.81 * pow(contact * restitution, 2.0)
			_check(absf(piece.position.y - rest.origin.y - bounce_height) < 0.0001, tag + " rebound apex")
			drops.elapsed = 1.0 + duration + 0.001
			drops._drop(entry, true)
			_check(piece.transform.is_equal_approx(rest) and piece.last_pose == Vector2.ZERO, tag + " settles exactly")
	piece.free()
	skin.free()
	drops.free()
	print("PHYSICS TRAJECTORY styles=", STYLES.size(), " types=", Drops.PIECE_ORDER.size(), " failures=", failures)
	quit(1 if failures else 0)
