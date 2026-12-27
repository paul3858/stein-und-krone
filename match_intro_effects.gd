extends Node3D
## Short-lived, batched material fragments and light waves for the match entrance.
## The simulation uses world-space metres, seconds and gravity.

const MAX_FRAGMENTS := 112
const MAX_RINGS := 24
const GRAVITY := 9.81
const STYLE_SHAPES := {
	"stone": "chip", "forest": "leaf", "forge": "spark", "winter": "crystal",
	"clockwork": "metal", "coral": "bubble", "astral": "metal",
	"porcelain": "chip", "jade": "leaf", "aurora": "crystal",
}

var style := "stone"
var lights := true
var colors := PackedColorArray([Color("#d6b384"), Color("#fff1c8")])
var fragments: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var fragment_batch: MultiMeshInstance3D
var ring_batch: MultiMeshInstance3D
var final_batch: MultiMeshInstance3D
var finale_light: OmniLight3D
var rng := RandomNumberGenerator.new()
var final_age := -1.0
var final_point := Vector3.ZERO

func configure(id: String, palette_colors: PackedColorArray, allow_lights: bool) -> void:
	style = id if STYLE_SHAPES.has(id) else "stone"
	lights = allow_lights
	if palette_colors.size() >= 2:
		colors = palette_colors
	rng.seed = 7013 + STYLE_SHAPES.keys().find(style) * 317
	fragment_batch = _batch(_fragment_mesh(STYLE_SHAPES[style]), MAX_FRAGMENTS, false)
	add_child(fragment_batch)
	ring_batch = _batch(_ring_mesh(), MAX_RINGS, true)
	add_child(ring_batch)
	# A thin shared mesh keeps the wide travelling wave from obscuring pieces.
	var final_ring := TorusMesh.new()
	final_ring.inner_radius = 0.4965
	final_ring.outer_radius = 0.5
	final_ring.rings = 80
	final_ring.ring_segments = 4
	final_batch = _batch(final_ring, 2, true)
	final_batch.material_override = ring_batch.material_override
	add_child(final_batch)
	if lights:
		finale_light = OmniLight3D.new()
		finale_light.shadow_enabled = false
		finale_light.omni_range = 8.5
		finale_light.light_energy = 0.0
		finale_light.light_color = colors[1]
		add_child(finale_light)

func _batch(mesh: Mesh, capacity: int, translucent: bool) -> MultiMeshInstance3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.53
	material.metallic = 0.30 if style in ["forge", "clockwork", "astral"] else 0.06
	if style == "coral" and not translucent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.roughness = 0.13
		material.metallic = 0.12
	if translucent:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	elif style in ["forge", "aurora", "astral"] and lights:
		material.emission_enabled = true
		material.emission = colors[0]
		material.emission_energy_multiplier = 0.35
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = capacity
	multi.visible_instance_count = 0
	var result := MultiMeshInstance3D.new()
	result.multimesh = multi
	result.material_override = material
	result.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	result.custom_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 32, 64))
	return result

func _fragment_mesh(shape: String) -> Mesh:
	match shape:
		"bubble":
			var sphere := SphereMesh.new()
			sphere.radius = 0.5
			sphere.height = 1.0
			sphere.radial_segments = 8
			sphere.rings = 4
			return sphere
		"leaf":
			var surface := SurfaceTool.new()
			surface.begin(Mesh.PRIMITIVE_TRIANGLES)
			var v := [Vector3(0, 0, -0.65), Vector3(-0.4, 0, -0.08),
				Vector3(0, 0.14, 0), Vector3(0.4, 0, -0.08), Vector3(0, 0, 0.65)]
			for index: int in [0, 1, 2, 0, 2, 3, 1, 4, 2, 2, 4, 3]:
				surface.add_vertex(v[index])
			surface.generate_normals()
			return surface.commit()
		"crystal", "chip", "spark":
			var prism := PrismMesh.new()
			prism.size = Vector3(0.28, 1.85, 0.28) if shape == "spark" else Vector3(0.68, 1.25, 0.55)
			prism.left_to_right = 0.34
			return prism
		_:
			var box := BoxMesh.new()
			box.size = Vector3(0.65, 1.15, 0.65)
			return box

func _ring_mesh() -> Mesh:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.465
	torus.outer_radius = 0.5
	torus.rings = 32
	torus.ring_segments = 6
	return torus

## A limited burst. Bubbles rise, leaves drift, and hard fragments fall and rebound.
func burst(point: Vector3, weight: float, with_ring := true) -> void:
	var shape: String = STYLE_SHAPES[style]
	var count := clampi(roundi(4.0 + weight * 5.0), 4, 10)
	for i in range(count):
		if fragments.size() >= MAX_FRAGMENTS:
			break
		var angle := TAU * (float(i) + rng.randf_range(-0.35, 0.35)) / count
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var velocity := radial * rng.randf_range(0.55, 1.60) * (0.65 + weight * 0.30)
		velocity.y = rng.randf_range(0.95, 2.45) * (0.72 + weight * 0.22)
		var floating := shape in ["bubble", "leaf"]
		if floating:
			velocity.y *= 0.55
		var color := colors[0].lerp(colors[1], rng.randf_range(0.05, 0.72))
		if shape == "bubble":
			color.a = 0.72
		fragments.append({"position": point + radial * 0.12 + Vector3.UP * 0.025,
			"floor": point.y + 0.018, "velocity": velocity, "age": 0.0,
			"life": rng.randf_range(0.48, 0.78) if not floating else rng.randf_range(0.65, 0.95),
			"size": rng.randf_range(0.035, 0.075) * (0.8 + weight * 0.20),
			"rotation": Vector3(0.0, angle, -0.45) if shape == "spark" else Vector3(rng.randf(), angle, rng.randf()),
			"spin": Vector3(rng.randf_range(-4, 4), rng.randf_range(-4, 4), rng.randf_range(-4, 4)),
			"floating": floating, "color": color})
	if with_ring and lights and rings.size() < MAX_RINGS:
		rings.append({"point": point + Vector3.UP * 0.025, "age": 0.0,
			"life": 0.34 + weight * 0.045, "radius": 0.46 + weight * 0.16, "color": colors[1]})

func finale(point: Vector3) -> void:
	final_age = 0.0
	final_point = point
	if is_instance_valid(finale_light):
		finale_light.position = point + Vector3.UP * 0.8

func advance(delta: float) -> void:
	for i in range(fragments.size() - 1, -1, -1):
		var part := fragments[i]
		part.age = float(part.age) + delta
		if float(part.age) >= float(part.life):
			fragments.remove_at(i)
			continue
		var velocity: Vector3 = part.velocity
		var pos: Vector3 = part.position
		if bool(part.floating):
			velocity *= exp(-delta * 1.15)
			velocity.y += delta * (0.48 if style == "coral" else -0.32)
		else:
			velocity.y -= GRAVITY * delta
			velocity.x *= exp(-delta * 0.55)
			velocity.z *= exp(-delta * 0.55)
		pos += velocity * delta
		if not bool(part.floating) and pos.y < float(part.floor):
			pos.y = float(part.floor)
			velocity.y = absf(velocity.y) * 0.26
			velocity.x *= 0.66
			velocity.z *= 0.66
		part.position = pos
		part.velocity = velocity
		part.rotation = Vector3(part.rotation) + Vector3(part.spin) * delta
	if final_age >= 0.0:
		final_age += delta
		if final_age > 0.58:
			final_age = -1.0
			if is_instance_valid(finale_light):
				finale_light.light_energy = 0.0
		elif is_instance_valid(finale_light):
			var u := clampf(final_age / 0.58, 0.0, 1.0)
			finale_light.light_energy = 0.75 * sin(PI * pow(u, 0.75))
	for i in range(rings.size() - 1, -1, -1):
		rings[i].age = float(rings[i].age) + delta
		if float(rings[i].age) >= float(rings[i].life):
			rings.remove_at(i)
	_draw_batches()

func _draw_batches() -> void:
	if not is_instance_valid(fragment_batch) or not is_instance_valid(ring_batch):
		return
	var pieces := fragment_batch.multimesh
	pieces.visible_instance_count = fragments.size()
	for i in range(fragments.size()):
		var part := fragments[i]
		var u := clampf(float(part.age) / float(part.life), 0.0, 1.0)
		var size := float(part.size) * (1.0 - smoothstep(0.55, 1.0, u))
		var orientation := Basis.from_euler(Vector3(part.rotation)).scaled_local(Vector3.ONE * maxf(size, 0.0001))
		pieces.set_instance_transform(i, Transform3D(orientation, Vector3(part.position)))
		pieces.set_instance_color(i, Color(part.color))
	var waves := ring_batch.multimesh
	waves.visible_instance_count = rings.size()
	for i in range(rings.size()):
		var ring := rings[i]
		var u := clampf(float(ring.age) / float(ring.life), 0.0, 1.0)
		var radius := float(ring.radius) * lerpf(0.62, 1.72, 1.0 - pow(1.0 - u, 2.0))
		var color: Color = ring.color
		color.a = 0.56 * (1.0 - u)
		waves.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(radius * 2.0, 0.12, radius * 2.0)), Vector3(ring.point)))
		waves.set_instance_color(i, color)
	if is_instance_valid(final_batch):
		var finale_waves := final_batch.multimesh
		var visible_waves := 0
		if final_age >= 0.0 and lights:
			for i in range(2):
				var u := (final_age - float(i) * 0.075) / (0.58 - float(i) * 0.075)
				if u <= 0.0 or u >= 1.0:
					continue
				var radius := lerpf(0.48, 5.85, 1.0 - pow(1.0 - u, 1.7))
				var tint := colors[0].lerp(colors[1], 0.18 + float(i) * 0.10)
				tint.a = (0.34 - float(i) * 0.12) * sin(PI * u)
				finale_waves.set_instance_transform(visible_waves, Transform3D(
					Basis.IDENTITY.scaled(Vector3(radius * 2.0, 0.06, radius * 2.0)),
					final_point + Vector3.UP * (0.025 + float(i) * 0.003)))
				finale_waves.set_instance_color(visible_waves, tint)
				visible_waves += 1
		finale_waves.visible_instance_count = visible_waves

func clear_effects() -> void:
	fragments.clear()
	rings.clear()
	final_age = -1.0
	if is_instance_valid(finale_light):
		finale_light.light_energy = 0.0
	_draw_batches()
	hide()
