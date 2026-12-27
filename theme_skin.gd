extends "res://craft_skin.gd"

const OrnamentPalette = preload("res://ornament_palette.gd")
var theme_meshes: Array[Mesh] = []
var theme_mats: Array[Material] = []

func _ready() -> void:
    super._ready()
    var v := (stage.palette as OrnamentPalette).ornament
    for i in range(3):
        var mesh: PrimitiveMesh
        match v:
            0:
                var branch := PrismMesh.new()
                branch.size = Vector3(0.38 + i * 0.13, 1.65, 0.45)
                mesh = branch
            1:
                var ring := TorusMesh.new()
                ring.inner_radius = 0.54 + i * 0.04
                ring.outer_radius = 0.76 + i * 0.03
                ring.rings = 12
                ring.ring_segments = 5
                mesh = ring
            2:
                var tile := BoxMesh.new()
                tile.size = Vector3(0.88, 0.15 + i * 0.08, 0.65)
                mesh = tile
            3:
                var gem := PrismMesh.new()
                gem.size = Vector3(0.71, 0.83 + i * 0.19, 0.72)
                mesh = gem
            4:
                var shard := PrismMesh.new()
                shard.size = Vector3(0.22, 1.8, 0.35 + i * 0.13)
                mesh = shard
        theme_meshes.append(mesh)
    # Keep the facets of large shards visible under the arena lighting.
    var shard_accent := Stage.glowing(craft.effect, 0.12 if preferences.intense_lights else 0.045)
    shard_accent.roughness = 0.38
    shard_accent.metallic = 0.12
    theme_mats = [stage.stone_colors[0], stage.stone_colors[1], shard_accent]

func _fragments(parent: Node3D, direction: Vector3, strength: float, seconds: float,
        symbol: String, count: int, minor := false) -> void:
    var variant := (stage.palette as OrnamentPalette).ornament
    var tween := parent.create_tween().set_parallel(true)
    var motion := Vector3.ONE if minor else fracture_motion(symbol)
    for i in range(count):
        var a := TAU * float(i) / maxf(1, count) + random.randf_range(-0.15, 0.15)
        var axis := Vector3(cos(a), 0, sin(a))
        var origin := axis * 0.10 + Vector3.UP * random.randf_range(0.08, 0.45)
        var radius := (0.25 if minor else 0.55 + strength * 0.42) * random.randf_range(0.70, 1.25) * motion.x
        var size := random.randf_range(0.035, 0.075) if minor else random.randf_range(0.06, 0.13)
        var form := Vector3.ONE if minor else fragment_form(symbol, i)
        var mat: Material = theme_mats[2] if i % 4 == 0 and preferences.intense_lights else theme_mats[absi(i) % 2]
        var shard := Stage.shape(parent, theme_meshes[i % 3], mat, origin)
        shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        if preferences.reduced_motion:
            shard.position = axis * 0.12 + Vector3.UP * 0.06
            shard.scale = form * size
            tween.tween_property(shard, "scale", Vector3.ONE * 0.001, maxf(0.02, minf(seconds, 0.18)))
            continue
        _theme_flight(0.0, shard, origin, axis, direction, radius, size, a, variant, minor, motion, form)
        tween.tween_method(_theme_flight.bind(shard, origin, axis, direction, radius, size, a, variant, minor, motion, form),
            0.0, 1.0, maxf(0.02, seconds * random.randf_range(0.72, 0.98)))

func _theme_flight(t: float, shard: MeshInstance3D, origin: Vector3, axis: Vector3,
        direction: Vector3, radius: float, size: float, angle: float, variant: int, minor: bool,
        motion: Vector3, form: Vector3) -> void:
    var p := 1.0 - pow(1.0 - t, 2.0)
    var path := axis
    var lift := 0.38
    var spin := Vector3(3.0, angle, 4.0)
    match variant:
        0:
            path = (axis + direction * 0.85 * motion.z).normalized()
            lift = 0.62
            spin = Vector3(2.0, angle, 6.0)
        1:
            path = axis.rotated(Vector3.UP, p * 1.65)
            lift = 0.24
            spin = Vector3(0.8, 5.0, angle)
        2:
            path = (axis + direction * 0.35 * motion.z).normalized()
            lift = 0.29
            spin = Vector3(7.0, angle, 1.0)
        3:
            path = axis.rotated(Vector3.UP, p * -0.65)
            lift = 0.48
            spin = Vector3(1.0, angle, 2.0)
        4:
            path = axis.rotated(Vector3.UP, p * 0.48)
            lift = 0.75
            spin = Vector3(0.4, angle, 1.7)
    shard.position = origin * (1.0 - p) + path * radius * p
    shard.position.y = lerpf(origin.y, 0.018, p) + sin(PI * t) * lift * motion.y * (0.35 if minor else 1.0)
    shard.rotation = spin * t
    shard.scale = form * size * (1.0 - smoothstep(0.76, 1.0, t))

func move_piece(piece: Node3D, symbol: String, start: Vector3, target: Vector3, progress: float,
        contact: float, striking: bool, leap_over: bool = false, gentle: bool = false,
        starting_gesture: float = 0.0) -> void:
    var variant := (stage.palette as OrnamentPalette).ornament
    var age := clampf(progress / contact, 0.0, 1.0)
    var wave := sin(PI * age) if not gentle else 0.0
    var offset: float = [0.018, 0.035, -0.012, 0.009, 0.046][variant] * wave * sin(age * TAU) * (1.25 if striking else 1.0)
    super.move_piece(piece, symbol, start, target, progress + offset * contact, contact,
        striking, leap_over, gentle, starting_gesture)
    if not gentle:
        piece.rotation.y += wave * [0.04, 0.11, 0.02, -0.04, 0.07][variant]

func renewal(point: Vector3, symbol: String, seconds: float) -> void:
    audio.play_effect("umwandlung", 0.85)
    _event_shape(point, seconds, 1)

func victory_effect(piece: StonePiece, seconds: float) -> void:
    if not is_instance_valid(piece):
        return
    audio.play_effect("sieg", 0.46)
    _event_shape(piece.position, seconds, 2)

func _event_shape(point: Vector3, seconds: float, mode: int) -> void:
    var root := _effect("Themenereignis", point)
    if not preferences.reduced_motion:
        var tween := root.create_tween().set_parallel(true)
        var variant := (stage.palette as OrnamentPalette).ornament
        var count := 6 + variant
        for i in range(count):
            var a := TAU * float(i) / count
            var shard := Stage.shape(root, theme_meshes[i % 3], theme_mats[2] if preferences.intense_lights else theme_mats[0], Vector3.ZERO)
            shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            _event_part(0.0, shard, a, variant, mode)
            tween.tween_method(_event_part.bind(shard, a, variant, mode), 0.0, 1.0, maxf(0.05, seconds))
    root.create_tween().tween_interval(maxf(seconds, 0.05)).finished.connect(root.queue_free)

func _event_part(t: float, shard: MeshInstance3D, angle: float, variant: int, mode: int) -> void:
    var envelope := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(0.63, 1.0, t))
    var a := angle + t * (0.3 + variant * 0.47) * (1 if mode == 1 else -1)
    var r := lerpf(0.75, 0.27, t) if mode == 1 else lerpf(0.24, 1.15, t) * (1.32 if mode == 3 else (0.72 if mode == 4 else 1.0))
    shard.position = Vector3(cos(a) * r, 0.16 + sin(PI * t) * (0.7 + variant * 0.14), sin(a) * r)
    shard.rotation = Vector3(t * (variant + 1), a, t * 2.4)
    shard.visible = envelope > 0.001
    shard.scale = Vector3.ONE * maxf(0.0001, 0.18 * envelope)



func shatter(point: Vector3, symbol: String, strength: float, seconds: float, direction := Vector3.ZERO) -> void:
    super.shatter(point, symbol, strength, seconds, direction)
    if preferences.reduced_motion or seconds < 0.1:
        return
    var kind := symbol.to_lower()
    if kind == "q" or kind == "r":
        _event_shape(point, minf(seconds, 0.72), 3 if kind == "q" else 4)

