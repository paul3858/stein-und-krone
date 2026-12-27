extends "res://stone_hall.gd"

const ForestGeometry = preload("res://forest_arena_geometry.gd")
const TITLES := ["Morgenlichtung", "Alter Baumstumpf", "Quellbecken", "Wurzelgewölbe", "Älteste Eiche"]


func location_names() -> Array:
	return TITLES


func create_geometry(_colors: Stage.Palette) -> Geometry:
	return ForestGeometry.new()


func _style_shot(kind: int) -> void:
	super._style_shot(kind)
	match kind:
		Camera.Event.ROOK_CAPTURE:
			spotlight.light_color = Color("#ffd299")
			backlight.light_color = Color("#8dae67")
		Camera.Event.PROMOTION:
			spotlight.light_color = Color("#f8e6ab")
			backlight.light_color = Color("#90c5a1")
		Camera.Event.QUEEN_CAPTURE:
			spotlight.light_color = Color("#e7ab75")
			backlight.light_color = Color("#74966c")
		Camera.Event.MATE:
			spotlight.light_color = Color("#ffde94")
			backlight.light_color = Color("#bfc383")
