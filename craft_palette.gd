extends "res://stone_palette.gd"

enum Style { FORGE, WINTER, CLOCK }

@export var theme: Style = Style.FORGE
@export var locations: PackedStringArray
@export_color_no_alpha var effect := Color("#ee9c54")
@export_color_no_alpha var material_light := Color("#f0af58")
@export_range(0.0, 1.0, 0.01) var edge_emission := 0.21
@export_group("Zug und Treffer")
@export_range(0.0, 1.5, 0.05) var effects_strength := 0.9
@export_range(0.5, 1.5, 0.05) var break_timing := 1.0
@export_range(0, 30) var large_fragments := 19
@export_range(0, 12) var landing_fragments := 4
@export_range(0.0, 1.0, 0.02) var mechanism_speed := 0.20

@export_group("Raum und Atmosphäre")
@export_range(0.0, 1.6, 0.05) var practical_lighting := 1.0
@export_range(0.0, 1.3, 0.05) var atmosphere := 0.72

