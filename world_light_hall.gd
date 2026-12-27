extends "res://ornament_hall.gd"

const WorldLightArena = preload("res://world_light_arena.gd")

func create_geometry(_colors: Stage.Palette) -> Geometry:
	return WorldLightArena.new()
