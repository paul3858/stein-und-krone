extends "res://chess_stage.gd"


const CraftPalette = preload("res://craft_palette.gd")
const Piece = preload("res://craft_piece.gd")
const Drives = preload("res://craft_drives.gd")
const Wood = preload("res://forest_meshes.gd")
const SURFACE = preload("res://crafted_surface.gdshader")

var craft: CraftPalette
var core_colors: Array[Material] = []


func _ready() -> void:
	craft = palette as CraftPalette
	core_colors = [
		_core(craft.material_light.lightened(0.13)),
		_core(craft.material_light.darkened(0.17)),
	]
	super._ready()


func surface_material(color: Color, grain: float, roughness: float, relief: float, planar := false) -> Material:
	if craft.theme == CraftPalette.Style.CLOCK and (not planar and grain <= 10.0 or planar and color == palette.dark_tile):
		return Wood.wood(color, grain, roughness, relief, planar)
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("accent", craft.effect)
	mat.set_shader_parameter("craft", int(craft.theme))
	mat.set_shader_parameter("detail", grain)
	mat.set_shader_parameter("depth", relief)
	mat.set_shader_parameter("roughness", roughness)
	mat.set_shader_parameter("planar", planar)
	var metalness := 0.65 if craft.theme == CraftPalette.Style.CLOCK else 0.0
	if craft.theme == CraftPalette.Style.FORGE:
		metalness = 0.61 if color.get_luminance() > 0.36 else 0.13
		mat.set_shader_parameter("heat", craft.edge_emission if not planar and color == craft.dark_stone else 0.0)
	mat.set_shader_parameter("metalness", metalness)
	return mat


func piece_model() -> StonePiece:
	var model := Piece.new()
	model.theme = craft.theme
	model.crest_color = craft.material_light
	return model


func finish_model(model: StonePiece, symbol: String, body: Material, trim: Material) -> void:
	OriginalRelief.decorate(model, symbol, trim, ["forge", "winter", "clock"][craft.theme])
	var wide := symbol.to_lower() in ["r", "k"]
	match craft.theme:
		CraftPalette.Style.FORGE:
			var radius := 0.35 if wide else 0.317
			for facet in range(5):
				var angle := TAU * float(facet) / 5.0 + PI / 5.0
				var point := Vector3(sin(angle) * radius * 0.966, 0.052, cos(angle) * radius * 0.966)
				_detail_box(model, point, Vector3(0.107, 0.031, 0.019), trim, angle)
				_detail_box(model, point + Vector3(sin(angle), 0.0, cos(angle)) * 0.013,
					Vector3(0.050, 0.011, 0.008), _accent(trim), angle)
		CraftPalette.Style.WINTER:
			var radius := 0.341 if wide else 0.308
			for direction: float in [-1, 1]:
				var origin := Vector3(0, 0.126, direction * radius * 0.90)
				for arm in range(3):
					var shard := _detail_box(model, origin, Vector3(0.079, 0.014, 0.017), _accent(trim))
					shard.rotation.z = arm * PI / 3.0
		CraftPalette.Style.CLOCK:
			for direction: float in [-1, 1]:
				var radius := (0.346 if wide else 0.316) * direction
				var seat := _detail_box(model, Vector3(0, 0.096, radius), Vector3(0.092, 0.062, 0.018), trim)
				seat.rotation.z = PI * 0.25
				_detail_box(model, Vector3(0, 0.096, radius + direction * 0.014),
					Vector3(0.043, 0.040, 0.013), body).rotation.z = -PI * 0.25


func _core(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.37
	material.metallic = 0.46 if craft.theme == CraftPalette.Style.CLOCK else 0.15
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = craft.edge_emission
	return material


func _accent(trim: Material) -> Material:
	return core_colors[0] if trim == trim_colors[0] else core_colors[1]


func _gem(parent: Node3D, at: Vector3, radius: float, length: float, material: Material,
		sides := 6) -> MeshInstance3D:
	var crystal := PrismMesh.new()
	crystal.size = Vector3(radius * 1.6, length, radius)
	if sides > 3:
		var facet := CylinderMesh.new()
		facet.top_radius = radius * 0.25
		facet.bottom_radius = radius
		facet.height = length
		facet.radial_segments = sides
		return shape(parent, facet, material, at)
	return shape(parent, crystal, material, at)


func _detail_box(parent: Node3D, at: Vector3, size: Vector3, material: Material, angle := 0.0) -> MeshInstance3D:
	var part := shape(parent, beveled_box(size, minf(0.025, minf(size.x, size.z) * 0.21)), material, at)
	part.rotation.y = angle
	return part


func _jewel_crest(model: Node3D, at: Vector3, size: Vector3, trim: Material) -> void:
	var crest := _detail_box(model, at, size, _accent(trim))
	crest.name = "Kern"
	crest.rotation.z = PI * 0.25


func _wheel(parent: Node3D, at: Vector3, size: float, teeth: int, body: Material, shaft: Material) -> Node3D:
	var hub := Node3D.new()
	parent.add_child(hub)
	hub.position = at
	shape(hub, Drives.gear(size, teeth, size * 0.23), body, Vector3.ZERO)
	for i in range(3):
		var spoke := _detail_box(hub, Vector3.ZERO, Vector3(size * 1.48, size * 0.13, size * 0.15), body)
		spoke.rotation.z = PI * i / 3.0
	_ball(hub, size * 0.23, size * 0.41, shaft, Vector3.BACK * size * 0.10)
	return hub

