extends "res://ornament_hall.gd"

const CoralArena = preload("res://coral_arena.gd")

func create_geometry(_colors: Stage.Palette) -> Geometry:
	return CoralArena.new()
