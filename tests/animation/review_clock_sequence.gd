extends SceneTree
## Prüft temporäre Uhrwerk-Posen, Rückkehr und einmalige Klangsignale.

const Sequence = preload("res://clockwork_sequence.gd")
const Guardians = preload("res://clockwork_guardians.gd")

class Piece extends Node3D:
	var symbol := "P"

var failures := 0
var cues: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("CLOCK SEQUENCE REVIEW: " + label)

func _piece(symbol: String, point: Vector3, visible_now := true) -> Piece:
	var model := Piece.new()
	model.symbol = symbol
	root.add_child(model)
	model.position = point
	model.visible = visible_now
	return model

func _cue(name: String, strength: float, pitch: float) -> void:
	_check(strength >= 0.0 and strength <= 1.0 and pitch > 0.0, "Klangparameter " + name)
	cues.append(name)

func _run() -> void:
	var colors := PackedColorArray([Color("#d0a669"), Color("#fff0c8")])
	var fingerprints := {}
	for symbol: String in ["P", "N", "B", "R", "Q", "K"]:
		var model = Guardians.create(symbol, colors)
		root.add_child(model)
		_check(model.get_child_count() > 0, symbol + " Gelenke")
		var signature := ""
		var pose_before: Array[Transform3D] = []
		for joint: Node3D in model.get_children():
			signature += str(joint.name) + str(joint.position) + str(joint.get_child_count())
			pose_before.append(joint.transform)
		_check(not fingerprints.has(signature), symbol + " eigenständige Form")
		fingerprints[signature] = true
		Guardians.pose(model, 0.25, 0.6, 0.4)
		Guardians.pose(model, 1.0, 0.0, 0.0)
		for index in range(model.get_child_count()):
			_check(model.get_child(index).transform.is_equal_approx(pose_before[index]), symbol + " Pose reversibel")
		model.free()

	var timings: Array[int] = []
	for kind: String in ["capture", "castle", "promotion", "mate"]:
		for symbol: String in ["P", "N", "B", "R", "Q", "K"]:
			var actor := _piece(symbol, Vector3(-2, 0.015, 1))
			var victim := _piece("q" if symbol in ["P", "B", "Q"] else "r", Vector3(1, 0.015, 1))
			var rook := _piece("R", Vector3(-3.5, 0.015, 3.5))
			var promoted := _piece("N", Vector3(1, 0.015, 1), false)
			var king := _piece("k", Vector3(3.5, 0.015, -3.5))
			var background := _piece("p", Vector3(0, 0.015, -1))
			var pieces: Array[Node3D] = [actor, victim, rook, promoted, king, background]
			var originals: Array[Dictionary] = []
			for piece: Node3D in pieces:
				originals.append({"transform": piece.transform, "visible": piece.visible})
			var sequence = Sequence.new()
			root.add_child(sequence)
			cues.clear()
			sequence.cue.connect(_cue)
			var spec := {
				"actor": actor, "victim": victim if kind in ["capture", "mate"] else null,
				"rook": rook if kind == "castle" else null,
				"promoted": promoted if kind == "promotion" else null,
				"mated_king": king if kind == "mate" else null,
				"attacker": actor, "source": actor.position, "target": Vector3(1, 0.015, 1),
				"capture_position": victim.position, "rook_source": rook.position,
				"rook_target": Vector3(2.5, 0.015, 3.5), "king_position": king.position,
				"attacker_symbol": symbol, "victim_symbol": victim.symbol, "promotion_symbol": "N",
				"colors": colors, "intense_lights": symbol != "B", "background_pieces": [background],
			}
			sequence.setup(kind, spec)
			for p: float in [0.04, 0.13, 0.30, 0.52, 0.72, 0.85, 0.96, 1.0]:
				sequence.sample(p)
			var cue_count := cues.size()
			var unique := {}
			for cue: String in cues:
				unique[cue] = true
			_check(unique.size() == cue_count and cue_count >= 5, kind + " " + symbol + " einmalige Signale")
			sequence.sample(0.30)
			sequence.sample(0.96)
			_check(cues.size() == cue_count, kind + " " + symbol + " kein doppelter Klang beim Zurückspulen")
			var started := Time.get_ticks_usec()
			for frame in range(120):
				sequence.sample(float(frame) / 119.0)
			timings.append(Time.get_ticks_usec() - started)
			sequence.close()
			sequence.close()
			_check(not sequence.visible, kind + " " + symbol + " Kulisse verborgen")
			for index in range(pieces.size()):
				_check(pieces[index].transform.is_equal_approx(originals[index].transform) and
					pieces[index].visible == originals[index].visible, kind + " " + symbol + " Wiederherstellung")
			sequence.free()
			for piece: Node3D in pieces:
				piece.free()
	timings.sort()
	print("CLOCK SEQUENCE cases=24 failures=", failures, " 120 samples median us=", timings[timings.size() / 2])
	quit(1 if failures else 0)
