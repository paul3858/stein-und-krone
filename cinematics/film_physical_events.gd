extends Node3D
## A second, material-bound response in the film room. Unlike the airborne
## impact debris, these are solid, baked floor features. The response advances
## and settles on the film clock, including when seeking backwards.

const RESPONSE_SHADER := preload("res://cinematics/physical_039/material_response.gdshader")
const MESH_DIR := "res://cinematics/physical_039/meshes/"
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
## Base, exposed finish, roughness, metallic, and optional self-light.
const FINISHES := {
	"stone": [Color("#555a58"), Color("#c0aa86"), 0.88, 0.06, 0.04],
	"forest": [Color("#55432a"), Color("#a8b86b"), 0.82, 0.03, 0.05],
	"forge": [Color("#472c28"), Color("#ff9b43"), 0.47, 0.45, 0.42],
	"winter": [Color("#527d91"), Color("#d0efff"), 0.26, 0.17, 0.15],
	"clockwork": [Color("#785639"), Color("#e9bd73"), 0.38, 0.75, 0.10],
	"coral": [Color("#9b5465"), Color("#92e2cc"), 0.47, 0.10, 0.17],
	"astral": [Color("#504478"), Color("#c2b5ff"), 0.36, 0.44, 0.34],
	"porcelain": [Color("#aebaca"), Color("#dcb66f"), 0.22, 0.30, 0.06],
	"jade": [Color("#32735a"), Color("#c1d69b"), 0.32, 0.35, 0.10],
	"aurora": [Color("#427b90"), Color("#99ecd3"), 0.29, 0.30, 0.32],
}
const STRENGTH := {"castle": 0.64, "promotion": 0.78, "capture_rook": 0.83,
	"capture_queen": 1.0, "mate": 0.94}

var skin_id := "stone"
var event := "mate"
var lights_enabled := true
var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _self_light := 0.0
var _wheel_root: Node3D
var _wheels: Array[MeshInstance3D] = []

## Configure once per film, before or after entering the scene tree. All mesh
## resources are baked offline. A missing resource leaves the layer disabled.
func configure(id: String, kind: String, lights: bool) -> void:
	skin_id = id if FINISHES.has(id) else "stone"
	event = kind if kind in EVENTS else "mate"
	lights_enabled = lights
	if is_instance_valid(_mesh):
		_mesh.free()
	if is_instance_valid(_wheel_root):
		_wheel_root.free()
	_wheel_root = null
	_wheels.clear()
	_mesh = null
	_material = null
	var path := MESH_DIR + skin_id + "_" + event + ".res"
	var shape := ResourceLoader.load(path) as Mesh if ResourceLoader.exists(path) else null
	if shape == null:
		visible = false
		push_warning("Missing cinematic material response: " + path)
		return
	var finish: Array = FINISHES[skin_id]
	_material = ShaderMaterial.new()
	_material.shader = RESPONSE_SHADER
	_material.set_shader_parameter("base_color", finish[0])
	_material.set_shader_parameter("edge_color", finish[1])
	_material.set_shader_parameter("roughness", finish[2])
	_material.set_shader_parameter("metalness", finish[3])
	_self_light = float(finish[4])
	_material.set_shader_parameter("light_gain", _self_light if lights_enabled else 0.0)
	_mesh = MeshInstance3D.new()
	_mesh.name = "MaterialResponse"
	_mesh.mesh = shape
	_mesh.material_override = _material
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	if skin_id == "clockwork":
		_build_wheels()
	visible = false

func _build_wheels() -> void:
	_wheel_root = Node3D.new()
	_wheel_root.name = "Escapement"
	add_child(_wheel_root)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#d9aa67")
	brass.metallic = 0.78
	brass.roughness = 0.34
	for teeth: int in [20, 14, 10]:
		var wheel := MeshInstance3D.new()
		wheel.mesh = ResourceLoader.load(MESH_DIR + "clockwork_gear_%d.res" % teeth) as Mesh
		wheel.material_override = brass
		wheel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_wheel_root.add_child(wheel)
		_wheels.append(wheel)

## source and target are in the parent's local space. The film room floor is
## close to y=0. Clamping avoids raising the response when a figure leaps.
func sample(progress: float, source: Vector3, target: Vector3, contact: float) -> void:
	if _material == null:
		return
	var p := clampf(progress, 0.0, 1.0)
	var beat := clampf(contact, 0.32, 0.72)
	var front := smoothstep(beat - 0.115, beat + 0.115, p)
	var back := smoothstep(beat + 0.155, minf(0.99, beat + 0.31), p)
	visible = front > 0.001 and back < 0.999 and p < 0.99
	# Keep hidden transforms sampled as well. A backward seek must restore
	# the same mechanism pose before the next reveal.
	var center := target
	var delta := target - source
	delta.y = 0.0
	if event == "promotion":
		center = source
	elif event == "castle":
		center = source.lerp(target, 0.5)
	# The two castling stations retain the room's horizontal axis while the
	# king and rook pass each other, avoiding a sudden 180-degree reversal.
	if event == "castle":
		basis = Basis.IDENTITY.scaled_local(Vector3(clampf(delta.length() / 1.84, 0.72, 2.4), 1.0, 1.0))
	elif delta.length_squared() > 0.0025:
		var direction := delta.normalized()
		basis = Basis(Vector3.UP, atan2(-direction.z, direction.x))
	else:
		basis = Basis.IDENTITY
	position = Vector3(center.x, clampf(minf(source.y, target.y), 0.015, 0.085) + 0.015, center.z)
	_material.set_shader_parameter("front", front)
	_material.set_shader_parameter("back", back)
	var afterglow := 1.0 - smoothstep(beat + 0.06, beat + 0.30, p)
	var pulse := 0.74 + 0.26 * cos((p - beat) * 31.0)
	_material.set_shader_parameter("light_gain", _self_light * float(STRENGTH[event]) * afterglow * pulse if lights_enabled else 0.0)
	if is_instance_valid(_wheel_root):
		# The tooth pitch is identical on all wheels. Equal tangential travel
		# therefore gives opposite rotations scaled by their tooth counts.
		_wheel_root.position = Vector3.ZERO
		# Counter the castling station's stretch so teeth retain their pitch.
		_wheel_root.basis = basis.inverse() * basis.orthonormalized()
		var wind := smoothstep(beat - 0.11, minf(0.99, beat + 0.27), p) * TAU * 1.35
		var emerge := smoothstep(beat - 0.10, beat + 0.02, p) * (1.0 - back)
		var xs := [-0.70, -0.071, 0.373]
		var teeth := [20.0, 14.0, 10.0]
		for i in range(_wheels.size()):
			var wheel := _wheels[i]
			var onset := smoothstep(beat - 0.10 + i * 0.012, beat + 0.02 + i * 0.012, p)
			wheel.position = Vector3(xs[i], 0.0, -0.86 if event == "mate" else 0.86)
			var phase: float = (0.39 if i != 1 else 0.89) * TAU / float(teeth[i])
			wheel.rotation.y = phase + wind * (20.0 / teeth[i]) * (-1.0 if i == 1 else 1.0)
			wheel.scale = Vector3.ONE * maxf(0.0001, onset * emerge)
			wheel.visible = onset * emerge > 0.001
