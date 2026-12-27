extends SceneTree
## Regenerates only the immutable combined clockwork hall meshes. Run headless
## from the project root after changing _hall geometry in world_clockwork.gd.

class BakingWorld extends "res://cinematics/world_clockwork.gd":
	var baking_hall := false
	var group_index := 0
	var layout: Array = []
	var errors := 0

	func _hall() -> void:
		_hall_bake_enabled = false
		baking_hall = true
		super._hall()
		baking_hall = false

	func _emit(parent: Node3D, batch: Dictionary) -> void:
		if not baking_hall:
			super._emit(parent, batch)
			return
		var finishes: Array[String] = []
		for material: Material in batch:
			var finish := _hall_material_name(material)
			var shape := (batch[material] as SurfaceTool).commit()
			shape.set_meta("clockwork_hall_bake", {"version": HALL_BAKE_VERSION, "group": group_index,
				"finish": finish})
			var path := "%s/%02d-%s.res" % [HALL_BAKE_DIR, group_index, finish]
			if finish == "unknown" or ResourceSaver.save(shape, path) != OK:
				errors += 1
			else:
				finishes.append(finish)
			mesh(parent, shape, Vector3.ZERO, material)
		layout.append(finishes)
		group_index += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var dir := ProjectSettings.globalize_path(BakingWorld.HALL_BAKE_DIR)
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		push_error("CIN-038: cannot create clockwork hall bake directory")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var world := BakingWorld.new()
	viewport.add_child(world)
	world.configure({"skin_id": "clockwork", "event": "capture_queen", "attacker": "N", "victim": "Q"})
	var errors := world.errors
	if world.layout != BakingWorld.HALL_BAKE_LAYOUT:
		push_error("CIN-038: update HALL_BAKE_LAYOUT to the printed layout before accepting the bake")
		errors += 1
	print("CIN-038 clockwork hall bake layout=", world.layout, " errors=", errors)
	viewport.free()
	quit(1 if errors else 0)
