extends SceneTree
## Local visual review of the baked film sculptures. Use a graphical renderer.
## Example
## --script res://tools/film_sculpture_gallery.gd -- --skin=stone --view=three_quarter

const Forms := preload("res://cinematics/guardian_forms.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const SculptA := preload("res://cinematics/film_guardian_sculpture_a.gd")
const SculptB := preload("res://cinematics/film_guardian_sculpture_b.gd")
const ROLE_NAMES := ["Bauer", "Springer", "Läufer", "Turm", "Dame", "König"]

var stage: Node3D
var camera: Camera3D
var labels: Array[Label] = []
var markers: Array[Vector3] = []

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Die Figurenansicht benötigt einen grafischen Renderer.")
		quit(1)
		return
	var skins: Array = Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS
	var view := "three_quarter"
	var output := "res://.godot/film-gallery-039"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--skin="):
			skins = [arg.trim_prefix("--skin=")]
		elif arg.begins_with("--view="):
			view = arg.trim_prefix("--view=")
		elif arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	root.size = Vector2i(1440, 900)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	for skin: String in skins:
		if not (Manifest.FIRST_WORLDS.has(skin) or Manifest.SECOND_WORLDS.has(skin)):
			push_error("Unbekannte Spielwelt: " + skin)
			quit(1)
			return
		_build(skin, view)
		for i in range(5):
			await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png("%s/%s-%s.png" % [output, skin, view])
		stage.queue_free()
		for child: Node in root.get_children():
			if child is CanvasLayer:
				child.queue_free()
		await process_frame
		if result != OK:
			quit(1)
			return
	quit()

func _build(skin: String, view: String) -> void:
	labels.clear()
	markers.clear()
	stage = Node3D.new()
	root.add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#202932")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c7d8e6")
	env.ambient_light_energy = 0.64
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)
	for direction: Vector3 in [Vector3(-0.5, -0.8, -0.6), Vector3(0.7, -0.4, 0.3)]:
		var light := DirectionalLight3D.new()
		light.basis = Basis.looking_at(direction.normalized(), Vector3.UP)
		light.light_color = Color("#ffe2bc") if direction.x < 0 else Color("#9dc8ff")
		light.light_energy = 1.65 if direction.x < 0 else 0.65
		light.shadow_enabled = direction.x < 0
		stage.add_child(light)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(40, 40)
	var floor_node := MeshInstance3D.new()
	floor_node.mesh = floor_mesh
	var floor_ink := StandardMaterial3D.new()
	floor_ink.albedo_color = Color("#3d4952")
	floor_ink.roughness = 0.78
	floor_node.material_override = floor_ink
	floor_node.position.y = -0.035
	stage.add_child(floor_node)
	for i in range(Manifest.ROLES.size()):
		var role: String = Manifest.ROLES[i]
		var path := Manifest.sculpture_path(skin, role)
		var baked := ResourceLoader.exists(path)
		var form := Forms.create_form(skin, role, true, not baked)
		if baked:
			if Manifest.FIRST_WORLDS.has(skin):
				SculptA.attach(form, skin, role, true)
			else:
				SculptB.attach(form, skin, role, true)
		stage.add_child(form)
		form.position = Vector3((i % 3 - 1) * 2.8, 0, -1.65 if i < 3 else 1.65)
		form.call("sample_form", 1.0, 0.25, 0.42)
		markers.append(form.position + Vector3(0, 0.02, 0.78))
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 7.2
	var angle := 0.0 if view == "front" else (2.55 if view == "back" else 0.48)
	camera.position = Vector3(sin(angle) * 12.0, 5.2, cos(angle) * 12.0)
	camera.look_at(Vector3(0, 0.7, 0), Vector3.UP)
	camera.current = true
	var overlay := CanvasLayer.new()
	root.add_child(overlay)
	var title := Label.new()
	title.text = "%s  ·  Filmfiguren  ·  %s" % [skin.capitalize(), view.replace("_", " ")]
	title.position = Vector2(28, 16)
	title.add_theme_font_size_override("font_size", 26)
	overlay.add_child(title)
	for i in range(ROLE_NAMES.size()):
		var label := Label.new()
		label.text = ROLE_NAMES[i]
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_constant_override("outline_size", 4)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size.x = 130
		overlay.add_child(label)
		labels.append(label)
		label.position = camera.unproject_position(markers[i]) - Vector2(65, 0)
