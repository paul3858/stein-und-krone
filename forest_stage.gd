extends "res://chess_stage.gd"

const ForestPiece = preload("res://forest_piece.gd")
const Forest = preload("res://forest_meshes.gd")

var leaf_mesh: ArrayMesh
var side_leaves: Array[ShaderMaterial] = []


func _ready() -> void:
	leaf_mesh = Forest.leaf()
	side_leaves = [Forest.foliage(Color("#699642")), Forest.foliage(Color("#c77a46"))]
	super._ready()


func surface_material(color: Color, grain: float, roughness: float, relief: float, planar := false) -> Material:
	return Forest.wood(color, grain, roughness, relief, planar)


func trim_material(color: Color) -> Material:
	return Forest.wood(color, 18.0, 0.48)


func piece_model() -> StonePiece:
	return ForestPiece.new()


func build_foot(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	var radius := 0.345 if symbol.to_lower() in ["r", "k"] else 0.295
	_lathe(model, [[0, 0], [radius * 0.90, 0], [radius, 0.035], [radius * 0.97, 0.074],
		[radius * 0.84, 0.126], [0.222, 0.152], [0.207, 0.185]], body, 15)
	torus(model, radius * 0.94, 0.017, trim, Vector3(0, 0.061, 0))


func _pawn(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.223, 0.168], [0.173, 0.227], [0.102, 0.367], [0.113, 0.427],
		[0.161, 0.483], [0.116, 0.517]], body, 14)
	var head := _pivot(model, "Head", Vector3(0, 0.51, 0))
	_lathe(head, [[0.093, 0.0], [0.143, 0.05], [0.139, 0.098], [0.097, 0.179],
		[0.032, 0.223], [0.0, 0.221]], trim, 11)
	torus(model, 0.143, 0.021, body, Vector3(0, 0.473, 0))


func _rook(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.24, 0.147], [0.278, 0.217], [0.243, 0.299], [0.219, 0.394],
		[0.227, 0.538], [0.257, 0.595], [0.279, 0.677], [0.249, 0.710],
		[0.173, 0.707], [0.139, 0.630], [0.0, 0.620]], body, 13)
	for index in range(5):
		var angle := TAU * index / 5.0
		var direction := Vector3(sin(angle), 0.0, cos(angle))
		_twig(model, [direction * 0.28 + Vector3.UP * 0.105, direction * 0.248 + Vector3.UP * 0.329,
			direction * 0.238 + Vector3.UP * 0.566], [0.047, 0.036, 0.013], trim)
	var battlements := _pivot(model, "Battlements", Vector3.ZERO)
	for index in range(4):
		var angle := TAU * index / 4.0 + 0.50
		var limb := _pivot(battlements, "Stump%d" % index,
			Vector3(sin(angle) * 0.212, 0.705, cos(angle) * 0.212))
		limb.rotation.y = angle
		_twig(limb, [Vector3(0, -0.052, 0), Vector3(0.026, 0.049, 0.026), Vector3(-0.02, 0.143, 0.053)],
			[0.080, 0.072, 0.040], trim)
		_ball(limb, 0.039, 0.028, body, Vector3(-0.02, 0.142, 0.053))


func _knight(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.210, 0.172], [0.172, 0.23], [0.238, 0.304], [0.189, 0.352], [0, 0.363]], body, 17)
	var outline := PackedVector2Array([
		Vector2(-0.183, 0.31), Vector2(-0.244, 0.437), Vector2(-0.286, 0.610),
		Vector2(-0.233, 0.731), Vector2(-0.163, 0.809), Vector2(-0.124, 0.955),
		Vector2(-0.022, 0.877), Vector2(0.110, 0.908), Vector2(0.187, 0.805),
		Vector2(0.225, 0.704), Vector2(0.357, 0.611), Vector2(0.299, 0.544),
		Vector2(0.177, 0.579), Vector2(0.092, 0.653), Vector2(0.124, 0.483), Vector2(0.232, 0.31),
	])
	var head := _pivot(model, "Head", Vector3(0, 0.35, 0))
	shape(head, _relief(outline, 0.126, Vector2(0.008, 0.625), 0.032), body, Vector3(0, -0.35, 0))
	for side: float in [-1, 1]:
		_ball(head, 0.021, 0.034, trim, Vector3(0.113, 0.436, side * 0.118))
		for index in range(4):
			var y := 0.15 + index * 0.092
			_twig(head, [Vector3(-0.094, y + 0.093, side * 0.114),
				Vector3(-0.172, y + 0.023, side * 0.125), Vector3(-0.229 + index * 0.012, y - 0.047, side * 0.088)],
				[0.012, 0.024, 0.004], trim)


func _bishop(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.215, 0.171], [0.154, 0.231], [0.117, 0.339], [0.097, 0.484],
		[0.151, 0.544], [0.151, 0.577], [0.109, 0.628], [0.068, 0.660]], body, 13)
	var lower := _pivot(model, "LowerRing", Vector3(0, 0.548, 0))
	_twig(lower, [Vector3(-0.18, -0.02, 0), Vector3(-0.027, 0.004, 0.148), Vector3(0.157, 0.048, 0.041)],
		[0.015, 0.028, 0.008], trim)
	var upper := _pivot(model, "UpperRing", Vector3(0, 0.613, 0))
	var bud := PackedVector2Array([Vector2(-0.073, -0.021), Vector2(-0.142, 0.101), Vector2(-0.091, 0.209),
		Vector2(0.055, 0.373), Vector2(0.084, 0.275), Vector2(0.161, 0.193),
		Vector2(0.122, 0.085), Vector2(0.027, -0.022)])
	shape(upper, _relief(bud, 0.117, Vector2(0.0, 0.14), 0.026), body, Vector3.ZERO)
	for side: float in [-1, 1]:
		_twig(upper, [Vector3(-0.068, 0.102, side * 0.10), Vector3(0.02, 0.161, side * 0.119),
			Vector3(0.108, 0.189, side * 0.079)], [0.011, 0.019, 0.006], trim)


func _crown(model: Node3D, body: Material, trim: Material, king: bool) -> void:
	if king:
		_lathe(model, [[0.234, 0.169], [0.233, 0.235], [0.166, 0.361], [0.130, 0.509],
			[0.160, 0.602], [0.213, 0.668], [0.194, 0.723], [0.217, 0.802],
			[0.173, 0.886], [0.112, 0.944], [0, 0.944]], body, 15)
		for direction: float in [-1, 1]:
			_twig(model, [Vector3(direction * 0.230, 0.218, 0.083), Vector3(direction * 0.143, 0.387, 0.085),
				Vector3(direction * 0.144, 0.553, 0.05), Vector3(direction * 0.225, 0.715, 0.032),
				Vector3(direction * 0.173, 0.884, 0.015)], [0.054, 0.048, 0.035, 0.028, 0.010], trim)
		_twig(model, [Vector3(0, 0.879, 0), Vector3(-0.016, 1.028, 0.018), Vector3(0.018, 1.220, 0)],
			[0.066, 0.048, 0.025], trim)
		_twig(model, [Vector3(-0.170, 1.134, 0), Vector3(-0.077, 1.081, 0), Vector3(0.066, 1.079, 0),
			Vector3(0.173, 1.139, 0)], [0.030, 0.038, 0.037, 0.022], trim)
		var end := _ball_rivet(model, 0.071, 0.034, body, Vector3(0, 0.790, 0.183))
		end.rotation_degrees.x = 90
	else:
		_lathe(model, [[0.217, 0.174], [0.175, 0.223], [0.110, 0.388], [0.095, 0.503],
			[0.112, 0.595], [0.190, 0.657], [0.215, 0.711], [0.179, 0.754], [0.116, 0.708],
			[0.0, 0.696]], body, 16)
		var twigs := _pivot(model, "CrownPetals", Vector3.ZERO)
		for index in range(6):
			var angle := TAU * index / 6.0
			var branch := _pivot(twigs, "Twig%d" % index, Vector3(sin(angle) * 0.17, 0.765, cos(angle) * 0.17))
			branch.rotation.y = angle
			var height := 0.225 + 0.034 * (index % 2)
			_twig(branch, [Vector3(0, -0.071, 0), Vector3(-0.026, 0.044, 0.070),
				Vector3(0.017, 0.142, 0.118), Vector3(0.018, height, 0.086)],
				[0.050, 0.043, 0.030, 0.008], trim)
			_twig(branch, [Vector3(-0.02, 0.057, 0.063), Vector3(-0.067, 0.102, 0.087),
				Vector3(-0.131, 0.143, 0.132)], [0.031, 0.022, 0.006], body)


func _twig(parent: Node3D, line: PackedVector3Array, radii: PackedFloat32Array, material: Material) -> void:
	shape(parent, Forest.branch(line, radii, 7), material, Vector3.ZERO)


func _ball_rivet(parent: Node3D, radius: float, height: float, material: Material, point: Vector3) -> MeshInstance3D:
	var cap := SphereMesh.new()
	cap.radius = radius
	cap.height = height
	cap.radial_segments = 12
	cap.rings = 6
	return shape(parent, cap, material, point)


func finish_model(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	OriginalRelief.decorate(model, symbol, trim, "forest")
	var side := 0 if symbol == symbol.to_upper() else 1
	var roots := _pivot(model, "Roots", Vector3.ZERO)
	var leaves := _pivot(model, "Leaves", Vector3.ZERO)
	var points := {
		"p": [Vector3(-0.10, 0.48, 0.13), Vector3(0.15, 0.54, 0.07)],
		"n": [Vector3(-0.18, 0.65, -0.11), Vector3(0.18, 0.59, -0.14), Vector3(0, 0.72, -0.17)],
		"b": [Vector3(-0.13, 0.73, 0.06), Vector3(0.13, 0.76, 0.04)],
		"r": [Vector3(-0.16, 0.60, 0.18), Vector3(0.17, 0.58, -0.16), Vector3(0.19, 0.58, 0.05)],
		"q": [Vector3(-0.21, 0.82, 0.04), Vector3(0.21, 0.82, -0.04), Vector3(0, 0.90, 0.13)],
		"k": [Vector3(-0.10, 0.84, 0.08), Vector3(0.10, 0.84, 0.06), Vector3(0.10, 0.93, -0.08)],
	}
	for index in range(5):
		var angle := TAU * index / 5.0 + 0.31
		var route := Vector3(cos(angle), 0, sin(angle))
		var reach := 0.38 if symbol.to_lower() in ["r", "k"] else 0.31
		var tip := route * (reach + float(index % 2) * 0.032) + Vector3.UP * 0.025
		var twist := Vector3(-route.z, 0, route.x) * 0.036
		var mesh := Forest.branch([route * 0.18 + Vector3.UP * 0.22, route * 0.26 + Vector3.UP * 0.105, tip + twist],
			[0.031, 0.028, 0.006], 6)
		shape(roots, mesh, trim, Vector3.ZERO)
		if index % 2 == 0:
			var bud := route * (reach - 0.032) + Vector3.UP * 0.056
			var fork := Forest.branch([bud, bud + twist * 0.94 + Vector3.UP * 0.025,
				tip + twist * 1.44 + Vector3.UP * 0.012], [0.015, 0.012, 0.004], 5)
			shape(roots, fork, body, Vector3.ZERO)
	var glyph: Array = points[symbol.to_lower()]
	for index in range(glyph.size()):
		var leaf: MeshInstance3D = shape(leaves, leaf_mesh, side_leaves[side], glyph[index])
		var outer := -1.0 if index % 2 == 0 else 1.0
		leaf.rotation_degrees = Vector3(18.0 + float(index) * 16.0, 24.0 * outer, 36.0 * outer)
		leaf.scale = Vector3.ONE * (0.20 if symbol.to_lower() in ["q", "k"] else 0.17)
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func decorate_board(inlay: Material) -> void:
	var bark := Forest.wood(Color("#694929"), 13.0, 0.79)
	for index in range(4):
		var bank := Node3D.new()
		bank.rotation_degrees.y = index * 90.0
		board_meshes.add_child(bank)
		for x: float in [-3.88, 3.88]:
			var joint := shape(bank, beveled_box(Vector3(0.19, 0.015, 0.15), 0.011), inlay, Vector3(x, -0.015, 4.49))
			joint.rotation.y = 0.61 * signf(x)
			for stitch in range(2):
				var slice := shape(bank, beveled_box(Vector3(0.105, 0.022, 0.017), 0.006), bark,
					Vector3(x - (0.18 + 0.13 * stitch) * signf(x), -0.013, 4.468))
				slice.rotation.y = -0.49 * signf(x)
		for offset: float in [-3.34, -0.98, 1.51]:
			var mesh := Forest.branch([
				Vector3(offset, -0.095, 4.67), Vector3(offset + 0.32, 0.048, 4.61),
				Vector3(offset + 0.57, 0.025, 4.54), Vector3(offset + 0.99, -0.021, 4.60)],
				[0.049, 0.052, 0.033, 0.008], 6)
			shape(bank, mesh, bark, Vector3.ZERO)
			var leaf := shape(bank, leaf_mesh, side_leaves[index % 2], Vector3(offset + 0.64, 0.055, 4.57))
			leaf.scale = Vector3.ONE * 0.14
			leaf.rotation_degrees = Vector3(-69, 0, 41)
