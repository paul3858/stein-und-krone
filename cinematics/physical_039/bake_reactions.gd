extends SceneTree
## Converts Blender's intermediate geometry into exportable Godot resources.
## Pass the input and output directories after --.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2:
		push_error("Pass input and output directories after --")
		quit(1)
		return
	var mkdir := DirAccess.make_dir_recursive_absolute(args[1])
	if mkdir != OK:
		push_error("Cannot create " + args[1])
		quit(1)
		return
	var failures := 0
	for world: String in WORLDS:
		for event: String in EVENTS:
			var name := world + "_" + event
			var mesh := read_mesh(args[0].path_join(name + ".obj"), world)
			if mesh == null or ResourceSaver.save(mesh, args[1].path_join(name + ".res")) != OK:
				push_error("Cannot bake " + name)
				failures += 1
	for teeth: int in [20, 14, 10]:
		var name := "clockwork_gear_%d" % teeth
		var mesh := read_mesh(args[0].path_join(name + ".obj"), "clockwork")
		if mesh == null or ResourceSaver.save(mesh, args[1].path_join(name + ".res")) != OK:
			push_error("Cannot bake " + name)
			failures += 1
	print("CIN039 baked resources ", 53 - failures, "/53")
	quit(0 if failures == 0 else 1)

func read_mesh(path: String, world: String) -> ArrayMesh:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var triangles := PackedInt32Array()
	while not file.eof_reached():
		var line := file.get_line()
		if line.begins_with("v "):
			var s := line.split(" ", false)
			vertices.append(Vector3(float(s[1]), float(s[2]), float(s[3])))
		elif line.begins_with("vt "):
			var s := line.split(" ", false)
			uvs.append(Vector2(float(s[1]), float(s[2])))
		elif line.begins_with("f "):
			var s := line.split(" ", false)
			for j in range(1, 4):
				triangles.append(int(s[j].get_slice("/", 0)) - 1)
	if vertices.is_empty() or vertices.size() != uvs.size() or triangles.is_empty():
		return null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flat facets on mineral and ceramic surfaces, soft fibres in the other worlds.
	surface.set_smooth_group(-1 if world in ["stone", "forge", "winter", "clockwork", "porcelain", "jade"] else 0)
	for index: int in triangles:
		if index < 0 or index >= vertices.size():
			return null
		surface.set_uv(uvs[index])
		surface.add_vertex(vertices[index])
	surface.generate_normals()
	surface.index()
	return surface.commit()
