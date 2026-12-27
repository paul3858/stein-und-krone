extends SceneTree
## Regenerate local, film-only geometry with Godot 4.7.1.
## godot --headless --path . --script res://tools/bake_guardians_a.gd
## An optional world after -- restricts the bake to one world.

const Sculpt := preload("res://cinematics/film_guardian_sculpture_a.gd")
const OUT := "res://cinematics/sculpted_a"

func _initialize() -> void:
	var worlds: Array = Sculpt.WORLDS
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		if args.size() != 1 or not Sculpt.WORLDS.has(args[0]):
			push_error("Expected a known world.")
			quit(2)
			return
		worlds = [args[0]]
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
		push_error("Cannot create " + OUT)
		quit(2)
		return
	var failed := 0
	var count := 0
	var triangles := 0
	for world: String in worlds:
		for role: String in Sculpt.ROLES:
			var root := Sculpt.build_parts(world, role)
			var valid := root.get_child_count() == 7
			for part: MeshInstance3D in root.get_children():
				var mesh := part.mesh as ArrayMesh
				if mesh == null or mesh.get_surface_count() == 0:
					valid = false
					continue
				for i in range(mesh.get_surface_count()):
					var arrays := mesh.surface_get_arrays(i)
					var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
					var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
					var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
					if verts.is_empty() or verts.size() != normals.size() or indices.size() % 3 != 0:
						valid = false
					for t in range(0, indices.size(), 3):
						var a := indices[t]
						var b := indices[t + 1]
						var c := indices[t + 2]
						var face := -(verts[b] - verts[a]).cross(verts[c] - verts[a])
						if face.length_squared() > 0.000000001 and face.normalized().dot(normals[a]) < 0.98:
							valid = false
					triangles += indices.size() / 3
			var packed := PackedScene.new()
			var path := "%s/%s_%s.scn" % [OUT, world, role.to_lower()]
			if not valid or packed.pack(root) != OK or ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS) != OK:
				push_error("Invalid or unsaved guardian " + path)
				failed += 1
			else:
				count += 1
			root.free()
	print("CIN-039 A guardians saved=", count, " failed=", failed, " triangles=", triangles)
	quit(0 if failed == 0 else 1)
