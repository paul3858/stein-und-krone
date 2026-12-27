extends "res://stone_hall.gd"

const CraftPalette = preload("res://craft_palette.gd")
const ROOMS := [preload("res://forge_arena.gd"), preload("res://winter_arena.gd"), preload("res://clock_arena.gd")]


func location_names() -> Array:
	var finish := stage.palette as CraftPalette
	return Array(finish.locations) if finish.locations.size() == 5 else super.location_names()


func create_geometry(colors: Stage.Palette) -> Geometry:
	return ROOMS[(colors as CraftPalette).theme].new()


func _style_shot(kind: int) -> void:
	super._style_shot(kind)
	var finish := stage.palette as CraftPalette
	spotlight.light_color = finish.key_color.lerp(Color.WHITE, 0.26)
	backlight.light_color = finish.material_light.lerp(finish.fill_color, 0.24)
	if finish.theme == CraftPalette.Style.WINTER:
		spotlight.light_color = Color("#d5e8ff")
		backlight.light_color = Color("#a3cbdf")

