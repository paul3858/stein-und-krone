extends RefCounted

const Stage = preload("res://chess_stage.gd")

static func decorate(parent: Node3D, at: Vector3, radius: float, height: float,
        material: Material, trim: Material, variant: int, count: int) -> void:
    for i in range(count):
        var a := TAU * float(i) / float(count)
        var radial := Vector3(sin(a), 0, cos(a))
        var anchor := at + radial * radius
        if variant == 0:
            var branch := Stage.box(parent, Vector3(radius * 0.21, height * 0.72, radius * 0.20), material, anchor + Vector3.UP * height * 0.36)
            branch.rotation = Vector3(cos(a) * 0.31, a, -sin(a) * 0.31)
        elif variant == 2 or variant == 4:
            var shard := PrismMesh.new()
            shard.size = Vector3(radius * 0.30, height * 0.88, radius * 0.30)
            var point := Stage.shape(parent, shard, material, anchor + Vector3.UP * height * 0.44)
            point.rotation = Vector3(cos(a) * 0.18, a, -sin(a) * 0.18)
        else:
            var petal := Stage.box(parent, Vector3(radius * 0.32, height * 0.72, radius * 0.20), material, anchor + Vector3.UP * height * 0.36)
            petal.rotation = Vector3(0, a + PI * 0.25, 0.23 if variant == 1 else 0.0)
    Stage.torus(parent, radius * 1.02, radius * 0.055, trim, at + Vector3.UP * height * 0.12)

static func crest(parent: Node3D, symbol: String, variant: int, trim: Material, gem: Material) -> void:
    var kind := symbol.to_lower()
    var y := 0.34 if kind == "p" else (0.53 if kind in ["r", "n"] else 0.46)
    for face: float in [-1, 1]:
        var at := Vector3(0, y, face * 0.15)
        if variant == 0:
            var shell := PrismMesh.new()
            shell.size = Vector3(0.13, 0.19, 0.045)
            Stage.shape(parent, shell, gem, at)
        elif variant == 1:
            var ring := Stage.torus(parent, 0.085, 0.015, trim, at)
            ring.rotation.x = PI * 0.5
            Stage.box(parent, Vector3(0.049, 0.049, 0.039), gem, at).rotation.z = PI * 0.25
        elif variant == 2:
            for petal in range(3):
                var leaf := Stage.box(parent, Vector3(0.036, 0.115, 0.029), gem,
                    at + Vector3((petal - 1) * 0.041, 0, 0))
                leaf.rotation.z = (1 - petal) * 0.30
        elif variant == 3:
            for row in range(2):
                var bar := Stage.box(parent, Vector3(0.14 - row * 0.035, 0.025, 0.035),
                    gem, at + Vector3.UP * (row - 0.5) * 0.063)
                bar.rotation.z = PI * 0.25
        else:
            var shard := PrismMesh.new()
            shard.size = Vector3(0.065, 0.20, 0.043)
            for offset in range(2):
                var part := Stage.shape(parent, shard, gem, at + Vector3((offset - 0.5) * 0.07, 0, 0))
                part.rotation.z = -0.33

