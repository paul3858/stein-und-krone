extends SceneTree
## Renders the six film silhouettes from a fixed angle for visual inspection.

const Forms := preload("res://cinematics/guardian_forms.gd")
const ROLES := ["P", "N", "B", "R", "Q", "K"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(1280, 800)
	var skin := "stone"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skin = arg.trim_prefix("--skin=")
	var stage := Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#28343a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ced9e2")
	env.ambient_light_energy = 0.65
	var environment := WorldEnvironment.new()
	environment.environment = env
	stage.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-48, -32, 0)
	light.light_energy = 1.4
	light.shadow_enabled = true
	stage.add_child(light)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(30, 30)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#414b51")
	floor_mat.roughness = 0.8
	floor_node.material_override = floor_mat
	floor_node.position.y = -0.02
	stage.add_child(floor_node)
	for i in range(ROLES.size()):
		var form := Forms.create_form(skin, ROLES[i], true)
		stage.add_child(form)
		form.position = Vector3((i % 3 - 1) * 2.7, 0.0, -1.45 if i < 3 else 1.45)
		form.call("sample_form", 1.0, 0.0, 0.5)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.0
	camera.position = Vector3(3.0, 5.2, 10.0)
	camera.look_at(Vector3(0, 0.8, 0), Vector3.UP)
	camera.current = true
	for i in range(4):
		await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://.godot/action033-forms-%s.png" % skin)
	quit(0 if result == OK else 1)
