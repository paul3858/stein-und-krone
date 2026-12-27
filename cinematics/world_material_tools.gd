extends RefCounted
## Offline batching for the immobile scenery in the cinematic worlds.

static var _shadow_material: ShaderMaterial
static var _shadow_mesh: PlaneMesh

static func batch_static(root: Node3D) -> void:
	var surfaces: Dictionary = {}
	_collect(root, Transform3D.IDENTITY, surfaces)
	for child in root.get_children():
		child.free()
	for material in surfaces:
		var surface_builder: SurfaceTool = surfaces[material]
		var instance := MeshInstance3D.new()
		instance.mesh = surface_builder.commit()
		instance.material_override = material
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)

static func _collect(node: Node3D, transform: Transform3D, surfaces: Dictionary) -> void:
	for child in node.get_children():
		if not child is Node3D:
			continue
		var spatial := child as Node3D
		var local := transform * spatial.transform
		if child is MeshInstance3D:
			var instance := child as MeshInstance3D
			var material := instance.material_override
			if instance.mesh != null and material != null:
				if not surfaces.has(material):
					var new_surface := SurfaceTool.new()
					new_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
					surfaces[material] = new_surface
				var surface_builder: SurfaceTool = surfaces[material]
				for surface in instance.mesh.get_surface_count():
					surface_builder.append_from(instance.mesh, surface, local)
		else:
			_collect(spatial, local, surfaces)

static func noise(index: int) -> float:
	return fposmod(sin(float(index) * 127.1 + 31.7) * 43758.5453, 1.0)

static func replace_materials(root: Node3D, replacements: Dictionary) -> void:
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var instance := child as MeshInstance3D
		if replacements.has(instance.material_override):
			instance.material_override = replacements[instance.material_override]

static func contact_shadow(parent: Node3D) -> MeshInstance3D:
	if _shadow_material == null:
		var shader := Shader.new()
		shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.025, 0.022, 0.018);
	ALPHA = (1.0 - smoothstep(0.32, 1.0, d)) * 0.52;
}
"""
		_shadow_material = ShaderMaterial.new()
		_shadow_material.shader = shader
		_shadow_mesh = PlaneMesh.new()
		_shadow_mesh.size = Vector2(2.35, 1.95)
	var instance := MeshInstance3D.new()
	instance.mesh = _shadow_mesh
	instance.material_override = _shadow_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

static func place_shadow(shadow: MeshInstance3D, actor: Node3D, floor_height: float) -> void:
	shadow.visible = actor.visible
	shadow.position = Vector3(actor.position.x, floor_height, actor.position.z)
	shadow.scale = Vector3(maxf(0.01, actor.scale.x), 1.0, maxf(0.01, actor.scale.z))
