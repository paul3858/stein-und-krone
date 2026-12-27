extends SceneTree
## Compare the standalone world's factory with the game's actual stage factory.
## Run with Godot --headless --path . --script res://tests/cinematics/film_standalone_fidelity_cin039.gd

const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
var failures := 0
var checked := 0
var mesh_hashes: Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func _value(value: Variant) -> Variant:
	if value is Resource and not (value as Resource).resource_path.is_empty():
		return [(value as Resource).get_class(), (value as Resource).resource_path]
	return value

func _material(material: Material) -> Array:
	if material == null:
		return []
	var result: Array = [material.get_class(), material.render_priority]
	if material is ShaderMaterial:
		var shader_mat := material as ShaderMaterial
		result.append(_value(shader_mat.shader))
		if shader_mat.shader != null:
			for uniform: Dictionary in shader_mat.shader.get_shader_uniform_list():
				var name: String = uniform["name"]
				result.append([name, _value(shader_mat.get_shader_parameter(name))])
	elif material is BaseMaterial3D:
		var base := material as BaseMaterial3D
		result.append_array([base.albedo_color, _value(base.albedo_texture), base.metallic,
			base.roughness, base.normal_enabled, _value(base.normal_texture), base.normal_scale,
			base.emission_enabled, base.emission, base.emission_energy_multiplier, base.cull_mode])
	return result

func _signature(piece: Node3D) -> Array:
	var records: Array[String] = []
	var pending: Array = [[piece, Transform3D.IDENTITY]]
	while not pending.is_empty():
		var entry: Array = pending.pop_back()
		var parent := entry[0] as Node3D
		var frame: Transform3D = entry[1]
		for child: Node in parent.get_children():
			var part := child as Node3D
			if part == null or not part.visible:
				continue
			var local := frame * part.transform
			if part is MeshInstance3D:
				var instance := part as MeshInstance3D
				var mesh := instance.mesh
				if mesh != null:
					if not mesh_hashes.has(mesh):
						var surfaces: Array = []
						for index in range(mesh.get_surface_count()):
							surfaces.append(hash(mesh.surface_get_arrays(index)))
						mesh_hashes[mesh] = surfaces
					var materials: Array = []
					for index in range(mesh.get_surface_count()):
						materials.append(_material(instance.get_active_material(index)))
					records.append(str(local, mesh_hashes[mesh], materials, instance.layers, instance.cast_shadow))
			pending.append([part, local])
	records.sort()
	return records

func _run() -> void:
	for skin: String in SKINS:
		var pack = load("res://%s_presentation.tres" % skin)
		var stage = pack.stage_script.new()
		stage.palette = pack.palette
		stage.defer_board_setup = true
		root.add_child(stage)
		for white: bool in [true, false]:
			for role: String in ROLES:
				var symbol := role if white else role.to_lower()
				var board_piece: Node3D = stage.make_piece(symbol)
				board_piece.call("pose", 0.0, 0.0)
				var world = (load("res://cinematics/world_%s.gd" % skin) as GDScript).new()
				root.add_child(world)
				# This is the standalone path. The world must create its stage.
				world.configure({"skin_id": skin, "event": "capture_rook", "attacker": role,
					"victim": "R", "white": white, "intense_lights": false})
				world.sample(0.0)
				var factory: Callable = world.data.get("piece_factory", Callable())
				var model: Node3D = world._identities[0]._normal_model
				var label := "%s/%s" % [skin, symbol]
				checked += 1
				if not factory.is_valid() or model == null or not model.has_method("pose"):
					failures += 1
					push_error("CIN-039 standalone factory " + label)
				elif _signature(model) != _signature(board_piece):
					failures += 1
					push_error("CIN-039 standalone geometry/material " + label)
				elif not model.global_basis.is_equal_approx(board_piece.basis):
					failures += 1
					push_error("CIN-039 standalone facing " + label)
				board_piece.free()
				world.free()
			await process_frame
		stage.free()
	mesh_hashes.clear()
	print("CIN-039 standalone fidelity checked=", checked, " failures=", failures)
	quit(1 if failures or checked != 120 else 0)
