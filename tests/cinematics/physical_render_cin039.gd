extends SceneTree
## Graphical preview of the material response, independent of the match.
## Use -- --event=mate or any other supported event.
const Response := preload("res://cinematics/film_physical_events.gd")
const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Rendering preview requires a display")
		quit(1)
		return
	var event := "mate"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--event="):
			event = arg.trim_prefix("--event=")
	root.size = Vector2i(768, 512)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	var stage := Node3D.new()
	root.add_child(stage)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = Vector3(30, 0.1, 30)
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = -0.05
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#424952")
	floor_mat.roughness = 0.84
	floor_mesh.material_override = floor_mat
	stage.add_child(floor_mesh)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#242a33")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c9d6e8")
	env.ambient_light_energy = 0.65
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48, -32, 0)
	key.light_energy = 1.65
	key.light_color = Color("#ffe7ca")
	stage.add_child(key)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(4.0, 3.8, 5.2)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var sheet := Image.create_empty(384 * 5, 256 * 2, false, Image.FORMAT_RGBA8)
	for i in range(WORLDS.size()):
		var rig := Response.new()
		stage.add_child(rig)
		rig.configure(WORLDS[i], event, true)
		rig.sample(0.71, Vector3(-2, 0.08, 0), Vector3.ZERO, 0.60)
		for _frame in range(3):
			await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.resize(384, 256, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(frame, Rect2i(0, 0, 384, 256), Vector2i((i % 5) * 384, (i / 5) * 256))
		rig.free()
	var output := "res://.godot/physical_039_render"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var result := sheet.save_png(output + "/" + event + ".png")
	print("CIN039 physical render ", event, " save=", result)
	stage.free()
	quit(0 if result == OK else 1)
