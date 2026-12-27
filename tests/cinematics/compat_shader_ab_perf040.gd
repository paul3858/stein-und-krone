extends SceneTree
## Experimental Compatibility-only shader substitutions. No game resources are modified.
## Run a fresh graphical process with -- --skin=stone|forest --variant=baseline|stripped|flat|lite.

const BoardModels := preload("res://cinematics/film_board_models.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const WorldBase := preload("res://cinematics/world_base.gd")
const StoneShader := preload("res://stone.gdshader")

const STONE_LITE := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 stone_color : source_color;
uniform float texture_scale;
uniform float scene_visibility = 1.0;
uniform float stone_roughness;
uniform float relief;
uniform bool world_pattern;
uniform vec4 fracture;
uniform vec3 fracture_direction;
uniform sampler2D pattern_tex : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    if (scene_visibility < 0.998) {
        vec2 cell = floor(FRAGCOORD.xy);
        float threshold = fract(52.9829189 * fract(dot(cell, vec2(0.06711056, 0.00583715))));
        if (threshold >= scene_visibility) { discard; }
    }
    vec3 p = world_p * texture_scale;
    float strata = sin(dot(p, vec3(0.51, 0.87, 0.32)) + sin(dot(p, vec3(0.19, 0.23, 0.27))) * 1.85);
    float veins = smoothstep(0.78, 0.985, abs(strata));
    float grain = texture(pattern_tex, vec2(p.x + p.y * 0.37, p.z + p.y * 0.81) * 0.12).r - 0.90;
    ALBEDO = stone_color.rgb * (0.99 + strata * 0.026 + grain * 0.20 + veins * 0.082) * mix(0.29, 1.0, scene_visibility);
    ROUGHNESS = clamp(stone_roughness + grain * 0.08 - veins * 0.07, 0.19, 0.91);
    SPECULAR = 0.48;
}
"""
const FOREST_LITE := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
uniform vec4 low : source_color;
uniform vec4 high : source_color;
uniform bool bark_mode;
uniform sampler2D pattern_tex : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
void vertex() { world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    vec2 q = bark_mode ? vec2(world_p.x + world_p.z * 0.73, world_p.y * 0.19) : world_p.xz;
    float broad = texture(pattern_tex, q * 0.13).r;
    float grain = texture(pattern_tex, q * (bark_mode ? 1.1 : 1.7)).r;
    ALBEDO = mix(low.rgb, high.rgb, clamp((broad + grain) * 0.5, 0.0, 1.0));
    ROUGHNESS = 0.76 + grain * 0.21;
}
"""

var replacements: Dictionary = {}
var stripped_shaders: Dictionary = {}
var changed := 0

func _initialize() -> void:
	_run.call_deferred()

func substitute(node: Node, variant: String) -> void:
	if node is GeometryInstance3D:
		var geometry := node as GeometryInstance3D
		var material := geometry.material_override as ShaderMaterial
		if material != null and material.shader != null:
			var code := material.shader.code
			var stone := material.shader == StoneShader
			var forest := code.contains("uniform bool bark_mode;")
			if stone or forest:
				if not replacements.has(material):
					if variant == "flat":
						var flat := StandardMaterial3D.new()
						if stone:
							flat.albedo_color = material.get_shader_parameter("stone_color")
						else:
							flat.albedo_color = (material.get_shader_parameter("low") as Color).lerp(
								material.get_shader_parameter("high") as Color, 0.5)
						flat.roughness = 0.82
						replacements[material] = flat
					else:
						var shader_key: Variant = "stone" if stone else ("forest" if variant == "lite" else material.shader)
						if not stripped_shaders.has(shader_key):
							var shader := Shader.new()
							if variant == "lite":
								shader.code = STONE_LITE if stone else FOREST_LITE
							elif stone:
								# The cinematic world does not set the board fracture uniform.
								shader.code = code.substr(0, code.find("\tif (fracture.w > 0.0)")) + "}\n"
							else:
								# Keep the original color noise and omit derivative-based bump mapping.
								shader.code = code.substr(0, code.find("\tfloat height =")) + "}\n"
							stripped_shaders[shader_key] = shader
						var replacement := ShaderMaterial.new()
						replacement.shader = stripped_shaders[shader_key]
						for uniform: Dictionary in material.shader.get_shader_uniform_list():
							var value: Variant = material.get_shader_parameter(uniform.name)
							if value != null:
								replacement.set_shader_parameter(uniform.name, value)
						if variant == "lite":
							var texture_path := "res://cinematics/surfaces/%s.png" % ("stone" if stone else "forest")
							replacement.set_shader_parameter("pattern_tex", load(texture_path))
						replacements[material] = replacement
				geometry.material_override = replacements[material]
				changed += 1
	for child: Node in node.get_children():
		substitute(child, variant)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(2)
		return
	var skin := "stone"
	var variant := "baseline"
	var screenshot := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
		elif arg.begins_with("--variant="):
			variant = arg.trim_prefix("--variant=")
		elif arg.begins_with("--screenshot="):
			screenshot = arg.trim_prefix("--screenshot=")
	if skin not in ["stone", "forest"] or variant not in ["baseline", "stripped", "flat", "lite"]:
		quit(2)
		return
	root.size = Vector2i(1280, 800)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var host := Node3D.new()
	host.hide()
	root.add_child(host)
	var stage := BoardModels.create_stage(skin, host)
	if stage == null:
		quit(2)
		return
	for role: String in Manifest.ROLES:
		stage.call("prepare_piece", role)
		stage.call("prepare_piece", role.to_lower())
	var context := {"skin_id": skin, "event": "capture_queen", "attacker": "N", "victim": "Q",
		"intense_lights": true, "screen_shake": false, "piece_factory": Callable(stage, "make_piece"),
		"piece_factory_id": stage.get_instance_id()}
	var resources: Array[Resource] = []
	var paths := ["res://cinematics/world_%s.gd" % skin, Manifest.albedo_path(skin),
		Manifest.normal_path(skin), Manifest.reflection_path(skin), Manifest.physical_path(skin, "capture_queen")]
	for role: String in Manifest.sculpture_roles(context):
		paths.append(Manifest.sculpture_path(skin, role))
	paths.append_array(Manifest.room_paths(skin))
	for path: String in paths:
		if not path.is_empty() and ResourceLoader.exists(path):
			resources.append(ResourceLoader.load(path))
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.gui_disable_input = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.size = Vector2i(1280, 800)
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var world := (resources[0] as GDScript).new() as Node3D
	viewport.add_child(world)
	world.call("configure", context)
	if variant != "baseline":
		substitute(world, variant)
	for _i in range(3):
		await RenderingServer.frame_post_draw
	var contact := WorldBase.audio_contact_beat("capture_queen") + 0.025
	var times: Array[float] = []
	var started := Time.get_ticks_usec()
	for pose: float in [0.12, 0.36, contact, 0.82]:
		var before := Time.get_ticks_usec()
		world.call("sample", pose)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		times.append(float(Time.get_ticks_usec() - before) / 1000.0)
	print("PERF040 shader skin=", skin, " variant=", variant, " changed=", changed,
		" warm_ms=", times, " total_ms=", float(Time.get_ticks_usec() - started) / 1000.0)
	if not screenshot.is_empty():
		world.call("sample", contact)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png(screenshot)
	viewport.free()
	host.free()
	quit()
