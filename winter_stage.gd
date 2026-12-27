extends "res://craft_stage.gd"


func build_foot(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	var r := 0.341 if symbol.to_lower() in ["r", "k"] else 0.308
	_lathe(model, [[0, 0], [r * 0.86, 0], [r, 0.028], [r * 0.99, 0.058], [r * 0.90, 0.084],
		[r * 0.81, 0.118], [0.229, 0.153], [0.21, 0.195]], body, 26)
	torus(model, r * 0.91, 0.011, trim, Vector3.UP * 0.073)
	for petal in range(6):
		var angle := TAU * petal / 6.0
		var leaf := _detail_box(model, Vector3(sin(angle), 0.0, cos(angle)) * r * 0.82 + Vector3.UP * 0.103,
			Vector3(0.054, 0.026, 0.061), trim, angle)
		leaf.rotation.z = PI / 4.0


func _pawn(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.213, 0.175], [0.167, 0.217], [0.104, 0.326], [0.095, 0.405],
		[0.125, 0.473], [0.168, 0.513], [0.120, 0.552], [0.0, 0.551]], body, 24)
	torus(model, 0.164, 0.011, trim, Vector3.UP * 0.515)
	var bud := _pivot(model, "Antrieb", Vector3.UP * 0.526)
	_lathe(bud, [[0.092, 0.0], [0.122, 0.054], [0.125, 0.108], [0.089, 0.159],
		[0.041, 0.209], [0.0, 0.242]], body, 22)
	_ball(bud, 0.043, 0.070, _accent(trim), Vector3(0, 0.096, 0.119))


func _knight(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.209, 0.175], [0.194, 0.23], [0.214, 0.271], [0.161, 0.338], [0.0, 0.35]], body, 24)
	var crest := _pivot(model, "Antrieb", Vector3.UP * 0.315)
	var outline := PackedVector2Array([Vector2(-0.172, 0.01), Vector2(-0.248, 0.141), Vector2(-0.271, 0.291),
		Vector2(-0.207, 0.429), Vector2(-0.101, 0.522), Vector2(-0.134, 0.637), Vector2(-0.041, 0.573),
		Vector2(0.016, 0.605), Vector2(0.118, 0.487), Vector2(0.174, 0.422), Vector2(0.322, 0.359),
		Vector2(0.325, 0.288), Vector2(0.246, 0.265), Vector2(0.128, 0.328), Vector2(0.102, 0.247),
		Vector2(0.089, 0.119), Vector2(0.176, 0.016)])
	shape(crest, _relief(outline, 0.103, Vector2(0, 0.33), 0.034), body, Vector3.ZERO)
	for side: float in [-1, 1]:
		_ball(crest, 0.020, 0.039, _accent(trim), Vector3(0.103, 0.443, side * 0.10))
		for curl in range(3):
			var blade := _gem(crest, Vector3(-0.184 + curl * 0.024, 0.173 + curl * 0.119, side * 0.095),
				0.056, 0.164, trim, 5)
			blade.rotation.z = 0.78 - curl * 0.17


func _bishop(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.209, 0.173], [0.17, 0.234], [0.104, 0.37], [0.086, 0.505],
		[0.128, 0.573], [0.166, 0.615], [0.138, 0.651], [0.0, 0.65]], body, 28)
	torus(model, 0.151, 0.012, trim, Vector3.UP * 0.61)
	var mitre := _pivot(model, "Antrieb", Vector3.UP * 0.626)
	var lens := PackedVector2Array([Vector2(-0.109, 0), Vector2(-0.15, 0.10), Vector2(-0.127, 0.206),
		Vector2(-0.053, 0.311), Vector2(0.049, 0.397), Vector2(0.119, 0.273),
		Vector2(0.14, 0.17), Vector2(0.09, 0.041)])
	shape(mitre, _relief(lens, 0.098, Vector2(0, 0.145), 0.033), body, Vector3.ZERO)
	var frost := _detail_box(mitre, Vector3(-0.003, 0.228, 0.111), Vector3(0.124, 0.018, 0.021), trim)
	frost.rotation.z = 0.55
	_ball(mitre, 0.031, 0.058, _accent(trim), Vector3(0.040, 0.302, 0.075))


func _rook(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.248, 0.174], [0.239, 0.28], [0.189, 0.409], [0.194, 0.567],
		[0.233, 0.632], [0.259, 0.677], [0.233, 0.711], [0.176, 0.691], [0.163, 0.608], [0, 0.595]], body, 24)
	var rim := _pivot(model, "Antrieb", Vector3.UP * 0.665)
	for slot in range(4):
		var angle := TAU * slot / 4.0 + PI * 0.25
		var dir := Vector3(sin(angle), 0, cos(angle))
		_detail_box(rim, dir * 0.202 + Vector3.UP * 0.089, Vector3(0.157, 0.169, 0.124), body, angle)
		_detail_box(rim, dir * 0.204 + Vector3.UP * 0.161, Vector3(0.179, 0.042, 0.143), trim, angle)
		var rib := _detail_box(model, dir * 0.192 + Vector3.UP * 0.442, Vector3(0.039, 0.237, 0.030), trim, angle)
		rib.rotation.x = -0.063


func _crown(model: Node3D, body: Material, trim: Material, king: bool) -> void:
	var neck := 0.757 if king else 0.674
	_lathe(model, [[0.228, 0.174], [0.177, 0.269], [0.113, 0.431], [0.095, 0.545],
		[0.153, 0.629], [0.196, neck], [0.177, neck + 0.056], [0, neck + 0.076]], body, 28)
	torus(model, 0.182, 0.011, trim, Vector3.UP * (neck + 0.022))
	var head := _pivot(model, "Antrieb", Vector3.UP * (neck + 0.07))
	if king:
		_lathe(head, [[0.144, 0], [0.173, 0.063], [0.163, 0.129], [0.104, 0.189], [0.046, 0.234]], body, 24)
		_detail_box(head, Vector3.UP * 0.278, Vector3(0.085, 0.242, 0.091), trim)
		_detail_box(head, Vector3.UP * 0.322, Vector3(0.252, 0.071, 0.078), trim)
		_jewel_crest(model, Vector3(0, neck + 0.17, 0.164), Vector3(0.082, 0.089, 0.032), trim)
	else:
		for i in range(7):
			var angle := TAU * i / 7.0
			var radial := Vector3(sin(angle), 0, cos(angle))
			var petal := _gem(head, radial * 0.187 + Vector3.UP * 0.143, 0.078, 0.265, body, 6)
			petal.rotation = Vector3(radial.z * 0.33, angle, -radial.x * 0.33)
			_ball(head, 0.026, 0.049, trim, radial * 0.223 + Vector3.UP * 0.259)
		_ball(head, 0.097, 0.186, _accent(trim), Vector3.UP * 0.134)


func decorate_board(inlay: Material) -> void:
	super.decorate_board(inlay)
	var frost := _core(Color("#afdbdf"))
	var flake := beveled_box(Vector3(0.148, 0.012, 0.022), 0.004)
	for x: float in [-4.56, 4.56]:
		for z: float in [-4.55, 4.55]:
			for spoke in range(3):
				shape(board_meshes, flake, frost, Vector3(x, -0.008, z)).rotation.y = PI * spoke / 3.0

