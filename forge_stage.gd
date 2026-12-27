extends "res://craft_stage.gd"


func build_foot(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	var r := 0.35 if symbol.to_lower() in ["r", "k"] else 0.317
	_lathe(model, [[0, 0], [r * 0.94, 0], [r, 0.039], [r, 0.086], [r * 0.91, 0.104],
		[r * 0.85, 0.137], [0.218, 0.17], [0.211, 0.195]], body, 10)
	_lathe(model, [[r * 0.91, 0.093], [r * 0.92, 0.109]], trim, 10)
	for side in range(5):
		var angle := TAU * side / 5.0
		_ball(model, 0.032, 0.034, trim, Vector3(sin(angle), 0.0, cos(angle)) * r * 0.78 + Vector3.UP * 0.131)


func _pawn(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.217, 0.172], [0.182, 0.259], [0.121, 0.411], [0.167, 0.462],
		[0.168, 0.511], [0.0, 0.511]], body, 10)
	var head := _pivot(model, "Antrieb", Vector3(0, 0.53, 0))
	_ball(head, 0.142, 0.29, body, Vector3.UP * 0.070)
	_lathe(head, [[0.134, 0.056], [0.147, 0.069], [0.139, 0.094]], trim, 10)
	_detail_box(head, Vector3(0, 0.095, 0.134), Vector3(0.083, 0.025, 0.022), _accent(trim))


func _knight(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.208, 0.177], [0.22, 0.238], [0.197, 0.341], [0, 0.359]], trim, 10)
	var frame := _pivot(model, "Antrieb", Vector3(0, 0.33, 0))
	var outline := PackedVector2Array([Vector2(-0.219, 0.02), Vector2(-0.258, 0.20), Vector2(-0.23, 0.35),
		Vector2(-0.119, 0.53), Vector2(-0.14, 0.626), Vector2(-0.034, 0.583), Vector2(0.039, 0.64),
		Vector2(0.112, 0.50), Vector2(0.183, 0.417), Vector2(0.336, 0.304), Vector2(0.295, 0.209),
		Vector2(0.186, 0.224), Vector2(0.137, 0.286), Vector2(0.118, 0.161), Vector2(0.221, 0.019)])
	shape(frame, _relief(outline, 0.125, Vector2(0, 0.32), 0.033), body, Vector3.ZERO)
	for side: float in [-1, 1]:
		var cheek := _detail_box(frame, Vector3(-0.025, 0.243, side * 0.123), Vector3(0.19, 0.11, 0.032), trim)
		cheek.rotation.z = 0.58
		_ball(frame, 0.027, 0.054, _accent(trim), Vector3(0.105, 0.411, side * 0.112))
		for seam in range(3):
			var plate := _detail_box(frame, Vector3(-0.203 + seam * 0.015, 0.13 + seam * 0.095, side * 0.075),
				Vector3(0.13, 0.063, 0.091), trim)
			plate.rotation.z = 0.53


func _bishop(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.223, 0.177], [0.17, 0.255], [0.111, 0.454], [0.132, 0.531],
		[0.165, 0.584], [0.144, 0.613], [0, 0.624]], body, 10)
	torus(model, 0.156, 0.019, trim, Vector3.UP * 0.565)
	var mitre := _pivot(model, "Antrieb", Vector3.UP * 0.60)
	_lathe(mitre, [[0.128, 0], [0.153, 0.09], [0.125, 0.175], [0.075, 0.243], [0, 0.337]], body, 8)
	for side: float in [-1, 1]:
		var slit := _detail_box(mitre, Vector3(0, 0.174, side * 0.124), Vector3(0.082, 0.022, 0.027), _accent(trim))
		slit.rotation.z = 0.68


func _rook(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.263, 0.168], [0.279, 0.232], [0.235, 0.288], [0.225, 0.510],
		[0.278, 0.58], [0.29, 0.662], [0.218, 0.681], [0.158, 0.544], [0, 0.544]], body, 8)
	var crown := _pivot(model, "Antrieb", Vector3.UP * 0.61)
	for i in range(4):
		var angle := TAU * i / 4.0
		var forward := Vector3(sin(angle), 0.0, cos(angle))
		_detail_box(crown, forward * 0.224 + Vector3.UP * 0.108, Vector3(0.211, 0.21, 0.122), body, angle)
		_detail_box(crown, forward * 0.228 + Vector3.UP * 0.203, Vector3(0.22, 0.054, 0.139), trim, angle)
		_detail_box(model, forward * 0.227 + Vector3.UP * 0.425, Vector3(0.059, 0.16, 0.044), _accent(trim), angle)


func _crown(model: Node3D, body: Material, trim: Material, king: bool) -> void:
	var neck := 0.692 if king else 0.651
	_lathe(model, [[0.228, 0.18], [0.212, 0.29], [0.143, 0.438], [0.124, 0.536],
		[0.16, 0.61], [0.223, neck], [0.215, neck + 0.066], [0.0, neck + 0.073]], body, 12)
	_lathe(model, [[0.225, neck + 0.01], [0.227, neck + 0.039]], trim, 12)
	var head := _pivot(model, "Antrieb", Vector3.UP * (neck + 0.066))
	if king:
		_detail_box(head, Vector3.UP * 0.111, Vector3(0.38, 0.22, 0.284), body)
		_detail_box(head, Vector3.UP * 0.267, Vector3(0.103, 0.25, 0.115), trim)
		_detail_box(head, Vector3.UP * 0.304, Vector3(0.310, 0.083, 0.100), trim)
		_jewel_crest(model, Vector3(0, neck + 0.172, 0.155), Vector3(0.113, 0.103, 0.032), trim)
	else:
		for i in range(6):
			var angle := TAU * i / 6.0
			var distance := Vector3(sin(angle), 0.0, cos(angle))
			var prong := _gem(head, distance * 0.208 + Vector3.UP * 0.126, 0.068, 0.25, body)
			prong.rotation = Vector3(distance.z * 0.27, angle, -distance.x * 0.27)
			_ball(head, 0.030, 0.061, trim, distance * 0.227 + Vector3.UP * 0.252)
		_ball(head, 0.110, 0.207, _accent(trim), Vector3.UP * 0.100)


func decorate_board(inlay: Material) -> void:
	super.decorate_board(inlay)
	var ember := _core(craft.effect.darkened(0.27))
	for side in range(4):
		var edge := _pivot(board_meshes, "Glutfuge%d" % side, Vector3.ZERO)
		edge.rotation.y = TAU * side / 4.0
		for i in range(8):
			var x := i - 3.5
			_detail_box(edge, Vector3(x, -0.307, 4.687), Vector3(0.73, 0.083, 0.040), inlay)
			_detail_box(edge, Vector3(x, -0.301, 4.714), Vector3(0.56, 0.024, 0.025), ember)

