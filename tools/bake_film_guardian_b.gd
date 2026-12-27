extends SceneTree
## Locally bake the deterministic film-only sculptures. The scene files contain
## no scripts or materials. Materials are supplied per side by attach().
## Godot --headless --path . --script res://tools/bake_film_guardian_b.gd

const Sculptures := preload("res://cinematics/film_guardian_sculpture_b.gd")
const OUTPUT := "res://cinematics/sculpted_b"

func _initialize() -> void:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT)) != OK:
		push_error("Cannot create sculpture output directory")
		quit(2)
		return
	var skins: Array = Sculptures.SKINS
	var roles: Array = Sculptures.ROLES
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		if not skins.has(args[0]):
			push_error("Unknown skin")
			quit(2)
			return
		skins = [args[0]]
	if args.size() > 1:
		if not roles.has(args[1]):
			push_error("Unknown role")
			quit(2)
			return
		roles = [args[1]]
	var failed := 0
	var count := 0
	for skin: String in skins:
		for role: String in roles:
			var scene: Node3D = Sculptures.build(skin, role)
			var packed := PackedScene.new()
			var status := packed.pack(scene)
			var path := "%s/%s_%s.scn" % [OUTPUT, skin, role.to_lower()]
			if status == OK:
				status = ResourceSaver.save(packed, path, ResourceSaver.FLAG_COMPRESS)
			scene.free()
			if status != OK:
				push_error("Cannot save %s, error %s" % [path, status])
				failed += 1
			else:
				count += 1
				print("Saved ", path)
	print("Film sculptures B saved=", count, " failures=", failed)
	quit(0 if failed == 0 else 1)
