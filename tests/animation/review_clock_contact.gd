extends SceneTree
## Unabhängige Prüfung der tatsächlichen Sockelgeometrie und ihrer Bewegung.

const Sequence = preload("res://clockwork_sequence.gd")
const Guardians = preload("res://clockwork_guardians.gd")

class Piece extends Node3D:
	var symbol := "P"

var failures := 0
var samples := 0
var radii := {}

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		if failures <= 20:
			push_error("CLOCK CONTACT REVIEW: " + label)

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func _mesh_radius(model: Node3D) -> float:
	var socket := model.get_node("Sockel") as Node3D
	var radius := 0.0
	for child: Node in socket.get_children():
		var instance := child as MeshInstance3D
		if instance == null or instance.mesh == null:
			continue
		for surface in range(instance.mesh.get_surface_count()):
			var vertices: PackedVector3Array = instance.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for vertex: Vector3 in vertices:
				var point := socket.transform * (instance.transform * vertex)
				radius = maxf(radius, Vector2(point.x, point.z).length())
	return radius

func _piece(symbol: String, point: Vector3) -> Piece:
	var piece := Piece.new()
	piece.symbol = symbol
	piece.position = point
	root.add_child(piece)
	return piece

func _effective_radius(model: Node3D, symbol: String) -> float:
	var socket := model.get_node("Sockel") as Node3D
	var basis := socket.global_transform.basis
	return float(radii[symbol]) * maxf(basis.x.length(), basis.z.length())

func _scenario(attacker_symbol: String, victim_symbol: String, source: Vector3,
		target: Vector3, victim_at: Vector3, label: String) -> void:
	var halt := Sequence.capture_stop(source, target, victim_at, attacker_symbol, victim_symbol)
	var path := target - source
	path.y = 0.0
	var offset := halt - source
	offset.y = 0.0
	var along := offset.dot(path.normalized())
	_check(along >= -0.0001 and along <= path.length() + 0.0001, label + " Halt auf Zugweg")
	_check((offset - path.normalized() * along).length() < 0.0002, label + " Halt auf Zuglinie")
	var actor := _piece(attacker_symbol, source)
	var victim := _piece(victim_symbol, victim_at)
	var actor_pose := actor.transform
	var victim_pose := victim.transform
	var sequence = Sequence.new()
	root.add_child(sequence)
	sequence.setup("capture", {"actor": actor, "victim": victim, "attacker": actor,
		"source": source, "target": target, "capture_position": victim_at,
		"attacker_symbol": attacker_symbol, "victim_symbol": victim_symbol})
	for frame in range(201):
		var p := float(frame) / 200.0
		sequence.sample(p)
		samples += 1
		if p >= 0.76 and p <= 0.78 and sequence.guardian.visible:
			_check(sequence.guardian.scale.x >= 0.90, "%s Angreifer behält nach Auflösung seine Größe bei p=%.3f" % [label, p])
		if not sequence.guardian.visible or not sequence.auxiliary.visible:
			continue
		var a := _effective_radius(sequence.guardian, attacker_symbol)
		var b := _effective_radius(sequence.auxiliary, victim_symbol)
		var separation := _flat(sequence.guardian.global_position, sequence.auxiliary.global_position)
		_check(separation + 0.006 >= a + b, "%s p=%.3f Abstand %.4f, Radien %.4f + %.4f" % [label, p, separation, a, b])
	sequence.close()
	sequence.close()
	_check(actor.transform.is_equal_approx(actor_pose) and actor.visible, label + " Angreifer zurückgesetzt")
	_check(victim.transform.is_equal_approx(victim_pose) and victim.visible, label + " Opfer zurückgesetzt")
	sequence.free()
	actor.free()
	victim.free()

func _run() -> void:
	var colors := PackedColorArray([Color("#d0a669"), Color("#fff0c8")])
	for symbol: String in ["P", "N", "B", "R", "Q", "K", "p", "n", "b", "r", "q", "k"]:
		var model = Guardians.create(symbol, colors)
		root.add_child(model)
		var actual := _mesh_radius(model)
		radii[symbol] = actual
		_check(absf(actual - Sequence.base_radius(symbol)) < 0.003, "%s Meshradius %.4f" % [symbol, actual])
		model.free()
	var source := Vector3(0, 0.015, 0)
	for attacker: String in ["P", "N", "B", "R", "Q", "K"]:
		for victim: String in ["q", "r"]:
			for distance: Vector3 in [Vector3(1, 0, 0), Vector3(4, 0, 0), Vector3(3, 0, -3)]:
				var target := source + distance
				_scenario(attacker, victim, source, target, target, "%s/%s %s" % [attacker, victim, distance])
	_scenario("P", "p", source, source + Vector3(1, 0, 1), source + Vector3(1, 0, 0), "En passant rechts")
	_scenario("p", "P", source, source + Vector3(-1, 0, -1), source + Vector3(-1, 0, 0), "En passant links")
	print("CLOCK CONTACT samples=", samples, " failures=", failures)
	quit(1 if failures else 0)
