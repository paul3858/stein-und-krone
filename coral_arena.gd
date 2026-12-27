extends "res://theme_arena.gd"
## Moving, softly focused water light on the reef floor only.

const WATER_LIGHT = preload("res://coral_water_light.gdshader")

var water_light: ShaderMaterial
var floor_projection: MeshInstance3D

func _craft_floor() -> void:
	super._craft_floor()
	if not closed_interior:
		return
	water_light = ShaderMaterial.new()
	water_light.shader = WATER_LIGHT
	var floor_patch := PlaneMesh.new()
	floor_patch.size = Vector2.ONE * (HALL_RADIUS * 2.0 - 0.12)
	floor_projection = _shape(self, floor_patch, water_light, Vector3.UP * (ground + 0.012))
	floor_projection.name = "Wasserlicht"
	floor_projection.visible = not background_reduced
	floor_projection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _background_effects_changed() -> void:
	super._background_effects_changed()
	if is_instance_valid(floor_projection):
		floor_projection.visible = not background_reduced

func _process(delta: float) -> void:
	super._process(delta)
	if water_light != null and motion_allowed and not background_reduced and is_visible_in_tree():
		water_light.set_shader_parameter("phase", world_phase)

func present(strength: float, bright: bool, polish: Polish) -> void:
	super.present(strength, bright, polish)
	if water_light != null:
		water_light.set_shader_parameter("strength", strength * (1.0 if bright else 0.18))
