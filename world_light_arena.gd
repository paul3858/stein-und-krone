extends "res://theme_arena.gd"
## The four halls project their own light pattern onto the floor outside the board.

const FLOOR_LIGHT = preload("res://world_light.gdshader")
var floor_light: ShaderMaterial
var floor_projection: MeshInstance3D

func _craft_floor() -> void:
	super._craft_floor()
	if not closed_interior:
		return
	floor_light = ShaderMaterial.new()
	floor_light.shader = FLOOR_LIGHT
	floor_light.set_shader_parameter("style", (craft as Finish).ornament)
	floor_light.set_shader_parameter("tint", craft.effect)
	floor_light.set_shader_parameter("secondary", craft.key_color)
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE * (HALL_RADIUS * 2.0 - 0.12)
	floor_projection = _shape(self, patch, floor_light, Vector3.UP * (ground + 0.012))
	floor_projection.name = "Lichtmuster"
	floor_projection.visible = not background_reduced
	floor_projection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _background_effects_changed() -> void:
	super._background_effects_changed()
	if is_instance_valid(floor_projection):
		floor_projection.visible = not background_reduced

func _process(delta: float) -> void:
	super._process(delta)
	if floor_light != null and motion_allowed and not background_reduced and is_visible_in_tree():
		floor_light.set_shader_parameter("phase", world_phase)

func present(strength: float, bright: bool, polish: Polish) -> void:
	super.present(strength, bright, polish)
	if floor_light != null:
		floor_light.set_shader_parameter("strength", strength * (1.0 if bright else 0.18))
