extends "res://craft_hall.gd"

const Forge = preload("res://ornament_forge_arena.gd")
const Winter = preload("res://ornament_winter_arena.gd")
const Clock = preload("res://ornament_clock_arena.gd")

func create_geometry(colors: Stage.Palette) -> Geometry:
    match (colors as CraftPalette).theme:
        CraftPalette.Style.FORGE:
            return Forge.new()
        CraftPalette.Style.WINTER:
            return Winter.new()
        _:
            return Clock.new()

