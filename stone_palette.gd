extends Resource

@export_group("Figuren")
@export var light_stone := Color("#dfcfaf")
@export var dark_stone := Color("#5e8385")
@export var light_metal := Color("#c09a5e")
@export var dark_metal := Color("#b2a47d")
@export_range(0.25, 0.9, 0.01) var piece_roughness := 0.46
@export_range(0.0, 0.04, 0.001) var stone_relief := 0.013

@export_group("Brett")
@export var light_tile := Color("#b2ad94")
@export var dark_tile := Color("#304344")
@export var plinth := Color("#222d30")
@export var inlay := Color("#ad8d58")
@export var floor_dark := Color("#0c151d")
@export var floor_light := Color("#2d4048")
@export_range(0.25, 0.9, 0.01) var tile_roughness := 0.48

@export_group("Licht")
@export var key_color := Color("#ffdfb4")
@export var fill_color := Color("#9bc4db")
@export var ambient_color := Color("#a5bac3")
@export_range(0.1, 2.5, 0.01) var key_energy := 1.03
@export_range(0.0, 0.85, 0.01) var fill_energy := 0.37
@export_range(0.0, 1.0, 0.01) var ambient_energy := 0.45
@export_range(0.0, 3.0, 0.05) var shadow_softness := 0.85
@export_range(0.5, 1.7, 0.01) var exposure := 1.13
@export_range(0.8, 1.45, 0.01) var contrast := 1.08
@export_range(0.6, 1.2, 0.01) var saturation := 0.92
@export var screen_reflections := true
