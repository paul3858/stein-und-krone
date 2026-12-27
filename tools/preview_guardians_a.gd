extends SceneTree
## Render a local contact sheet for each A world. Run with a graphical renderer.
## Outputs stay in .godot/quality-a/previews and are not project assets.

const Sculpt := preload("res://cinematics/film_guardian_sculpture_a.gd")
const Forms := preload("res://cinematics/guardian_forms.gd")
const OUT := "res://.godot/quality-a/previews"

func _initialize() -> void:
	call_deferred("_render")

func _light(stage: Node3D, angle: Vector3, color: Color, strength: float, shadow: bool) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = angle
	sun.light_color = color
	sun.light_energy = strength
	sun.shadow_enabled = shadow
	stage.add_child(sun)

func _render() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.size = Vector2i(1600, 760)
	for world: String in Sculpt.WORLDS:
		var stage := Node3D.new()
		root.add_child(stage)
		var env_node := WorldEnvironment.new()
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("#18222b")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("#b9ccdf")
		env.ambient_light_energy = 0.48
		env_node.environment = env
		stage.add_child(env_node)
		_light(stage, Vector3(-48, -30, 0), Color("#fff0dd"), 1.0, true)
		_light(stage, Vector3(-28, 145, 0), Color("#a6cfff"), 0.85, false)
		var floor_node := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(32, 18)
		var floor_ink := StandardMaterial3D.new()
		floor_ink.albedo_color = Color("#28343f")
		floor_ink.roughness = 0.82
		plane.material = floor_ink
		floor_node.mesh = plane
		floor_node.position.y = -0.035
		stage.add_child(floor_node)
		for i in range(Sculpt.ROLES.size()):
			var role: String = Sculpt.ROLES[i]
			var form := Forms.create_form(world, role, i % 2 == 0, false)
			stage.add_child(form)
			form.position.x = (float(i) - 2.5) * 2.15
			form.rotation.y = -0.26 if i % 2 == 0 else 0.26
			Sculpt.attach(form, world, role, i % 2 == 0)
			form.sample_form(1.0, 0.35, 0.38)
			Sculpt.sample(form, world, 1.0, 0.35, 0.38)
		var camera := Camera3D.new()
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.size = 6.1
		stage.add_child(camera)
		camera.position = Vector3(3.2, 3.7, 18)
		camera.look_at(Vector3(0, 0.95, 0))
		camera.current = true
		for _i in range(5):
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		print(world, " ", image.get_size(), " save=", image.save_png(OUT + "/" + world + ".png"))
		stage.queue_free()
		await process_frame
	quit()
