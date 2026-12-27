extends SceneTree
## Compare the production hall bake against the procedural fallback across
## event types, sides and seek positions. Run with a renderer for GPU parity.

const World := preload("res://cinematics/world_clockwork.gd")
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const ATTACKERS := ["K", "P", "R", "N", "B"]
var failures := 0

class StaleLayoutWorld extends "res://cinematics/world_clockwork.gd":
	func _hall_material_name(_material: Material) -> String:
		return "unknown"

class ResourceFaultWorld extends "res://cinematics/world_clockwork.gd":
	var directory := ""
	func _load_hall_bake() -> Dictionary:
		return _load_hall_bake_from(directory)

func _initialize() -> void:
	_run.call_deferred()

func _build(context: Dictionary, baked: bool) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var world := World.new()
	world._hall_bake_enabled = baked
	viewport.add_child(world)
	world.configure(context)
	if baked and world._hall_bake_index != World.HALL_BAKE_LAYOUT.size():
		push_error("CIN-038 hall bake not used")
		failures += 1
	return viewport

func _material_signature(material: Material) -> Array:
	if material is ShaderMaterial:
		var shader_material := material as ShaderMaterial
		return [shader_material.shader, shader_material.get_shader_parameter("metal_color"),
			shader_material.get_shader_parameter("metalness"),
			shader_material.get_shader_parameter("surface_roughness"),
			shader_material.get_shader_parameter("grain_amount")]
	if material is StandardMaterial3D:
		var standard := material as StandardMaterial3D
		return [standard.albedo_color, standard.metallic, standard.roughness, standard.emission_enabled,
			standard.emission, standard.emission_energy_multiplier]
	return [material.get_class()] if material != null else []

func _geometry(node: Node) -> Array:
	var result: Array = []
	for child: Node in node.get_children():
		if child is MeshInstance3D:
			var instance := child as MeshInstance3D
			var shape := instance.mesh
			if shape != null:
				var surfaces: Array = []
				for i in range(shape.get_surface_count()):
					surfaces.append(hash(shape.surface_get_arrays(i)))
				result.append([shape.get_aabb(), surfaces, instance.transform, instance.cast_shadow,
					_material_signature(instance.material_override)])
		result.append_array(_geometry(child))
	return result

func _check_resource_fallback(context: Dictionary, expected: Array) -> void:
	# Use isolated test resources. The production files are never modified.
	var base := "res://.godot/cin038-hall-fault-%s" % OS.get_process_id()
	var source := ResourceLoader.load("%s/00-brass.res" % World.HALL_BAKE_DIR) as ArrayMesh
	for fault: String in ["missing", "type", "version", "partial"]:
		var dir := "%s/%s" % [base, fault]
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		var path := "%s/00-brass.res" % dir
		if fault == "type":
			ResourceSaver.save(BoxMesh.new(), path)
		elif fault == "version":
			var wrong := source.duplicate() as ArrayMesh
			wrong.set_meta("clockwork_hall_bake", {"version": -1, "group": 0, "finish": "brass"})
			ResourceSaver.save(wrong, path)
		elif fault == "partial":
			ResourceSaver.save(source, path)
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.size = Vector2i(1280, 800)
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		root.add_child(viewport)
		var world := ResourceFaultWorld.new()
		world.directory = dir
		viewport.add_child(world)
		world.configure(context)
		if world._hall_bake_index != 0 or _geometry(world) != expected:
			push_error("CIN-038 hall resource fallback differs: " + fault)
			failures += 1
		viewport.free()
		var absolute := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(absolute)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(base))

func _run() -> void:
	for i in range(EVENTS.size()):
		for white: bool in [true, false]:
			var context := {"skin_id": "clockwork", "event": EVENTS[i], "attacker": ATTACKERS[i],
				"victim": "Q" if EVENTS[i] == "capture_queen" else ("R" if EVENTS[i] == "capture_rook" else "K"),
				"promotion": "N" if EVENTS[i] == "promotion" else "", "white": white}
			var procedural := _build(context, false)
			var baked := _build(context, true)
			var old_world: Node = procedural.get_child(0)
			var new_world: Node = baked.get_child(0)
			for p: float in [0.0, 0.36, 0.61, 0.9, 1.0]:
				old_world.call("sample", p)
				new_world.call("sample", p)
				if _geometry(old_world) != _geometry(new_world):
					push_error("CIN-038 hall geometry differs: %s %s %.2f" % [EVENTS[i], white, p])
					failures += 1
			procedural.free()
			baked.free()
			await process_frame
	# A stale material layout must discard the partial hall and reconstruct it.
	var context := {"skin_id": "clockwork", "event": "mate", "attacker": "N", "victim": "K"}
	var procedural := _build(context, false)
	_check_resource_fallback(context, _geometry(procedural.get_child(0)))
	var stale_view := SubViewport.new()
	stale_view.own_world_3d = true
	stale_view.size = Vector2i(1280, 800)
	stale_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(stale_view)
	var stale := StaleLayoutWorld.new()
	stale_view.add_child(stale)
	stale.configure(context)
	if (not stale._hall_bake_failed or _geometry(procedural.get_child(0)) != _geometry(stale)
			or stale.hall_gears.size() != 12 or stale.hall_pinions.size() != 12):
		push_error("CIN-038 stale hall fallback differs")
		failures += 1
	procedural.free()
	stale_view.free()
	print("CIN-038 clockwork hall cases=10 seeks=50 failures=", failures)
	quit(1 if failures else 0)
