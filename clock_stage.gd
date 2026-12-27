extends "res://craft_stage.gd"


func build_foot(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	var r := 0.347 if symbol.to_lower() in ["r", "k"] else 0.315
	_lathe(model, [[0, 0], [r * 0.92, 0], [r, 0.031], [r, 0.064], [r * 0.89, 0.088],
		[r * 0.88, 0.129], [0.230, 0.17], [0.215, 0.191]], body, 20)
	torus(model, r * 0.92, 0.014, trim, Vector3.UP * 0.083)
	for i in range(8):
		var angle := TAU * i / 8.0
		var stud := _detail_box(model, Vector3(sin(angle), 0.0, cos(angle)) * r * 0.90 + Vector3.UP * 0.062,
			Vector3(0.066, 0.056, 0.061), trim, angle)
		stud.rotation.z = 0.13


func _pawn(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.22, 0.167], [0.176, 0.259], [0.110, 0.338], [0.112, 0.482],
		[0.165, 0.517], [0.143, 0.565], [0.0, 0.567]], body, 18)
	var cap := _pivot(model, "Antrieb", Vector3.UP * 0.548)
	_ball(cap, 0.119, 0.203, body, Vector3.UP * 0.07)
	var drive := _wheel(model, Vector3(0, 0.57, 0.103), 0.119, 11, trim, _accent(trim))
	drive.name = "Taktwerk"


func _knight(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.212, 0.177], [0.198, 0.231], [0.229, 0.285], [0.178, 0.351], [0.0, 0.367]], body, 18)
	var frame := _pivot(model, "Antrieb", Vector3.UP * 0.329)
	var outline := PackedVector2Array([Vector2(-0.206, 0.015), Vector2(-0.242, 0.204), Vector2(-0.191, 0.403),
		Vector2(-0.112, 0.487), Vector2(-0.118, 0.608), Vector2(-0.019, 0.552), Vector2(0.058, 0.610),
		Vector2(0.128, 0.472), Vector2(0.207, 0.406), Vector2(0.321, 0.318), Vector2(0.275, 0.217),
		Vector2(0.123, 0.272), Vector2(0.092, 0.145), Vector2(0.162, 0.008)])
	shape(frame, _relief(outline, 0.111, Vector2(0, 0.33), 0.033), body, Vector3.ZERO)
	for side: float in [-1, 1]:
		_wheel(frame, Vector3(-0.052, 0.251, side * 0.126), 0.112, 12, trim, body)
		_ball(frame, 0.028, 0.046, _accent(trim), Vector3(0.120, 0.424, side * 0.117))
		var brace := _detail_box(frame, Vector3(-0.097, 0.134, side * 0.116), Vector3(0.091, 0.23, 0.036), trim)
		brace.rotation.z = -0.32


func _bishop(model: Node3D, body: Material, trim: Material) -> void:
	_lathe(model, [[0.218, 0.174], [0.142, 0.25], [0.104, 0.397], [0.101, 0.546],
		[0.156, 0.575], [0.163, 0.624], [0.0, 0.631]], body, 18)
	var frame := _pivot(model, "Antrieb", Vector3.UP * 0.601)
	for side: float in [-1, 1]:
		var arch := _detail_box(frame, Vector3(side * 0.108, 0.171, 0), Vector3(0.063, 0.338, 0.141), body)
		arch.rotation.z = side * 0.38
	_detail_box(frame, Vector3.UP * 0.340, Vector3(0.124, 0.077, 0.146), trim)
	_wheel(frame, Vector3(0, 0.144, 0.083), 0.115, 10, trim, _accent(trim))
	_ball(frame, 0.054, 0.092, _accent(trim), Vector3.UP * 0.300)


func _rook(model: Node3D, body: Material, trim: Material) -> void:
	_detail_box(model, Vector3.UP * 0.365, Vector3(0.423, 0.392, 0.426), body)
	_detail_box(model, Vector3.UP * 0.257, Vector3(0.481, 0.089, 0.466), trim)
	var rim := _pivot(model, "Antrieb", Vector3.UP * 0.602)
	_detail_box(rim, Vector3.ZERO, Vector3(0.525, 0.101, 0.525), body)
	for x: float in [-1, 1]:
		for z: float in [-1, 1]:
			_detail_box(rim, Vector3(x * 0.175, 0.107, z * 0.176), Vector3(0.143, 0.153, 0.142), body)
			_ball(rim, 0.035, 0.049, trim, Vector3(x * 0.175, 0.187, z * 0.176))
	var geared := _wheel(model, Vector3(0, 0.425, 0.222), 0.156, 14, trim, body)
	geared.name = "Taktwerk"


func _crown(model: Node3D, body: Material, trim: Material, king: bool) -> void:
	var shoulder := 0.74 if king else 0.672
	_lathe(model, [[0.235, 0.176], [0.185, 0.249], [0.151, 0.353], [0.126, 0.51],
		[0.150, 0.59], [0.226, shoulder], [0.205, shoulder + 0.072], [0, shoulder + 0.073]], body, 22)
	torus(model, 0.209, 0.018, trim, Vector3.UP * (shoulder + 0.039))
	var head := _pivot(model, "Antrieb", Vector3.UP * (shoulder + 0.073))
	if king:
		_detail_box(head, Vector3.UP * 0.093, Vector3(0.32, 0.179, 0.225), body)
		_detail_box(head, Vector3.UP * 0.228, Vector3(0.084, 0.243, 0.083), trim)
		_detail_box(head, Vector3.UP * 0.302, Vector3(0.296, 0.079, 0.089), trim)
		var escapement := _wheel(model, Vector3(0, 0.646, 0.188), 0.136, 13, trim, body)
		escapement.name = "Taktwerk"
		_jewel_crest(model, Vector3(0, shoulder + 0.142, 0.130), Vector3(0.079, 0.086, 0.034), trim)
	else:
		for i in range(6):
			var angle := TAU * i / 6.0
			var out := Vector3(sin(angle), 0.0, cos(angle))
			var hinge := _detail_box(head, out * 0.197 + Vector3.UP * 0.119, Vector3(0.088, 0.234, 0.080), body, angle)
			hinge.rotation.x = 0.24
			_ball(head, 0.048, 0.081, trim, out * 0.215 + Vector3.UP * 0.236)
		_wheel(head, Vector3(0, 0.123, 0.076), 0.108, 11, trim, _accent(trim))


func decorate_board(inlay: Material) -> void:
	super.decorate_board(inlay)
	var dark := metal(Color("#453631"))
	for direction in range(4):
		var side := _pivot(board_meshes, "Räderkasten%d" % direction, Vector3.ZERO)
		side.rotation.y = TAU * direction / 4.0
		for x: float in [-2.84, 0.0, 2.84]:
			_detail_box(side, Vector3(x, -0.346, 4.687), Vector3(0.92, 0.24, 0.045), dark)
			_wheel(side, Vector3(x - 0.066, -0.32, 4.726), 0.13, 10, inlay, dark)
			_wheel(side, Vector3(x + 0.121, -0.371, 4.719), 0.084, 8, inlay, dark)

