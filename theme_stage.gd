extends "res://craft_stage.gd"

## Sculpted sets share the construction tools and animation pivots.
const Finish = preload("res://ornament_palette.gd")
const THEME_SURFACE = preload("res://theme_surface.gdshader")

# Radius/height profiles. Each set has its own turning, from the base to the collar.
const BODIES := [
	[[0.21,0.18],[0.18,0.25],[0.105,0.37],[0.091,0.46],[0.15,0.51]],
	[[0.22,0.18],[0.20,0.22],[0.13,0.29],[0.10,0.40],[0.17,0.45],[0.17,0.50]],
	[[0.21,0.18],[0.19,0.24],[0.11,0.36],[0.093,0.45],[0.14,0.50]],
	[[0.22,0.18],[0.19,0.24],[0.15,0.31],[0.14,0.44],[0.18,0.49]],
	[[0.21,0.18],[0.16,0.25],[0.095,0.39],[0.105,0.46],[0.15,0.50]]
]
const KNIGHTS := [
	[[-0.19,0.01],[-0.25,0.17],[-0.23,0.34],[-0.13,0.44],[-0.17,0.58],[-0.07,0.52],[-0.025,0.66],[0.06,0.55],[0.13,0.47],[0.23,0.37],[0.34,0.32],[0.31,0.23],[0.20,0.21],[0.13,0.28],[0.08,0.15],[0.17,0.01]],
	[[-0.21,0.01],[-0.23,0.20],[-0.19,0.40],[-0.09,0.49],[-0.08,0.64],[0.01,0.56],[0.08,0.62],[0.14,0.48],[0.24,0.40],[0.35,0.34],[0.32,0.25],[0.21,0.23],[0.12,0.30],[0.06,0.15],[0.18,0.01]],
	[[-0.20,0.01],[-0.26,0.17],[-0.25,0.31],[-0.15,0.47],[-0.12,0.56],[-0.04,0.52],[0.02,0.62],[0.10,0.54],[0.14,0.45],[0.24,0.38],[0.33,0.31],[0.29,0.22],[0.20,0.24],[0.12,0.30],[0.06,0.14],[0.17,0.01]],
	[[-0.20,0.01],[-0.25,0.15],[-0.22,0.32],[-0.12,0.48],[-0.15,0.61],[-0.02,0.55],[0.06,0.60],[0.13,0.46],[0.22,0.39],[0.35,0.32],[0.31,0.22],[0.20,0.20],[0.12,0.29],[0.075,0.14],[0.18,0.01]],
	[[-0.19,0.01],[-0.28,0.17],[-0.24,0.34],[-0.15,0.46],[-0.19,0.62],[-0.06,0.54],[0.005,0.66],[0.08,0.53],[0.14,0.45],[0.23,0.37],[0.36,0.30],[0.30,0.21],[0.20,0.22],[0.13,0.29],[0.06,0.15],[0.17,0.01]]
]
const MITRES := [
	[[-0.11,0],[-0.16,0.10],[-0.13,0.22],[-0.05,0.33],[0.04,0.40],[0.11,0.29],[0.01,0.20],[0.14,0.24],[0.15,0.13],[0.09,0.02]],
	[[-0.11,0],[-0.16,0.12],[-0.10,0.27],[0.02,0.40],[0.12,0.30],[0.015,0.19],[0.15,0.24],[0.15,0.11],[0.09,0]],
	[[-0.11,0],[-0.15,0.11],[-0.12,0.23],[-0.05,0.33],[0.025,0.39],[0.09,0.30],[-0.005,0.18],[0.13,0.24],[0.15,0.10],[0.10,0]],
	[[-0.10,0],[-0.16,0.10],[-0.14,0.24],[-0.03,0.34],[0.03,0.41],[0.12,0.29],[0.00,0.18],[0.14,0.23],[0.16,0.10],[0.09,0]],
	[[-0.11,0],[-0.16,0.10],[-0.13,0.22],[0.00,0.34],[0.09,0.43],[0.13,0.29],[0.005,0.18],[0.14,0.23],[0.14,0.10],[0.09,0]]
]
const ROOK_BODY := [
	[[0.23,0.18],[0.26,0.24],[0.18,0.33],[0.16,0.48],[0.25,0.57],[0.26,0.64],[0.18,0.67],[0.12,0.60]],
	[[0.24,0.18],[0.27,0.23],[0.23,0.29],[0.19,0.40],[0.19,0.51],[0.27,0.59],[0.27,0.65],[0.13,0.65]],
	[[0.24,0.18],[0.26,0.23],[0.21,0.28],[0.17,0.42],[0.18,0.52],[0.25,0.57],[0.28,0.63],[0.23,0.65],[0.13,0.61]],
	[[0.24,0.18],[0.27,0.23],[0.21,0.31],[0.21,0.49],[0.25,0.55],[0.25,0.65],[0.14,0.65]],
	[[0.23,0.18],[0.25,0.24],[0.17,0.34],[0.16,0.49],[0.21,0.55],[0.27,0.64],[0.17,0.67],[0.12,0.60]]
]
const ROYAL := [
	[[0.23,0.18],[0.19,0.27],[0.115,0.40],[0.105,0.52],[0.16,0.60],[0.24,0.66],[0.23,0.71],[0.15,0.74]],
	[[0.23,0.18],[0.20,0.24],[0.13,0.33],[0.11,0.49],[0.14,0.57],[0.24,0.64],[0.24,0.70],[0.18,0.73]],
	[[0.23,0.18],[0.18,0.25],[0.11,0.38],[0.093,0.50],[0.14,0.59],[0.23,0.64],[0.24,0.69],[0.17,0.72]],
	[[0.24,0.18],[0.20,0.26],[0.15,0.36],[0.145,0.52],[0.19,0.58],[0.23,0.63],[0.23,0.70],[0.16,0.73]],
	[[0.23,0.18],[0.17,0.26],[0.105,0.39],[0.10,0.51],[0.14,0.58],[0.24,0.67],[0.22,0.72],[0.14,0.75]]
]

func _variant() -> int:
	return (palette as Finish).ornament

func surface_material(color: Color, grain: float, roughness: float, relief: float, planar := false) -> Material:
	var mat := ShaderMaterial.new()
	mat.shader = THEME_SURFACE
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("accent", craft.effect)
	mat.set_shader_parameter("craft", int(craft.theme))
	mat.set_shader_parameter("motif", _variant())
	mat.set_shader_parameter("detail", grain)
	mat.set_shader_parameter("depth", relief)
	mat.set_shader_parameter("roughness", roughness)
	mat.set_shader_parameter("planar", planar)
	mat.set_shader_parameter("metalness", [0.13, 0.35, 0.08, 0.12, 0.25][_variant()])
	return mat

func _points(raw: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for pair: Array in raw:
		points.append(Vector2(pair[0], pair[1]))
	return points

func build_foot(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	var v := _variant()
	var r := 0.34 if symbol.to_lower() in ["r", "k"] else 0.314
	var sides: int = [24, 12, 32, 8, 6][v]
	_lathe(model, [[0,0],[r*0.91,0],[r,0.030],[r,0.069],[r*0.91,0.09],
		[r*0.88,0.126],[0.225,0.159],[0.205,0.185]], body, sides)
	_lathe(model, [[r*0.985,0.047],[r*1.003,0.052],[r*1.003,0.064],[r*0.98,0.070]], trim, sides)
	_lathe(model, [[r*0.88,0.108],[r*0.90,0.116],[r*0.86,0.125]], trim, sides)
	_radial_inlay(model, r * 0.91, 0.090, trim, _accent(trim), 8)

func _radial_inlay(model: Node3D, radius: float, y: float, trim: Material, accent: Material, count: int) -> void:
	var v := _variant()
	for i in range(count):
		var a := TAU * float(i) / count
		var radial := Vector3(sin(a), 0, cos(a))
		match v:
			0:
				var bud := _gem(model, radial*radius + Vector3.UP*y, 0.031, 0.069, accent, 5)
				bud.rotation = Vector3(radial.z*0.45, a, -radial.x*0.45)
			1:
				_detail_box(model, radial*radius + Vector3.UP*y, Vector3(0.030,0.055,0.029), trim, a)
			2:
				var petal := _detail_box(model, radial*radius + Vector3.UP*y, Vector3(0.045,0.021,0.067), accent, a)
				petal.rotation.z = PI*0.25
			3:
				var seal := _detail_box(model, radial*radius + Vector3.UP*y, Vector3(0.054,0.050,0.024), trim, a)
				seal.rotation.z = PI*0.25
			4:
				var fin := _gem(model, radial*radius + Vector3.UP*y, 0.025, 0.080, accent, 3)
				fin.rotation.z = -0.34

func _pawn(model: Node3D, body: Material, trim: Material) -> void:
	var v := _variant()
	var profile: Array = BODIES[v].duplicate()
	profile.append([0.0,0.50])
	_lathe(model, profile, body, [24,12,32,8,6][v])
	var head := _pivot(model, "Antrieb", Vector3.UP*0.50)
	match v:
		0:
			_lathe(head, [[0.08,0],[0.13,0.04],[0.14,0.11],[0.10,0.18],[0.03,0.22],[0,0.24]], body, 24)
			_gem(head, Vector3(0,0.16,0.075), 0.048, 0.11, _accent(trim), 5)
		1:
			_ball(head, 0.114, 0.23, body, Vector3.UP*0.105)
			var ring := torus(head, 0.124, 0.014, trim, Vector3.UP*0.11)
			ring.rotation.z = 0.57
		2:
			_lathe(head, [[0.10,0],[0.14,0.03],[0.16,0.07],[0.105,0.10],[0.11,0.14],[0.07,0.18],[0,0.22]], body, 32)
			torus(head, 0.15, 0.012, trim, Vector3.UP*0.067)
		3:
			_lathe(head, [[0.09,0],[0.13,0.05],[0.13,0.13],[0.085,0.19],[0,0.22]], body, 8)
			_detail_box(head, Vector3(0,0.105,0.124), Vector3(0.047,0.11,0.02), trim).rotation.z = PI*0.25
		4:
			_gem(head, Vector3.UP*0.11, 0.118, 0.25, body, 4)
			_gem(head, Vector3(0,0.105,0.075), 0.037, 0.15, trim, 3)
	torus(model, 0.148, 0.012, trim, Vector3.UP*0.465)

func _knight(model: Node3D, body: Material, trim: Material) -> void:
	var v := _variant()
	_lathe(model, [[0.21,0.18],[0.20,0.23],[0.22,0.28],[0.17,0.335],[0,0.343]], body, [24,12,32,8,6][v])
	var head := _pivot(model, "Antrieb", Vector3.UP*0.33)
	shape(head, _relief(_points(KNIGHTS[v]), 0.106, Vector2(0,0.31), 0.029), body, Vector3.ZERO)
	for s: float in [-1,1]:
		_ball(head, 0.025, 0.049, _accent(trim), Vector3(0.119,0.435,s*0.108))
		var cheek := _detail_box(head, Vector3(0.047,0.278,s*0.107), Vector3(0.055,0.135,0.019), trim)
		cheek.rotation.z = -0.35
		for i in range(3):
			var at := Vector3(-0.177+i*0.022,0.15+i*0.105,s*0.101)
			if v in [0,4]:
				var spike := _gem(head, at, 0.032, 0.137, trim, 3)
				spike.rotation.z = -0.65 if v == 0 else -0.31
			else:
				_detail_box(head, at, Vector3(0.067,0.033,0.022), trim).rotation.z = 0.45
	# The mane defines each knight's silhouette even at the board camera.
	match v:
		0:
			for branch in range(3):
				var at := Vector3(-0.205+branch*0.022,0.22+branch*0.108,0)
				var tine := _gem(head, at, 0.039, 0.16, body, 5)
				tine.rotation.z = 0.70
				var bud := _gem(head, at+Vector3(-0.054,0.04,0), 0.021, 0.082, _accent(trim), 5)
				bud.rotation.z = -0.32
		1:
			var orbit := torus(head, 0.157, 0.014, trim, Vector3(-0.087,0.421,0))
			orbit.rotation.x = PI*0.5
			for s: float in [-1,1]:
				var dial := torus(head, 0.059, 0.009, _accent(trim), Vector3(0.033,0.33,s*0.107))
				dial.rotation.x = PI*0.5
		2:
			for tier in range(3):
				var at := Vector3(-0.19+tier*0.030,0.17+tier*0.12,0)
				var eave := _detail_box(head,at,Vector3(0.116,0.038,0.225-tier*0.014),body)
				eave.rotation.z = -0.24
				_detail_box(head,at-Vector3.UP*0.02,Vector3(0.104,0.018,0.23-tier*0.014),trim).rotation.z = -0.24
		3:
			for tier in range(3):
				var at := Vector3(-0.19+tier*0.021,0.18+tier*0.117,0)
				_detail_box(head,at,Vector3(0.105,0.058,0.224),body)
				_detail_box(head,at+Vector3.UP*0.028,Vector3(0.112,0.018,0.23),trim)
		4:
			for blade in range(4):
				var fin := _gem(head,Vector3(-0.225+blade*0.033,0.18+blade*0.11,0),
					0.036,0.18,_accent(trim),3)
				fin.rotation.z = 0.69

func _bishop(model: Node3D, body: Material, trim: Material) -> void:
	var v := _variant()
	var profile: Array = BODIES[v].duplicate()
	profile.append_array([[0.18,0.54],[0.19,0.58],[0.145,0.615],[0,0.615]])
	_lathe(model, profile, body, [24,12,32,8,6][v])
	torus(model, 0.176, 0.014, trim, Vector3.UP*0.568)
	var mitre := _pivot(model, "Antrieb", Vector3.UP*0.61)
	shape(mitre, _relief(_points(MITRES[v]), 0.10, Vector2(-0.08,0.13), 0.028), body, Vector3.ZERO)
	for s: float in [-1,1]:
		var slash := _detail_box(mitre, Vector3(-0.018,0.216,s*0.101), Vector3(0.025,0.19,0.012), trim)
		slash.rotation.z = -0.69
	_gem(mitre, Vector3(-0.004,0.361,0), 0.033, 0.062, _accent(trim), 5)
	match v:
		0:
			for s: float in [-1,1]:
				var polyp := _gem(mitre,Vector3(s*0.105,0.23,0),0.027,0.13,_accent(trim),5)
				polyp.rotation.z = -s*0.48
		1:
			var halo := torus(mitre,0.128,0.012,trim,Vector3(-0.008,0.217,0))
			halo.rotation.x = PI*0.5
		2:
			_lathe(mitre,[[0.085,0.008],[0.155,0.034],[0.159,0.051],[0.093,0.071]],trim,24)
		3:
			for s: float in [-1,1]:
				_detail_box(mitre,Vector3(s*0.118,0.15,0),Vector3(0.038,0.20,0.21),trim)
		4:
			for s: float in [-1,1]:
				var vane := _gem(mitre,Vector3(s*0.095,0.215,0),0.027,0.17,_accent(trim),3)
				vane.rotation.z = -s*0.34

func _rook(model: Node3D, body: Material, trim: Material) -> void:
	var v := _variant()
	_lathe(model, ROOK_BODY[v], body, [24,12,32,8,6][v])
	var rim := _pivot(model, "Antrieb", Vector3.UP*0.64)
	var count: int = [5,6,4,4,5][v]
	for i in range(count):
		var a := TAU*float(i)/count
		var dir := Vector3(sin(a),0,cos(a))
		if v in [0,4]:
			var fin := _gem(rim, dir*0.202 + Vector3.UP*0.097, 0.069, 0.21, body, 4)
			fin.rotation = Vector3(dir.z*0.18,a,-dir.x*0.18)
		elif v == 2:
			_detail_box(rim, dir*0.20 + Vector3.UP*0.07, Vector3(0.137,0.14,0.117), body, a)
			_detail_box(rim, dir*0.20 + Vector3.UP*0.15, Vector3(0.175,0.04,0.146), trim, a)
		else:
			_detail_box(rim, dir*0.196 + Vector3.UP*0.09, Vector3(0.151,0.18,0.11), body, a)
			_detail_box(rim, dir*0.20 + Vector3.UP*0.18, Vector3(0.158,0.03,0.12), trim, a)
	_radial_inlay(model, 0.19, 0.40, trim, _accent(trim), 4)

func _crown(model: Node3D, body: Material, trim: Material, king: bool) -> void:
	var v := _variant()
	var profile: Array = ROYAL[v].duplicate(true)
	var offset := 0.025 if king else 0.0
	for pair: Array in profile:
		if pair[1] > 0.55:
			pair[1] += offset
	profile.append([0,0.74+offset])
	_lathe(model, profile, body, [24,12,32,8,6][v])
	var head := _pivot(model, "Antrieb", Vector3.UP*(0.715+offset))
	_lathe(head, [[0.15,0],[0.215,0.023],[0.218,0.059],[0.18,0.078]], trim, [24,12,32,8,6][v])
	if king:
		_lathe(head, [[0.14,0.06],[0.17,0.13],[0.12,0.19],[0.065,0.22]], body, [24,12,32,8,6][v])
		_royal_head(head, body, trim, v, true)
		_detail_box(head, Vector3.UP*0.273, Vector3(0.075,0.20,0.078), trim)
		_detail_box(head, Vector3.UP*0.298, Vector3(0.235,0.060,0.073), trim)
		_jewel_crest(model, Vector3(0,0.845+offset,0.15), Vector3(0.07,0.073,0.032), trim)
	else:
		_royal_head(head, body, trim, v, false)
		_jewel_crest(model, Vector3(0,0.77+offset,0.20), Vector3(0.065,0.065,0.03), trim)
	_radial_inlay(model, 0.15, 0.54, trim, _accent(trim), 6)

func _royal_head(head: Node3D, body: Material, trim: Material, v: int, king: bool) -> void:
	var accent := _accent(trim)
	match v:
		0:
			# Forked coral antlers form a crown around the pearl.
			var count := 4 if king else 6
			for i in range(count):
				var a := TAU*float(i)/count
				var d := Vector3(sin(a),0,cos(a))
				var stem := _gem(head, d*0.17+Vector3.UP*0.145, 0.052, 0.20, body, 5)
				stem.rotation = Vector3(d.z*0.50,a,-d.x*0.50)
				var fork := _gem(head, d*0.221+Vector3.UP*0.195, 0.028, 0.105, trim, 4)
				fork.rotation = Vector3(d.z*0.76,a,-d.x*0.76)
			if not king:
				_ball(head, 0.085, 0.168, accent, Vector3.UP*0.15)
		1:
			# Intersecting armillary circles surround the central axis.
			for angle: float in [-0.74,0.74]:
				var orbit := torus(head, 0.146, 0.016, trim, Vector3.UP*0.158)
				orbit.rotation = Vector3(PI*0.5,angle,0)
			if not king:
				_gem(head, Vector3.UP*0.165, 0.069, 0.185, accent, 8)
			torus(head, 0.195, 0.014, trim, Vector3.UP*0.079)
		2:
			# Flared porcelain eaves, stacked above the glazed cup.
			_lathe(head, [[0.15,0.071],[0.212,0.106],[0.215,0.122],[0.133,0.15],
				[0.112,0.18],[0.177,0.205],[0.179,0.22],[0.078,0.25]], body, 32)
			torus(head, 0.208, 0.012, trim, Vector3.UP*0.119)
			if not king:
				_gem(head, Vector3.UP*0.254, 0.057, 0.10, accent, 6)
		3:
			# Carved square seal and open lattice, with a suspended jade core.
			for x: float in [-1,1]:
				for z: float in [-1,1]:
					_detail_box(head, Vector3(x*0.125,0.155,z*0.125), Vector3(0.047,0.19,0.047), body)
			for y: float in [0.09,0.238]:
				for side: float in [-1,1]:
					_detail_box(head, Vector3(0,y,side*0.132), Vector3(0.31,0.038,0.044), trim)
					_detail_box(head, Vector3(side*0.132,y,0), Vector3(0.044,0.038,0.31), trim)
			if not king:
				_gem(head, Vector3.UP*0.16, 0.072, 0.155, accent, 4)
		4:
			# Swept, asymmetric crystal fins catch the light.
			var count := 3 if king else 5
			for i in range(count):
				var a := TAU*float(i)/count
				var d := Vector3(sin(a),0,cos(a))
				var fin := _gem(head, d*0.16+Vector3.UP*(0.14+0.009*(i%3)), 0.048, 0.19+0.019*(i%3), body, 4)
				fin.rotation = Vector3(d.z*0.58,a,-d.x*0.58-0.18)
			if not king:
				_gem(head, Vector3.UP*0.16, 0.064, 0.21, accent, 4)

func finish_model(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	_sculpt_decoration(model, symbol.to_lower(), body, trim)
	# Templates are prepared once per symbol and duplicated for the board. Combine
	# static meshes within each pivot; keep the animated pivots and Kern intact.
	_combine_static(model)

func _sculpt_decoration(model: Node3D, symbol: String, body: Material, trim: Material) -> void:
	# Relief follows the turned body. Its silhouette remains inside the tile and
	# the animated crowns stay on their original pivots.
	var top := {"p": 0.45, "n": 0.29, "b": 0.53, "r": 0.57, "q": 0.62, "k": 0.64}.get(symbol, 0.45) as float
	var v := _variant()
	var count: int = [5, 6, 8, 4, 5][v]
	for i in range(count):
		var a := TAU*float(i)/count
		var radial := Vector3(sin(a), 0, cos(a))
		var tangent := Vector3(cos(a), 0, -sin(a))
		match v:
			0:
				# Branching coral grows out of the foot and turns toward the collar.
				var points: Array[Vector3] = []
				for step in range(5):
					var t := float(step)/4.0
					var y := lerpf(0.20, top, t)
					var radius := _body_radius(symbol, y) + 0.008
					points.append(radial*radius + tangent*(sin(t*PI)*0.043) + Vector3.UP*y)
				_swept_relief(model, points, [0.026,0.029,0.021,0.015,0.006], body)
				var fork := _gem(model, points[2]+tangent*0.026+Vector3.UP*0.034, 0.020, 0.092, _accent(trim), 5)
				fork.rotation = Vector3(tangent.z*0.52, a, -tangent.x*0.52)
				_ball(model, 0.020, 0.040, trim, points[4]+Vector3.UP*0.012)
			1:
				# Engraved meridians and small indexed stars on the observatory.
				var points: Array[Vector3] = []
				for step in range(5):
					var y := lerpf(0.205, top, float(step)/4.0)
					points.append(radial*(_body_radius(symbol,y)+0.009)+Vector3.UP*y)
				_swept_relief(model, points, [0.010,0.012,0.012,0.012,0.009], trim)
				var star := _gem(model, points[2]+radial*0.012, 0.028, 0.073, _accent(trim), 4)
				star.rotation.y = a
			2:
				# Raised porcelain petals, arranged in two tiers like a lotus.
				var mid := lerpf(0.20, top, 0.54)
				var petal := _gem(model, radial*(_body_radius(symbol,mid)+0.013)+Vector3.UP*mid,
					0.030, minf(0.145,(top-0.20)*0.64), trim, 4)
				petal.rotation = Vector3(radial.z*0.18,a,-radial.x*0.18)
				var dot_y := lerpf(0.20, top, 0.91)
				_ball(model, 0.018, 0.032, _accent(trim), radial*(_body_radius(symbol,dot_y)+0.012)+Vector3.UP*dot_y)
			3:
				# Rectilinear fretwork gives the jade set a carved stone frame.
				var mid := lerpf(0.20, top, 0.5)
				var center := radial*(_body_radius(symbol,mid)+0.013)+Vector3.UP*mid
				var plaque := _detail_box(model, center, Vector3(0.073,minf(0.13,(top-0.20)*0.65),0.025), trim, a)
				plaque.rotate_object_local(Vector3.BACK, PI*0.25)
				var inset := _detail_box(model, center+radial*0.016, Vector3(0.032,0.042,0.018), _accent(trim), a)
				inset.rotate_object_local(Vector3.BACK, PI*0.25)
			4:
				# Swept fins wrap the shaft in the direction of the northern lights.
				var points: Array[Vector3] = []
				for step in range(6):
					var t := float(step)/5.0
					var y := lerpf(0.195, top+0.016, t)
					var angle := a+(t-0.5)*0.56
					var direction := Vector3(sin(angle),0,cos(angle))
					points.append(direction*(_body_radius(symbol,y)+0.015+sin(t*PI)*0.022)+Vector3.UP*y)
				_swept_relief(model, points, [0.006,0.021,0.030,0.023,0.013,0.003], _accent(trim))

func _body_radius(symbol: String, y: float) -> float:
	var profile: Array = BODIES[_variant()]
	if symbol == "r":
		profile = ROOK_BODY[_variant()]
	elif symbol in ["q", "k"]:
		profile = ROYAL[_variant()]
	elif symbol == "n":
		return lerpf(0.21,0.19,clampf((y-0.20)/0.10,0.0,1.0))
	for i in range(1,profile.size()):
		var lo: Array = profile[i-1]
		var hi: Array = profile[i]
		if y <= float(hi[1]):
			return lerpf(float(lo[0]),float(hi[0]),clampf((y-float(lo[1]))/maxf(0.001,float(hi[1])-float(lo[1])),0.0,1.0))
	return float(profile[-1][0])

func _swept_relief(parent: Node3D, points: Array[Vector3], widths: Array, material: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[PackedVector3Array] = []
	for i in range(points.size()):
		var outward := Vector3(points[i].x,0,points[i].z).normalized()
		var side := Vector3(outward.z,0,-outward.x)
		var w := float(widths[i])
		rings.append(PackedVector3Array([points[i]-side*w, points[i]+outward*w*0.55,
			points[i]+side*w, points[i]-outward*w*0.45]))
	for i in range(1,rings.size()):
		for j in range(4):
			var k := (j+1)%4
			var a: Vector3 = rings[i-1][j]
			var b: Vector3 = rings[i-1][k]
			var c: Vector3 = rings[i][k]
			var d: Vector3 = rings[i][j]
			var outward := ((a+b+c+d)*0.25 - points[i-1].lerp(points[i],0.5)).normalized()
			_triangle(surface,a,b,c,outward)
			_triangle(surface,a,c,d,outward)
	shape(parent, surface.commit(), material, Vector3.ZERO)

func _combine_static(parent: Node3D) -> void:
	var groups: Dictionary = {}
	for child in parent.get_children():
		if child is MeshInstance3D and child.name != "Kern":
			var part := child as MeshInstance3D
			var material := part.material_override
			if material == null or part.mesh == null:
				continue
			if not groups.has(material):
				groups[material] = []
			groups[material].append(part)
		elif child is Node3D:
			_combine_static(child)
	for material: Material in groups:
		var parts: Array = groups[material]
		if parts.size() < 2:
			continue
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for part: MeshInstance3D in parts:
			for index in range(part.mesh.get_surface_count()):
				var indexed := SurfaceTool.new()
				indexed.create_from(part.mesh, index)
				indexed.index()
				surface.append_from(indexed.commit(), 0, part.transform)
		var combined := surface.commit()
		if combined == null:
			continue
		shape(parent, combined, material, Vector3.ZERO)
		for part: MeshInstance3D in parts:
			part.free()

func decorate_board(inlay: Material) -> void:
	super.decorate_board(inlay)
	var v := _variant()
	for side in range(4):
		var edge := _pivot(board_meshes, "Themenrand%d" % side, Vector3.ZERO)
		edge.rotation.y = TAU*side/4.0
		for i in range(8):
			var x := float(i)-3.5
			match v:
				0:
					for j in range(3):
						var shell := _gem(edge, Vector3(x+(j-1)*0.073,-0.23,4.57), 0.032, 0.075, inlay, 3)
						shell.rotation.z = (j-1)*0.38
				1:
					var dial := torus(edge, 0.086, 0.012, inlay, Vector3(x,-0.016,4.40))
					dial.scale.y = 0.5
				2:
					for j in [-1,1]:
						_detail_box(edge, Vector3(x+j*0.058,-0.013,4.40), Vector3(0.072,0.018,0.043), inlay).rotation.y = j*0.55
				3:
					_detail_box(edge, Vector3(x,-0.23,4.57), Vector3(0.125,0.095,0.026), inlay).rotation.z = PI*0.25
				4:
					for j in range(2):
						var ice := _gem(edge, Vector3(x+j*0.055,-0.014,4.40), 0.025, 0.061, inlay, 3)
						ice.rotation.z = -0.35
