extends RefCounted

## Architectural details share the room bounds of the existing arenas.
static func build(arena, close: bool) -> void:
    var finish = arena.craft
    var base = arena._stone(finish.dark_stone, 0.28, false)
    var edge = arena._stone(finish.dark_metal, 0.62, false)
    var jewel = arena._stone(finish.material_light, 0.18, false, finish.effect)
    var count := 1 if close else 4
    for side in range(count):
        if not await arena._build_checkpoint():
            return
        var wall = arena.assembly if close else arena._wall_angle(side)
        var z := -6.0 if close else -13.1
        var width := 13.8 if close else 28.7
        arena._box(wall, Vector3(width, 0.35, 0.64), edge, Vector3(0, arena.ground + 0.22, z))
        var bays := 3 if close else 5
        for i in range(bays):
            var x := (float(i) - float(bays - 1) * 0.5) * (width / bays)
            var foot := Vector3(x, arena.ground + 0.4, z + 0.48)
            var h := (5.0 if close else 10.1) * (0.90 + 0.06 * float(i % 3))
            arena._box(wall, Vector3(1.05, 0.23, 1.05), edge, foot)
            match int(finish.ornament):
                0:
                    # Branching coral fans.
                    arena._bar(wall, foot, foot + Vector3(0, h * 0.70, 0), 0.23, base)
                    for j in range(7):
                        var spread := (float(j) - 3.0) / 3.0
                        var joint := foot + Vector3(spread * 1.15, h * 0.55, 0.12)
                        var tip := foot + Vector3(spread * 2.0, h * (0.98 - absf(spread) * 0.22), 0.14)
                        arena._bar(wall, foot + Vector3.UP * h * 0.26, joint, 0.12, edge)
                        arena._bar(wall, joint, tip, 0.10, jewel)
                1:
                    # Armillary rings and sight lines.
                    arena._bar(wall, foot, foot + Vector3.UP * h * 0.46, 0.27, base)
                    var center := foot + Vector3.UP * h * 0.68
                    arena._ring(wall, center, h * 0.23, 0.09, edge, true)
                    arena._ring(wall, center, h * 0.15, 0.06, jewel, true)
                    for j in range(8):
                        var a := TAU * j / 8.0
                        arena._bar(wall, center + Vector3(cos(a), sin(a), 0) * h * 0.15,
                            center + Vector3(cos(a), sin(a), 0) * h * 0.23, 0.06, edge)
                2:
                    # Tiered porcelain pavilion roofs.
                    arena._box(wall, Vector3(0.65, h * 0.78, 0.65), base, foot + Vector3.UP * h * 0.39)
                    for tier in range(3):
                        var y := h * (0.42 + tier * 0.19)
                        var span := (2.65 - tier * 0.43) * (0.70 if close else 1.0)
                        arena._box(wall, Vector3(span, 0.20, span * 0.55), edge, foot + Vector3.UP * y)
                        arena._box(wall, Vector3(span * 0.89, 0.10, span * 0.49), jewel, foot + Vector3.UP * (y + 0.13))
                3:
                    # Stepped jade pillars and diamond lattice.
                    for tier in range(4):
                        var span := 1.45 - tier * 0.23
                        arena._box(wall, Vector3(span, h * 0.23, span), base,
                            foot + Vector3.UP * h * (0.12 + tier * 0.24))
                        arena._box(wall, Vector3(span * 1.06, 0.13, span * 1.06), jewel,
                            foot + Vector3.UP * h * (0.23 + tier * 0.24))
                4:
                    # Slanted crystalline fins.
                    for j in range(5):
                        var prism := PrismMesh.new()
                        prism.size = Vector3(0.48, h * (0.65 + 0.07 * float(j)), 0.52)
                        var fin = arena._shape(wall, prism, jewel,
                            foot + Vector3((j - 2) * 0.39, h * (0.30 + 0.035 * float(j)), 0))
                        fin.rotation.z = -0.22

static func details(arena, close: bool) -> void:
    var finish = arena.craft
    var dark = arena._stone(finish.dark_metal, 0.58, false)
    var bright = arena._stone(finish.material_light, 0.25, false, finish.effect)
    for side in range(1 if close else 4):
        if not await arena._build_checkpoint():
            return
        var wall = arena.assembly if close else arena._wall_angle(side)
        var z := -5.72 if close else -12.78
        var width := 5.2 if close else 11.2
        for sign_value in [-1.0, 1.0]:
            var x: float = width * sign_value
            var y: float = arena.ground + (2.1 if close else 4.2)
            var center := Vector3(x, y, z)
            match int(finish.ornament):
                0:
                    # Suspended shell ribs around a coral medallion.
                    for j in range(7):
                        var a := PI * float(j) / 6.0
                        var tip := center + Vector3(cos(a) * 0.82, sin(a) * 1.12, 0.08)
                        arena._bar(wall, center - Vector3.UP * 0.32, tip, 0.065, bright)
                1:
                    # Constellation points joined by engraved sight lines.
                    var last := center + Vector3(-0.88, 0.0, 0)
                    for j in range(1, 6):
                        var next := center + Vector3(-0.88 + j * 0.35, sin(j * 2.0) * 0.66, 0.04)
                        arena._bar(wall, last, next, 0.038, dark)
                        arena._box(wall, Vector3(0.13, 0.13, 0.13), bright, next)
                        last = next
                2:
                    # Porcelain lattice insets.
                    for j in range(4):
                        var at := center + Vector3((j - 1.5) * 0.34, 0, 0.04)
                        arena._bar(wall, at - Vector3.UP * 0.52, at + Vector3(0.26, 0.0, 0), 0.052, bright)
                        arena._bar(wall, at + Vector3(0.26, 0.0, 0), at + Vector3.UP * 0.52, 0.052, bright)
                3:
                    # Jade hanging pendants.
                    for j in range(3):
                        var at := center + Vector3((j - 1) * 0.49, -abs(j - 1) * 0.21, 0)
                        arena._bar(wall, at + Vector3.UP * 0.9, at, 0.047, dark)
                        var gem := PrismMesh.new()
                        gem.size = Vector3(0.28, 0.55, 0.23)
                        arena._shape(wall, gem, bright, at - Vector3.UP * 0.24)
                4:
                    # Aurora crystal fluting.
                    for j in range(5):
                        var gem := PrismMesh.new()
                        gem.size = Vector3(0.17, 0.64 + 0.16 * float(j), 0.18)
                        var fin = arena._shape(wall, gem, bright, center + Vector3((j - 2) * 0.27, 0, 0))
                        fin.rotation.z = -0.22
