extends "res://craft_arena.gd"

const Finish = preload("res://ornament_palette.gd")
const CLOSE_FLOOR = preload("res://theme_close_floor.gdshader")
const FLOOR_SCULPTURES := [
	preload("res://arena_models/coral.glb"),
	preload("res://arena_models/astral.glb"),
	preload("res://arena_models/porcelain.glb"),
	preload("res://arena_models/jade.glb"),
	preload("res://arena_models/aurora.glb"),
]
const PLATFORM_SCULPTURES := [
	preload("res://arena_models/platform_coral.glb"),
	preload("res://arena_models/platform_astral.glb"),
	preload("res://arena_models/platform_porcelain.glb"),
	preload("res://arena_models/platform_jade.glb"),
	preload("res://arena_models/platform_aurora.glb"),
]
var stone: Material
var metal: Material
var gem: Material
var shade: Material
var branch: CylinderMesh
var shard: PrismMesh
var world_root: Node3D
var world_bloom: StandardMaterial3D
var world_parts: Array[Node3D] = []
var world_rest: Array[Vector3] = []
var world_yaws: Array[float] = []
var world_petals: Array[MultiMesh] = []
var world_phase := 0.0
var world_strength := 1.0
var world_bright := true
var world_bead: SphereMesh

func _craft_floor() -> void:
	# Use each theme's own engraving in the main hall as well as close-ups.
	# The shared craft style only distinguishes three base material families.
	floor_material = ShaderMaterial.new()
	floor_material.shader = CLOSE_FLOOR
	floor_material.set_shader_parameter("ornament", (craft as Finish).ornament)
	floor_material.set_shader_parameter("room_layout", room_kind)
	floor_material.set_shader_parameter("warm_tint", craft.effect)
	floor_material.set_shader_parameter("cool_tint", craft.fill_color)
	floor_material.set_shader_parameter("surface_tint", craft.floor_light)
	var area := PlaneMesh.new()
	area.size = Vector2.ONE * (HALL_RADIUS * 2.0 + 1.0 if closed_interior else 72.0)
	_shape(self, area, floor_material, Vector3.UP * ground)

func _palette() -> void:
	var style: int = (craft as Finish).ornament
	var body := craft.plinth.lightened(0.10)
	match style:
		0, 2:
			body = craft.light_stone.lerp(craft.plinth, 0.32)
		3:
			body = craft.light_stone.lerp(craft.plinth, 0.48)
		4:
			body = craft.material_light.lerp(craft.plinth, 0.48)
	stone = _stone(body, 0.19, false)
	metal = _stone(craft.light_metal.lerp(craft.dark_metal, 0.42), 0.58, false)
	gem = _stone(craft.material_light, 0.22, false, craft.effect)
	shade = _stone(craft.dark_stone.darkened(0.22), 0.13, false)
	branch = CylinderMesh.new()
	branch.bottom_radius = 1.0
	branch.top_radius = 0.48
	branch.height = 1.0
	branch.radial_segments = 8
	branch.rings = 0
	shard = PrismMesh.new()
	shard.size = Vector3.ONE

func _gameplay_core() -> void:
	_palette()
	if not await _build_checkpoint():
		return
	_shell(shade, stone)
	# Each sculpture carries the same playable board at Y = -0.62.
	var platform := PLATFORM_SCULPTURES[(craft as Finish).ornament].instantiate() as Node3D
	platform.name = "Themenplattform"
	assembly.add_child(platform)
	for part: MeshInstance3D in platform.find_children("*", "MeshInstance3D", true, false):
		match String(part.name).to_lower():
			"stone": part.material_override = stone
			"metal": part.material_override = metal
			"gem": part.material_override = gem
			"shade": part.material_override = shade
			_: part.material_override = stone

func _gameplay() -> void:
	for side in range(4):
		if not await _build_checkpoint():
			return
		var wall := _wall_angle(side)
		_box(wall, Vector3(29.1,0.32,0.82), metal, Vector3(0,ground+0.17,-13.75))
		_box(wall, Vector3(29.1,0.18,0.65), metal, Vector3(0,10.8,-13.75))
		for bay in range(3):
			if not await _build_checkpoint():
				return
			var at := Vector3((bay-1)*8.8,ground+0.32,-13.15)
			var style: int = (craft as Finish).ornament
			var height := 12.6 if bay == 1 else [10.4, 10.1, 8.8, 10.8, 8.6][style] as float
			if (craft as Finish).ornament == 4:
				# Keep tall crystal formations against the outer wall, beyond the
				# camera's playable volume at every board rotation.
				at.z = -14.42
				height = 8.6
			_bay(wall, at, 7.3, height, bay+side)
		var style: int = (craft as Finish).ornament
		for gap: float in [-4.4, 4.4]:
			_interbay(wall, Vector3(gap, ground+0.32, -14.13 if style == 4 else -13.13), style)
		# Inlaid channels run around the board, clear of the playable squares.
		for lane in [-1,1]:
			_box(wall, Vector3(0.20,0.035,5.75), gem, Vector3(lane*6.35,ground+0.018,-9.6))
			for pin in range(8):
				_box(wall, Vector3(0.44,0.05,0.13), metal,
					Vector3(lane*6.35,ground+0.035,-7.0-pin*0.72))
		_floor_glyphs(wall)
		var yaw := side * PI * 0.5
		var prop := _scenery_group(Vector3(0, ground, -10.65).rotated(Vector3.UP, yaw), yaw)
		_floor_prop(prop, Vector3.ZERO, side)
		await _finish_scenery_group(prop)
		if not _can_build():
			return
		# Offset the smaller exhibits from the central sculpture on every side.
		# Their bases remain outside the playing area and the inlaid channels.
		for flank: float in [-1, 1]:
			var offset := _exhibit_offset(flank, side, 0.0)
			var exhibit := _scenery_group(offset.rotated(Vector3.UP, yaw), flank * 0.23 + 2.0 * yaw)
			_floor_exhibit(exhibit, side + (1 if flank > 0 else 0))
			await _finish_scenery_group(exhibit)
			if not _can_build():
				return
		if side % 2 == 0:
			# Alternate warm reflected light and the theme's cool accent without
			# introducing additional lights for every wall bay.
			var tint := craft.effect if side == 0 else craft.key_color.lerp(craft.effect, 0.42)
			_lamp(wall.to_global(Vector3(0,5.7,-11.2)), tint, 0.52, 8.0)

func _inlay_line(p: Node3D, a: Vector3, b: Vector3, width: float, material: Material) -> void:
	var d := b-a
	var line := _box(p, Vector3(d.length(),0.018,width), material, a.lerp(b,0.5))
	line.rotation.y = -atan2(d.z,d.x)

func _interbay(p: Node3D, at: Vector3, style: int) -> void:
	# Visible piers divide the large wall bays. Their profiles follow each hall.
	_box(p, Vector3(1.05, 0.23, 0.85), shade, at+Vector3.UP*0.115)
	_box(p, Vector3(0.90, 0.12, 0.78), metal, at+Vector3.UP*0.28)
	match style:
		0:
			# Branching reef growth over a narrow, faceted spine.
			_taper(p,at+Vector3.UP*0.33,at+Vector3.UP*8.6,0.27,stone)
			for tier in range(4):
				var root := at+Vector3.UP*(1.55+tier*1.72)
				for sign_value: float in [-1,1]:
					var tip := root+Vector3(sign_value*0.52,0.94,0.18)
					_taper(p,root,tip,0.105,stone)
					_crystal(p,tip-Vector3.UP*0.05,Vector3(sign_value*0.3,1,0),0.38,gem)
		1:
			# Brass meridian strip with a vertical sequence of stars.
			_box(p,Vector3(0.50,8.8,0.44),stone,at+Vector3.UP*4.74)
			_box(p,Vector3(0.07,8.25,0.06),metal,at+Vector3(0,4.72,0.25))
			for star in range(5):
				var c := at+Vector3(0,1.30+star*1.70,0.30)
				_crystal(p,c,Vector3.UP,0.42,gem)
				_bar(p,c+Vector3(-0.25,0.21,0),c+Vector3(0.25,0.21,0),0.045,metal)
		2:
			# Fluted glazed pilasters and cobalt-colored tile bands.
			_box(p,Vector3(0.72,7.9,0.55),stone,at+Vector3.UP*4.29)
			for flute in range(3):
				_box(p,Vector3(0.055,7.25,0.055),gem,at+Vector3((flute-1)*0.20,4.32,0.30))
			for band in range(4):
				_box(p,Vector3(0.79,0.13,0.62),metal,at+Vector3.UP*(0.66+band*2.35))
			_box(p,Vector3(1.00,0.23,0.74),stone,at+Vector3.UP*8.35)
		3:
			# Stacked octagonal jade seals and stepped capitals.
			_step(p,0.39,0.31,7.8,at+Vector3.UP*0.34,stone,8)
			for tier in range(4):
				var c := at+Vector3.UP*(1.1+tier*1.93)
				var seal := _box(p,Vector3(0.47,0.47,0.14),metal,c+Vector3.BACK*0.33)
				seal.rotation.z = PI*0.25
				var inset := _box(p,Vector3(0.29,0.29,0.15),gem,c+Vector3.BACK*0.38)
				inset.rotation.z = PI*0.25
			_step(p,0.49,0.31,0.27,at+Vector3.UP*8.14,metal,8)
		4:
			# Slanted fins catch the existing key light along the ice walls.
			for fin in range(3):
				var root := at+Vector3((fin-1)*0.24,0.34,0.06*fin)
				var blade := _crystal(p,root,Vector3(-0.055+fin*0.015,1,0),6.0+fin*0.75,
					gem if fin == 1 else stone)
				blade.scale.x *= 0.24
				blade.scale.z *= 0.22

func _floor_prop(p: Node3D, at: Vector3, _phase: int) -> void:
	# The Blender-authored sculptures are grouped by material. Their meshes join
	# the surrounding static architecture in _finish_assembly.
	var sculpture := FLOOR_SCULPTURES[(craft as Finish).ornament].instantiate() as Node3D
	p.add_child(sculpture)
	sculpture.position = at
	for part: MeshInstance3D in sculpture.find_children("*", "MeshInstance3D", true, false):
		match String(part.name).to_lower():
			"stone": part.material_override = stone
			"metal": part.material_override = metal
			"gem": part.material_override = gem
			"shade": part.material_override = shade
			_: part.material_override = stone
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if (craft as Finish).ornament == 2:
		# The central porcelain vessel supports a hanging lamp above its rim.
		_bar(p,at+Vector3(0.66,0.18,0),at+Vector3(0.66,2.95,0),0.065,metal)
		_bar(p,at+Vector3(0.66,2.95,0),at+Vector3(0,2.95,0),0.065,metal)

func _exhibit_offset(flank: float, side: int, height: float) -> Vector3:
	return Vector3(flank*(4.45+0.12*(side%2)), ground+height,
		-8.65 if flank < 0 else -9.25)

func _floor_exhibit(p: Node3D, variant: int) -> void:
	# Smaller, distinct exhibits flank the principal sculpture in each gallery.
	match (craft as Finish).ornament:
		0:
			# Reef outcrops, open tube sponges and branching coral.
			_step(p,0.77,0.60,0.20,Vector3.ZERO,shade,7)
			for i in range(3):
				var a := TAU*float(i)/3.0 + variant*0.42
				var at := Vector3(cos(a)*0.38,0.19,sin(a)*0.38)
				var height := 0.35 + 0.14*((i+variant)%3)
				_step(p,0.15,0.21,height,at,stone,10)
				_ring(p,at+Vector3.UP*height,0.22,0.042,gem)
				_step(p,0.14,0.14,0.018,at+Vector3.UP*(height+0.006),shade,10)
			for i in range(5):
				var a := TAU*float(i)/5.0
				var d := Vector3(cos(a),0,sin(a))
				var joint := d*0.22+Vector3.UP*(0.62+0.05*(i%2))
				_taper(p,Vector3.UP*0.19,joint,0.075,stone)
				_taper(p,joint,joint+d*0.15+Vector3.UP*0.24,0.043,metal)
				_crystal(p,joint,Vector3.UP+d*0.35,0.18,gem)
		1:
			# A low instrument plinth and engraved observation dial.
			_step(p,0.70,0.66,0.15,Vector3.ZERO,shade,12)
			_step(p,0.57,0.41,0.20,Vector3.UP*0.15,metal,12)
			_step(p,0.24,0.15,0.39,Vector3.UP*0.34,stone,10)
			_ring(p,Vector3.UP*0.73,0.40,0.045,metal)
			for i in range(8):
				var a := TAU*float(i)/8.0
				_crystal(p,Vector3(cos(a)*0.47,0.30,sin(a)*0.47),Vector3.UP,0.13,gem)
		2:
			# Glazed vessels of unequal height with foot rings and collars.
			_box(p,Vector3(1.38,0.15,1.02),shade,Vector3.UP*0.075)
			_box(p,Vector3(1.26,0.055,0.91),metal,Vector3.UP*0.166)
			for i in range(3):
				var at := Vector3((i-1)*0.38,0.20,0.17 if i != 1 else -0.14)
				var h := 0.37 + 0.16*((i+variant)%3)
				_step(p,0.16,0.19,0.09,at,metal,12)
				_step(p,0.15,0.23,h*0.45,at+Vector3.UP*0.09,stone,14)
				_step(p,0.23,0.10,h*0.40,at+Vector3.UP*(0.09+h*0.45),stone,14)
				_step(p,0.10,0.15,h*0.19,at+Vector3.UP*(0.09+h*0.85),stone,14)
				_ring(p,at+Vector3.UP*(0.09+h*1.04),0.16,0.035,gem)
			_bar(p,Vector3(0.57,0.19,0),Vector3(0.57,1.61,0),0.065,metal)
			_bar(p,Vector3(0.57,1.61,0),Vector3(0,1.61,0),0.065,metal)
		3:
			# Stepped jade tablets with raised square seals.
			_box(p,Vector3(1.35,0.16,0.99),shade,Vector3.UP*0.08)
			_box(p,Vector3(1.16,0.11,0.80),metal,Vector3.UP*0.215)
			for i in range(3):
				var at := Vector3((i-1)*0.36,0.27,0.07 if i%2 else -0.07)
				var h := 0.51 + 0.18*((i+variant)%3)
				_box(p,Vector3(0.28,h,0.31),stone,at+Vector3.UP*h*0.5)
				_box(p,Vector3(0.34,0.09,0.36),metal,at+Vector3.UP*h)
				var seal := _box(p,Vector3(0.18,0.18,0.06),gem,at+Vector3(0,h*0.61,0.18))
				seal.rotation.z = PI*0.25
		4:
			# Inclined ice fans rise from dark fractured rock.
			_step(p,0.75,0.57,0.18,Vector3.ZERO,shade,6)
			_step(p,0.55,0.43,0.09,Vector3.UP*0.18,metal,6)
			for i in range(7):
				var a := TAU*float(i)/7.0 + variant*0.2
				var d := Vector3(cos(a),0,sin(a))
				var fin := _crystal(p,Vector3.UP*0.27+d*0.18,Vector3.UP+d*0.48,
					0.49+0.16*((i+variant)%3),gem if i%2 else stone)
				fin.scale.z *= 0.64
			_crystal(p,Vector3.UP*0.27,Vector3.UP+Vector3.RIGHT*0.20,1.03,gem)

func _build_finished() -> void:
	super._build_finished()
	if closed_interior and world_root == null:
		_make_world_motion()
	set_process(world_root != null and motion_allowed)

func _make_world_motion() -> void:
	world_root = _group(self, Vector3.ZERO)
	world_root.name = "Weltbewegung"
	world_bloom = StandardMaterial3D.new()
	world_bloom.albedo_color = craft.material_light
	world_bloom.emission_enabled = true
	world_bloom.emission = craft.effect
	world_bloom.emission_energy_multiplier = 0.8
	world_bloom.metallic = 0.28
	world_bloom.roughness = 0.30
	world_bead = SphereMesh.new()
	world_bead.radius = 0.10
	world_bead.height = 0.20
	world_bead.radial_segments = 8
	world_bead.rings = 4
	var style: int = (craft as Finish).ornament
	var height := [0.83, 1.09, 1.61, 1.34, 1.82][style] as float
	for side in range(4):
		var wing := _group(world_root, Vector3.ZERO, PI*side*0.5)
		var offsets: Array[Vector3] = []
		var yaws: Array[float] = []
		var scales: Array[float] = []
		for flank: float in [-1, 1]:
			offsets.append(_exhibit_offset(flank, side, height))
			yaws.append(flank*0.23+side*PI*0.5)
			scales.append(1.0)
		# Larger accents sit on the principal sculpture, visible over the board.
		var crown_height := [2.14, 1.54, 2.95, 1.30, 2.42][style] as float
		var front_offset := 0.75 if style == 3 else 0.0
		offsets.append(Vector3(0,ground+crown_height,-10.65+front_offset))
		yaws.append(0.0)
		scales.append([2.0,1.0,1.2,1.45,1.5][style] as float)
		for index in range(offsets.size()):
			var offset := offsets[index]
			var part := _group(wing, offset, yaws[index])
			part.scale = Vector3.ONE*scales[index]
			part.name = "Bewegung%d" % world_parts.size()
			world_parts.append(part)
			world_rest.append(offset)
			world_yaws.append(part.rotation.y)
			match style:
				0:
					# The crown opens and closes, with one instanced draw per cluster.
					_shape(part,world_bead,world_bloom,Vector3.ZERO).scale = Vector3(1.0,0.65,1.0)
					var petals := MultiMesh.new()
					petals.transform_format = MultiMesh.TRANSFORM_3D
					petals.mesh = shard
					petals.instance_count = 6
					petals.custom_aabb = AABB(Vector3(-0.4,-0.1,-0.4),Vector3(0.8,0.5,0.8))
					var fan := MultiMeshInstance3D.new()
					fan.multimesh = petals
					fan.material_override = world_bloom
					fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					part.add_child(fan)
					world_petals.append(petals)
				1:
					# The nested rings revolve as one instrument around the star.
					if index == 2:
						# An outer meridian clears the stationary 0.73 m armillary.
						_ring(part,Vector3.ZERO,0.88,0.035,metal,true)
						for marker in [0.0,0.55,2.1,3.8,4.2]:
							var point := Vector3(cos(marker)*0.86,sin(marker)*0.86,0)
							_shape(part,world_bead,world_bloom,point).scale = Vector3.ONE*0.70
					else:
						_ring(part,Vector3.ZERO,0.43,0.042,metal,true)
						var orbit := _ring(part,Vector3.ZERO,0.32,0.035,world_bloom,true)
						orbit.rotation.y = 0.72
						_shape(part,world_bead,world_bloom,Vector3.ZERO)
				2:
					# A porcelain lantern hangs below its fixed bracket.
					_bar(part,Vector3.ZERO,Vector3.DOWN*0.35,0.035,metal)
					_step(part,0.10,0.18,0.10,Vector3.DOWN*0.74,stone,12)
					_step(part,0.18,0.18,0.23,Vector3.DOWN*0.64,world_bloom,12)
					_step(part,0.18,0.10,0.10,Vector3.DOWN*0.41,stone,12)
					for rib in range(6):
						var a := TAU*rib/6.0
						var d := Vector3(cos(a)*0.18,0,sin(a)*0.18)
						_bar(part,d+Vector3.DOWN*0.64,d+Vector3.DOWN*0.41,0.025,metal)
				3:
					# A slowly rotating jade seal hovers over the carved tablets.
					var seal := _box(part,Vector3(0.37,0.37,0.09),metal,Vector3.ZERO)
					seal.rotation.z = PI*0.25
					var inset := _box(part,Vector3(0.25,0.25,0.10),world_bloom,Vector3.ZERO)
					inset.rotation.z = PI*0.25
				4:
					# A lifted shard and its smaller satellites catch the light.
					_crystal(part,Vector3.DOWN*0.17,Vector3.UP+Vector3.RIGHT*0.20,0.43,world_bloom)
					for shard_index in range(3):
						var a := TAU*shard_index/3.0
						_crystal(part,Vector3(cos(a)*0.21,-0.10,sin(a)*0.21),
							Vector3.UP,0.16,world_bloom)
			# Batch each pivot's static parts, keeping the pivot independently movable.
			_merge_static(part)
	_update_world_pose()
	_apply_world_light()

func set_motion(reduced: bool, breeze: float) -> void:
	super.set_motion(reduced, breeze)
	set_process(world_root != null and motion_allowed)
	_apply_world_light()

func present(strength: float, bright: bool, polish: Polish) -> void:
	super.present(strength, bright, polish)
	world_strength = strength
	world_bright = bright
	_apply_world_light()

func _process(delta: float) -> void:
	if not motion_allowed or not is_visible_in_tree() or world_root == null:
		return
	world_phase = fmod(world_phase+delta, 200.0*PI)
	_update_world_pose()
	if world_bright:
		_apply_world_light()

func _update_world_pose() -> void:
	if craft == null:
		return
	var style: int = (craft as Finish).ornament
	for i in range(world_parts.size()):
		var part := world_parts[i]
		var t := world_phase + float(i)*0.71
		match style:
			0:
				part.rotation.z = sin(t*1.18)*0.13
				part.rotation.y = world_yaws[i]+sin(t*0.74)*0.12
				_pose_coral_petals(world_petals[i],t)
			1:
				part.rotation.z = t*0.45
				part.rotation.y = world_yaws[i]+sin(t*0.32)*0.18
			2:
				part.rotation.z = sin(t*1.02)*0.42
			3:
				part.rotation.y = world_yaws[i]+t*0.36
				part.position.y = world_rest[i].y+sin(t*1.22)*0.085
			4:
				part.rotation.z = sin(t*0.87)*0.40
				part.position.y = world_rest[i].y+sin(t*1.35)*0.28
				part.position.x = world_rest[i].x+sin(t*0.72)*0.10

func _pose_coral_petals(petals: MultiMesh, t: float) -> void:
	var opening := 0.13+0.83*(0.5-0.5*cos(t*1.35))
	for i in range(6):
		var a := TAU*i/6.0
		var radial := Vector3(cos(a),0,sin(a))
		var direction := Vector3.UP*cos(opening)+radial*sin(opening)
		var basis := Basis(Quaternion(Vector3.UP,direction)).scaled_local(Vector3(0.065,0.22,0.065))
		petals.set_instance_transform(i,Transform3D(basis,radial*0.07+direction*0.11))

func _apply_world_light() -> void:
	if craft == null:
		return
	var variation := sin(world_phase*1.12) if motion_allowed and world_bright else 0.0
	if world_bloom != null:
		world_bloom.emission_energy_multiplier = (0.78+variation*0.44) * (1.0 if world_bright else 0.45)
	for i in range(fixtures.size()):
		var wave := sin(world_phase*0.91+i*1.7) if motion_allowed and world_bright else 0.0
		fixtures[i].light_energy = world_strength*fixture_output[i]*craft.practical_lighting \
			* (1.0+wave*0.24 if world_bright else 0.46)

func _floor_glyphs(p: Node3D) -> void:
	var v: int = (craft as Finish).ornament
	for bay in range(3):
		var center := Vector3((bay-1)*3.20,ground+0.022,-8.25)
		match v:
			0:
				# Scallop shells open toward the board.
				var root := center+Vector3.BACK*0.49
				for rib in range(9):
					var a := PI*float(rib)/8.0
					var tip := root+Vector3(cos(a)*0.74,0,-sin(a)*0.96)
					_inlay_line(p,root,tip,0.035,gem if rib%2 else metal)
			1:
				# Meridian discs with cardinal marks.
				_ring(p,center,0.78,0.035,metal)
				_ring(p,center,0.48,0.025,gem)
				for tick in range(12):
					var a := TAU*float(tick)/12.0
					var d := Vector3(cos(a),0,sin(a))
					_inlay_line(p,center+d*0.52,center+d*0.73,0.038,metal)
			2:
				# Glazed tile rosettes with a stepped outline.
				for petal in range(4):
					var a := TAU*float(petal)/4.0
					var dir := Vector3(cos(a),0,sin(a))
					var tile := _box(p,Vector3(0.30,0.025,0.30),gem,center+dir*0.36)
					tile.rotation.y = PI*0.25
				_ring(p,center,0.73,0.035,metal)
			3:
				# Interlocking jade lozenges.
				for diamond in range(3):
					var c := center+Vector3((diamond-1)*0.42,0,0)
					var points := [Vector3(-0.31,0,0),Vector3(0,0,0.52),Vector3(0.31,0,0),Vector3(0,0,-0.52)]
					for edge in range(4):
						_inlay_line(p,c+points[edge],c+points[(edge+1)%4],0.035,gem if diamond == 1 else metal)
			4:
				# Parallel, sweeping aurora bands.
				for band in range(4):
					var last := center+Vector3(-0.78,0,(band-1.5)*0.22)
					for step in range(1,7):
						var t := float(step)/6.0
						var next := center+Vector3(lerpf(-0.78,0.78,t),0,(band-1.5)*0.22+sin(t*PI)*0.27)
						_inlay_line(p,last,next,0.035,gem if band%2 else metal)
						last = next

func _closeup() -> void:
	_palette()
	# Low relief is visible from the steep cinematic angle. Keep the centre
	# clear for the moving pieces and the entire foreground free of obstacles.
	_box(assembly, Vector3(16,3.8,0.42), shade, Vector3(0,ground+1.9,-4.75))
	_box(assembly, Vector3(15.7,0.15,0.54), metal, Vector3(0,ground+0.10,-4.46))
	match room_kind:
		Camera.Event.ROOK_CAPTURE:
			# Repeated narrow piers form a defensive gallery.
			for bay in range(5):
				if not await _build_checkpoint():
					return
				_close_bay((bay-2)*2.34, 2.17, 1.12, bay)
		Camera.Event.PROMOTION:
			# The rear architecture rises toward the central opening.
			for bay in range(3):
				if not await _build_checkpoint():
					return
				_close_bay((bay-1)*3.50, 3.28, 1.65 if bay == 1 else 0.93, bay+1)
		Camera.Event.QUEEN_CAPTURE:
			# A wide central alcove frames the two smaller side bays.
			_close_bay(0.0, 4.30, 1.43, 2)
			_close_bay(-3.65, 2.30, 1.05, 0)
			_close_bay(3.65, 2.30, 1.05, 1)
		Camera.Event.MATE:
			# Paired pillars and a lower central dais give a ceremonial symmetry.
			_close_bay(-2.50, 3.18, 1.58, 0)
			_close_bay(2.50, 3.18, 1.58, 2)
			_close_bay(0.0, 1.70, 0.76, 1)
	_close_floor_relief()

func _close_bay(x: float, width: float, height: float, variation: int) -> void:
	_bay(assembly, Vector3(x,ground+0.13,-3.65), width, height, variation+room_kind)

func _close_floor_relief() -> void:
	# Flush metal edging and radial joints frame the action without lifting
	# the subjects. The four events use different outlines.
	var y := ground + 0.006
	var radius := 2.24 if room_kind == Camera.Event.PROMOTION else 2.58
	var count := 8 if room_kind in [Camera.Event.ROOK_CAPTURE, Camera.Event.MATE] else 32
	for i in range(count):
		var a := TAU * float(i) / float(count)
		var b := TAU * float(i+1) / float(count)
		var first := Vector3(cos(a)*radius,y,sin(a)*radius)
		var next := Vector3(cos(b)*radius,y,sin(b)*radius)
		_inlay_line(assembly,first,next,0.035,metal)
		var direction := Vector3(cos(a),0,sin(a))
		_inlay_line(assembly,direction*(radius+0.06)+Vector3.UP*y,
			direction*(radius+0.20)+Vector3.UP*y,0.048,gem)

func _taper(parent: Node3D, a: Vector3, b: Vector3, radius: float, material: Material) -> void:
	var stem := _shape(parent, branch, material, a.lerp(b,0.5))
	stem.scale = Vector3(radius, a.distance_to(b), radius)
	stem.quaternion = Quaternion(Vector3.UP, (b-a).normalized())

func _crystal(parent: Node3D, at: Vector3, direction: Vector3, length: float, material: Material) -> MeshInstance3D:
	var fin := _shape(parent, shard, material, at+direction.normalized()*length*0.5)
	fin.scale = Vector3(length*0.30,length,length*0.32)
	fin.quaternion = Quaternion(Vector3.UP, direction.normalized())
	return fin

func _bay(parent: Node3D, at: Vector3, width: float, height: float, variation: int) -> void:
	var variant: int = (craft as Finish).ornament
	_box(parent, Vector3(width,0.16,0.72), metal, at)
	_box(parent, Vector3(width*0.94,0.12,0.63), stone, at+Vector3.UP*0.15)
	match variant:
		0: _reef(parent, at, width, height, variation)
		1: _observatory(parent, at, width, height, variation)
		2: _porcelain(parent, at, width, height)
		3: _jade(parent, at, width, height, variation)
		4: _aurora(parent, at, width, height, variation)
	_signature(parent, at, width, height, variation, variant)

func _signature(p: Node3D, at: Vector3, w: float, h: float, v: int, style: int) -> void:
	# Architectural details sit in front of each niche, outside the board and
	# cinematic action. The same designs scale down for the capture rooms.
	match style:
		0:
			# Hollow tube sponges and polyps grow around each coral arch.
			for side: float in [-1,1]:
				for tube in range(3):
					var base := at+Vector3(side*w*(0.39-tube*0.058),0.03,0.42+tube*0.055)
					var height := h*(0.14+0.052*((tube+v)%3))
					var radius := minf(w*0.042, height*0.23)
					_step(p,radius*0.75,radius,height,base,stone,10)
					_ring(p,base+Vector3.UP*height,radius*1.12,radius*0.22,gem)
					_step(p,radius*0.66,radius*0.66,0.016,base+Vector3.UP*(height+0.004),shade,10)
			for polyp in range(7):
				var a := TAU*float(polyp)/7.0
				var center := at+Vector3(cos(a)*w*0.075,h*(0.47+sin(a)*0.07),0.34)
				_crystal(p,center,Vector3(cos(a)*0.35,1,0.15),minf(w*0.075,h*0.13),gem)
		1:
			# Inlaid constellations flank the armillary instrument.
			for side: float in [-1,1]:
				var points: Array[Vector3] = []
				for star in range(5):
					var x := side*w*(0.23+0.034*star)
					var y := h*(0.30+0.10*star+0.06*sin(float(star+v)))
					var point := at+Vector3(x,y,0.42)
					points.append(point)
					_crystal(p,point-Vector3.UP*h*0.020,Vector3.UP,h*0.044,gem)
					if star > 0:
						_bar(p,points[star-1],point,clampf(w*0.009,0.018,0.065),metal)
			var hub := at+Vector3(0,h*0.55,0.52)
			var orbit := _ring(p,hub,minf(w*0.21,h*0.23),w*0.011,metal,true)
			orbit.rotation.y = 0.62 if v%2 else -0.62
		2:
			# Individually capped roof tiles, eave beads and hanging porcelain lamps.
			for tile in range(11):
				var x := (float(tile)/10.0-0.5)*w*0.76
				var cap := at+Vector3(x,h*0.80,0.53)
				_bar(p,cap+Vector3.UP*h*0.06,cap-Vector3.UP*h*0.03,clampf(w*0.023,0.04,0.15),stone)
				_step(p,w*0.018,w*0.016,h*0.023,cap-Vector3.UP*h*0.047,gem,8)
			for side: float in [-1,1]:
				var lamp := at+Vector3(side*w*0.34,h*0.47,0.49)
				_bar(p,lamp,lamp+Vector3.UP*h*0.18,w*0.012,metal)
				_step(p,w*0.032,w*0.055,h*0.043,lamp-Vector3.UP*h*0.075,stone,12)
				_step(p,w*0.055,w*0.032,h*0.045,lamp-Vector3.UP*h*0.032,gem,12)
				_ring(p,lamp-Vector3.UP*h*0.030,w*0.058,w*0.012,metal)
		3:
			# Key-pattern lattice and suspended square seals distinguish the palace.
			for side: float in [-1,1]:
				for row in range(3):
					var c := at+Vector3(side*w*0.36,h*(0.22+row*0.18),0.49)
					var dx := w*0.052
					var dy := h*0.052
					_bar(p,c+Vector3(-dx,-dy,0),c+Vector3(-dx,dy,0),w*0.012,metal)
					_bar(p,c+Vector3(-dx,dy,0),c+Vector3(dx,dy,0),w*0.012,metal)
					_bar(p,c+Vector3(dx,dy,0),c+Vector3(dx,-dy*0.25,0),w*0.012,metal)
					_bar(p,c+Vector3(dx,-dy*0.25,0),c+Vector3(0,-dy*0.25,0),w*0.012,gem)
			var seal := at+Vector3(0,h*0.64,0.52)
			var panel := _box(p,Vector3(w*0.085,h*0.13,0.13),gem,seal)
			panel.rotation.z = PI*0.25
		4:
			# Long ribbons of light travel across the faceted ice, with tiny shards.
			for band in range(3):
				var previous := at+Vector3(-w*0.44,h*(0.27+band*0.15),0.57)
				for segment in range(1,11):
					var t := float(segment)/10.0
					var point := at+Vector3(lerpf(-w*0.44,w*0.44,t),
						h*(0.27+band*0.15+sin(t*PI*1.45+band*0.20)*0.09),0.57)
					_bar(p,previous,point,clampf(w*0.012,0.025,0.09),gem if band != 1 else metal)
					previous = point

func _reef(p: Node3D, at: Vector3, w: float, h: float, v: int) -> void:
	# Curving reef buttresses divide the cavern into branching niches.
	for sign_value: float in [-1,1]:
		var root := at+Vector3(sign_value*w*0.40,0,0.15)
		var joint := root+Vector3(-sign_value*w*0.08,h*0.51,0)
		var top := at+Vector3(sign_value*w*0.12,h*0.94,0.12)
		_taper(p,root,joint,w*0.048,stone)
		_taper(p,joint,top,w*0.039,stone)
		for twig in range(4):
			var start := root.lerp(joint,0.35+twig*0.15)
			var tip := start+Vector3(sign_value*w*(0.11+twig*0.024),h*(0.16+twig*0.03),0.18)
			_taper(p,start,tip,w*0.017,metal)
			_crystal(p,tip-Vector3.UP*0.10,Vector3(sign_value*0.3,1,0.2),w*0.075,gem)
	var center := at+Vector3.UP*h*(0.46+0.025*(v%2))
	for fan in range(9):
		var a := PI*float(fan)/8.0
		var tip := center+Vector3(cos(a)*w*0.24,sin(a)*h*0.23,0.15)
		_taper(p,center-Vector3.UP*h*0.11,tip,w*0.012,metal if fan%2 else gem)
	_ring(p,center,w*0.105,w*0.012,metal,true)

func _observatory(p: Node3D, at: Vector3, w: float, h: float, v: int) -> void:
	for sign_value: float in [-1,1]:
		var pier := at+Vector3(sign_value*w*0.42,0,0)
		_step(p, w*0.067,w*0.045,h*0.84,pier,stone,8)
		for band in range(4):
			_ring(p,pier+Vector3.UP*h*(0.10+band*0.22),w*0.066,w*0.012,metal)
	var center := at+Vector3(0,h*0.55,0.20)
	var radius := minf(w*0.31,h*0.31)
	_ring(p,center,radius,w*0.015,metal,true)
	var orbit := _ring(p,center,radius*0.76,w*0.010,gem,true)
	orbit.rotation.y = 0.69 if v%2 else -0.69
	_crystal(p,center-Vector3.UP*radius*0.32,Vector3.UP,radius*0.64,gem)
	for ray in range(12):
		var a := TAU*ray/12.0
		var dir := Vector3(cos(a),sin(a),0)
		_bar(p,center+dir*radius*0.85,center+dir*radius,0.038,gem)
	_bar(p,at+Vector3.UP*h*0.05,center-Vector3.UP*radius,0.13,metal)

func _porcelain(p: Node3D, at: Vector3, w: float, h: float) -> void:
	_box(p,Vector3(w*0.58,h*0.65,0.50),stone,at+Vector3.UP*h*0.325)
	for tier in range(3):
		var span := w*(0.94-tier*0.16)
		var y := h*(0.38+tier*0.21)
		_box(p,Vector3(span,0.17,0.94),metal,at+Vector3.UP*y)
		_box(p,Vector3(span*0.79,0.24,0.79),stone,at+Vector3.UP*(y+0.16))
		for sign_value: float in [-1,1]:
			_bar(p,at+Vector3(sign_value*span*0.36,y,0.36),
				at+Vector3(sign_value*span*0.52,y+h*0.07,0.36),0.11,gem)
	for col in range(5):
		var x := (col-2)*w*0.105
		_box(p,Vector3(0.052,h*0.27,0.10),metal,at+Vector3(x,h*0.18,0.30))
	for row in range(3):
		_box(p,Vector3(w*0.52,0.055,0.11),gem,at+Vector3(0,h*(0.09+row*0.085),0.32))

func _jade(p: Node3D, at: Vector3, w: float, h: float, v: int) -> void:
	for sign_value: float in [-1,1]:
		var pillar := at+Vector3(sign_value*w*0.31,0,0)
		_step(p,w*0.082,w*0.061,h*0.75,pillar,stone,8)
		for level in range(4):
			_step(p,w*0.088,w*0.088,h*0.025,pillar+Vector3.UP*h*(0.13+level*0.18),metal,8)
		_crystal(p,pillar+Vector3.UP*h*0.76,Vector3(sign_value*0.15,1,0),h*0.18,gem)
	for tier in range(3):
		_box(p,Vector3(w*(0.60+tier*0.15),h*0.058,0.72),stone,at+Vector3.UP*h*(0.72+tier*0.066))
		_box(p,Vector3(w*(0.62+tier*0.15),0.055,0.77),metal,at+Vector3.UP*h*(0.74+tier*0.066))
	for i in range(3):
		var x := (i-1)*w*0.15
		var drop := at+Vector3(x,h*(0.54-0.025*absi(i-1)),0.30)
		_bar(p,drop,drop+Vector3.UP*h*0.19,0.055,metal)
		_crystal(p,drop-Vector3.UP*h*0.075,Vector3.UP,h*0.085,gem)
	_ring(p,at+Vector3.UP*h*0.28,w*0.11,w*0.016,metal,true)

func _aurora(p: Node3D, at: Vector3, w: float, h: float, v: int) -> void:
	for fin in range(7):
		var u := float(fin)/6.0
		var base := at+Vector3((u-0.5)*w*0.80,0,0.15*(fin%2))
		var dir := Vector3(-0.18+u*0.10,1,0.005)
		var length := h*(0.44+0.43*sin(PI*u)+0.04*((fin+v)%2))
		var main := _crystal(p,base,dir,length,gem if fin%3 == 0 else stone)
		var small := _crystal(p,base+Vector3(0.18,0,0.18),Vector3(-0.34,1,0),length*0.34,metal)
		if closed_interior:
			# Wall reliefs remain thin enough to stay behind the playable view.
			main.scale.z *= 0.22
			small.scale.z *= 0.30
	for stripe in range(3):
		var last := at+Vector3(-w*0.42,h*(0.27+stripe*0.13),0.45)
		for j in range(1,7):
			var x := float(j)/6.0
			var next := at+Vector3(lerpf(-w*0.42,w*0.42,x),h*(0.27+stripe*0.13)+sin(x*PI)*h*0.09,0.45)
			_bar(p,last,next,0.045,gem)
			last = next
