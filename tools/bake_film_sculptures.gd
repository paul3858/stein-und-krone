extends SceneTree
## Bake the film-only sculptures locally into compressed, named ArrayMesh surfaces.
## Run from the project root with Godot 4.7.1:
## godot --headless --path . --script res://tools/bake_film_sculptures.gd
## An optional skin after -- limits the bake to that world.

const Sculpture := preload("res://cinematics/film_piece_sculpture.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const KINDS := ["P", "N", "B", "R", "Q", "K"]
const SURFACES := ["Carving", "Inlay", "Recess", "Setting"]
const OUTPUT := "res://cinematics/sculptures"

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var skins: Array = SKINS
	if not args.is_empty():
		if args.size() != 1 or not args[0] in SKINS:
			push_error("Expected one known skin or no arguments.")
			quit(2)
			return
		skins = [args[0]]
	var output_path := ProjectSettings.globalize_path(OUTPUT)
	if DirAccess.make_dir_recursive_absolute(output_path) != OK:
		push_error("Cannot create " + OUTPUT)
		quit(2)
		return
	var failures := 0
	var saved := 0
	for skin: String in skins:
		for kind: String in KINDS:
			if _bake_one(kind, skin):
				saved += 1
			else:
				failures += 1
	print("Film sculptures saved=", saved, " failures=", failures)
	quit(0 if failures == 0 else 1)

func _bake_one(kind: String, skin: String) -> bool:
	# Generate from source directly so an existing runtime cache can never be
	# mistaken for fresh procedural geometry on a repeat bake.
	var originals: Array = Sculpture._build(kind, skin)
	if originals.size() != SURFACES.size():
		push_error("Unexpected source surface count: " + skin + "/" + kind)
		return false
	var combined := ArrayMesh.new()
	for i in range(SURFACES.size()):
		var source := originals[i] as ArrayMesh
		if source == null or source.get_surface_count() != 1:
			push_error("Missing source surface: " + skin + "/" + kind + "/" + SURFACES[i])
			return false
		if not _valid_winding(source):
			push_error("Invalid winding: " + skin + "/" + kind + "/" + SURFACES[i])
			return false
		var arrays := source.surface_get_arrays(0)
		combined.add_surface_from_arrays(source.surface_get_primitive_type(0), arrays)
		if combined.get_surface_count() != i + 1:
			push_error("Cannot add surface: " + skin + "/" + kind + "/" + SURFACES[i])
			return false
		combined.surface_set_name(i, SURFACES[i])
	var path := "%s/%s_%s.res" % [OUTPUT, skin, kind.to_lower()]
	var status := ResourceSaver.save(combined, path, ResourceSaver.FLAG_COMPRESS)
	if status != OK:
		push_error("Save failed for " + path + " with code " + str(status))
		return false
	# Read from disk even if a resource of the same path was already loaded.
	var stored := ResourceLoader.load(path, "ArrayMesh", ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
	if stored == null or stored.get_surface_count() != SURFACES.size():
		push_error("Cannot reload all surfaces from " + path)
		return false
	for i in range(SURFACES.size()):
		var source := originals[i] as ArrayMesh
		if stored.surface_get_name(i) != SURFACES[i] or not _same_geometry(source, stored, i):
			push_error("Reloaded surface differs: " + path + "/" + SURFACES[i])
			return false
	return true

func _valid_winding(mesh: ArrayMesh) -> bool:
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: Variant = arrays[Mesh.ARRAY_INDEX]
	if normals.size() != vertices.size():
		return false
	var count: int = indices.size() if indices != null else vertices.size()
	if count % 3 != 0:
		return false
	for i in range(0, count, 3):
		var a: int = indices[i] if indices != null else i
		var b: int = indices[i+1] if indices != null else i+1
		var c: int = indices[i+2] if indices != null else i+2
		var face := -(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
		# Ignore the collapsed triangles at rounded tips and profile seams.
		if face.length_squared() < 0.000000000001:
			continue
		var normal := (normals[a]+normals[b]+normals[c]).normalized()
		if face.normalized().dot(normal) < -0.02:
			return false
	return true

func _same_geometry(source: ArrayMesh, stored: ArrayMesh, index: int) -> bool:
	if source.surface_get_primitive_type(0) != stored.surface_get_primitive_type(index):
		return false
	var a := source.surface_get_arrays(0)
	var b := stored.surface_get_arrays(index)
	# Compression is lossless for positions and indices. Normal and UV storage
	# can be quantized by ArrayMesh, so compare those channels within tolerance.
	if a[Mesh.ARRAY_VERTEX] != b[Mesh.ARRAY_VERTEX] or a[Mesh.ARRAY_INDEX] != b[Mesh.ARRAY_INDEX]:
		return false
	var normals_a: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var normals_b: PackedVector3Array = b[Mesh.ARRAY_NORMAL]
	var uv_a: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var uv_b: PackedVector2Array = b[Mesh.ARRAY_TEX_UV]
	if normals_a.size() != normals_b.size() or uv_a.size() != uv_b.size():
		return false
	for i in range(0, normals_a.size(), 97):
		if normals_a[i].distance_to(normals_b[i]) > 0.015:
			return false
	for i in range(0, uv_a.size(), 97):
		if uv_a[i].distance_to(uv_b[i]) > 0.001:
			return false
	return true
