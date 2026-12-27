extends SceneTree
## Offline, deterministic geology for the stone film room. Geometry is saved
## once; gameplay only loads the finished meshes and mipmapped material data.

const DIR := "res://cinematics/stone_cliffs_039/meshes/"
var broad := FastNoiseLite.new()
var fine := FastNoiseLite.new()
var grain := FastNoiseLite.new()

func _initialize() -> void:
	for noise: FastNoiseLite in [broad, fine, grain]:
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 1.0
		noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	broad.seed = 3901
	broad.fractal_octaves = 3
	fine.seed = 3902
	fine.fractal_octaves = 3
	grain.seed = 3903
	grain.fractal_octaves = 2
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var errors := 0
	if ResourceSaver.save(wall(), DIR + "wall.res", ResourceSaver.FLAG_COMPRESS) != OK:
		errors += 1
	for i in range(4):
		if ResourceSaver.save(spur(i), DIR + "spur_%d.res" % i, ResourceSaver.FLAG_COMPRESS) != OK:
			errors += 1
	if ResourceSaver.save(scree(), DIR + "scree.res", ResourceSaver.FLAG_COMPRESS) != OK:
		errors += 1
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Pass the generated material map PNG path after --")
		quit(1)
		return
	var image := Image.load_from_file(args[0])
	if image == null or image.is_empty() or image.generate_mipmaps() != OK:
		errors += 1
	elif ResourceSaver.save(ImageTexture.create_from_image(image), DIR + "surface_data.res", ResourceSaver.FLAG_COMPRESS) != OK:
		errors += 1
	print("CIN039 stone cliffs baked, errors=", errors)
	quit(0 if errors == 0 else 1)

func ridge(x: float) -> float:
	return 9.8 + broad.get_noise_2d(x * 0.15, 8.0) * 3.0 + fine.get_noise_2d(x * 0.55, 2.0) * 0.85 - 2.1 * exp(-x * x / 33.0)

func bedding(x: float, y: float) -> float:
	# Unequal sediment beds share a gently dipping, eroded boundary.
	var q := y + x * 0.105 + broad.get_noise_2d(x * 0.19, y * 0.13) * 0.62
	var levels := [-12.0, -10.7, -9.1, -8.45, -7.3, -5.8, -4.95, -3.4, -2.55, -1.2,
		0.0, 0.76, 1.92, 3.2, 3.83, 5.26, 6.17, 7.72, 8.5, 9.91, 11.4, 12.2, 14.0, 16.0, 19.0, 24.0]
	for i in range(levels.size() - 1):
		if q <= float(levels[i + 1]):
			var t := clampf((q - float(levels[i])) / (float(levels[i + 1]) - float(levels[i])), 0.0, 1.0)
			var shelf := smoothstep(0.0, 0.19, t) - t
			return shelf * (0.25 + 0.08 * sin(float(i) * 1.71))
	return 0.0

func face_depth(x: float, y: float) -> float:
	var z := -y * 0.12 + broad.get_noise_2d(x * 0.19, y * 0.17) * 2.05
	z += fine.get_noise_2d(x * 0.74, y * 0.93) * 0.55
	z += grain.get_noise_2d(x * 2.5, y * 3.1) * 0.13 + bedding(x, y)
	for fault: Vector2 in [Vector2(-16.4, 0.24), Vector2(-7.3, -0.17), Vector2(3.1, 0.22), Vector2(13.6, -0.28)]:
		var distance := absf(x - (fault.x + y * fault.y + sin(y * 1.7 + fault.x) * 0.11))
		z -= (1.0 - smoothstep(0.025, 0.25, distance)) * 0.46
	return z

func wall() -> ArrayMesh:
	const COLS := 242
	const ROWS := 66
	var points: Array[Vector3] = []
	for row in range(ROWS + 1):
		for col in range(COLS + 1):
			var x := lerpf(-24.0, 24.0, float(col) / COLS)
			if col > 0 and col < COLS:
				x += sin(float(col * 31 + row * 17)) * 0.055
			var t := float(row) / ROWS
			if row > 0 and row < ROWS:
				t += sin(float(col * 19 + row * 29)) * 0.24 / ROWS
			var y := lerpf(-0.45, ridge(x), t)
			points.append(Vector3(x, y, face_depth(x, y)))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(ROWS):
		for col in range(COLS):
			var a := row * (COLS + 1) + col
			var b := a + COLS + 1
			var ids := [a, b, b + 1, a, b + 1, a + 1] if (row + col) % 2 == 0 else [a, b, a + 1, a + 1, b, b + 1]
			for index: int in ids:
				var r := floori(float(index) / (COLS + 1))
				var c := index % (COLS + 1)
				var left := points[r * (COLS + 1) + maxi(0, c - 1)]
				var right := points[r * (COLS + 1) + mini(COLS, c + 1)]
				var down := points[maxi(0, r - 1) * (COLS + 1) + c]
				var up := points[mini(ROWS, r + 1) * (COLS + 1) + c]
				var normal := (right - left).cross(up - down).normalized()
				var p := points[index]
				var cavity := clampf(((left.z + right.z + down.z + up.z) * 0.25 - p.z) * 1.8, 0.0, 0.65)
				surface.set_normal(normal)
				surface.set_color(Color(1.0 - cavity, 1.0, 1.0, 1.0))
				surface.add_vertex(p)
	surface.index()
	return surface.commit()

func spur(seed: int) -> ArrayMesh:
	const SIDES := 30
	const ROWS := 27
	var grid: Array[Vector3] = []
	for row in range(ROWS + 1):
		var t := float(row) / ROWS
		for col in range(SIDES):
			var a := TAU * float(col) / SIDES + sin(float(col * 17 + row * 7 + seed)) * 0.025
			var radius := (1.0 - 0.56 * t) * (1.8 + broad.get_noise_2d(cos(a) * 2.4 + seed, sin(a) * 2.4) * 0.72)
			radius += fine.get_noise_2d(cos(a) * 3.2 + t * 1.9 + seed, sin(a) * 3.2 + t * 5.5) * 0.26
			var x := cos(a) * radius + t * t * sin(float(seed) + 1.1) * 0.8
			var z := sin(a) * radius * 0.74 + t * 0.1
			var y := t * (4.4 + seed * 0.68) + t * t * sin(a * 3.0 + seed) * 0.26
			var shelf := bedding(x + float(seed) * 3.0, y) * 0.65
			grid.append(Vector3(x + cos(a) * shelf, y, z + sin(a) * shelf))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(0)
	for row in range(ROWS):
		for col in range(SIDES):
			var a := row * SIDES + col
			var b := row * SIDES + (col + 1) % SIDES
			for index: int in [a, b, b + SIDES, a, b + SIDES, a + SIDES]:
				surface.set_color(Color.WHITE)
				surface.add_vertex(grid[index])
	var peak := Vector3(sin(float(seed) + 1.1) * 0.8, 4.5 + seed * 0.68, 0.1)
	for col in range(SIDES):
		for p: Vector3 in [grid[ROWS * SIDES + col], grid[ROWS * SIDES + (col + 1) % SIDES], peak]:
			surface.set_color(Color.WHITE)
			surface.add_vertex(p)
	surface.generate_normals()
	surface.index()
	return surface.commit()

func scree() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = 390901
	for i in range(160):
		var x := rng.randf_range(-24.0, 24.0)
		var z := rng.randf_range(-0.35, 2.1)
		var size := pow(rng.randf(), 2.0) * 0.34 + 0.035
		var center := Vector3(x, -0.08, z)
		var bottom: Array[Vector3] = []
		var rim: Array[Vector3] = []
		var sides := rng.randi_range(5, 8)
		for j in range(sides):
			var angle := TAU * float(j) / sides
			var r := size * rng.randf_range(0.72, 1.24)
			bottom.append(center + Vector3(cos(angle) * r, 0.0, sin(angle) * r * 0.76))
			rim.append(center + Vector3(cos(angle) * r * 0.8, size * rng.randf_range(0.30, 0.56), sin(angle) * r * 0.62))
		var top := center + Vector3(size * 0.11, size * 0.72, 0.0)
		for j in range(sides):
			var k := (j + 1) % sides
			for p: Vector3 in [bottom[j], bottom[k], rim[k], bottom[j], rim[k], rim[j], rim[j], rim[k], top]:
				surface.set_color(Color.WHITE)
				surface.add_vertex(p)
	surface.generate_normals()
	surface.index()
	return surface.commit()
