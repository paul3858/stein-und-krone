extends SceneTree
## Local visual proof, one image per world. Requires a non-headless renderer.
## Godot --path . --rendering-method gl_compatibility --audio-driver Dummy --script res://tests/cinematics/film_guardian_preview_b.gd

const Sculptures := preload("res://cinematics/film_guardian_sculpture_b.gd")
const OUTPUT := "res://.godot/quality-039-b/previews"

func _initialize() -> void:
	_render.call_deferred()

func _render() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	root.size = Vector2i(1600, 800)
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#17242f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b4cbe0")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.environment = env
	stage.add_child(environment)
	for config: Array in [[Vector3(-3,6,5),Color("#ffe3bd"),0.72], [Vector3(4,3,-4),Color("#8cddff"),0.9]]:
		var light := DirectionalLight3D.new()
		stage.add_child(light)
		light.position = Vector3(config[0])
		light.look_at(Vector3(0,0.8,0), Vector3.UP)
		light.light_color = Color(config[1])
		light.light_energy = float(config[2])
		light.shadow_enabled = true
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(30, 20)
	var floor := MeshInstance3D.new()
	floor.mesh = floor_mesh
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color("#253442")
	floor_mat.roughness = 0.7
	floor.material_override = floor_mat
	stage.add_child(floor)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.5
	camera.position = Vector3(0,3.2,11)
	camera.look_at(Vector3(0,0.87,0), Vector3.UP)
	camera.current = true
	for skin: String in Sculptures.SKINS:
		var group := Node3D.new()
		stage.add_child(group)
		for i in range(Sculptures.ROLES.size()):
			var form := Node3D.new()
			form.position.x = (float(i)-2.5)*2.05
			form.rotation.y = -0.23
			group.add_child(form)
			var rig := Node3D.new()
			rig.name = "Rig"
			form.add_child(rig)
			for joint: String in Sculptures.JOINTS:
				if joint == "mechanism":
					continue
				var pivot := Node3D.new()
				pivot.name = joint
				pivot.position = Sculptures.JOINTS[joint]
				rig.add_child(pivot)
			Sculptures.attach(form, skin, String(Sculptures.ROLES[i]), true)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var result := image.save_png(OUTPUT + "/" + skin + ".png")
		print("Preview ", skin, " status=", result)
		group.queue_free()
		await process_frame
	quit()
