extends Resource

@export_group("Zug und Treffer")
@export var travel: Curve
@export var strike: Curve
@export var lift: Curve
@export var gesture: Curve
@export_range(0.0, 1.0, 0.01) var height := 0.16
@export_range(0.0, 0.6, 0.01) var lean := 0.17
@export_range(0.0, 0.35, 0.01) var anticipation := 0.10
@export_range(0.08, 0.42, 0.01) var windup_fraction := 0.20
@export_range(0.0, 0.3, 0.01) var lateral := 0.02
@export_range(0.0, 0.16, 0.005) var settle := 0.043
@export_range(0.35, 1.40, 0.05) var landing_weight := 0.80
@export var glide_sound := false
@export_range(0.65, 1.65, 0.01) var pitch := 1.0
@export_color_no_alpha var streak := Color("#dcb974")

@export_group("Auftritt und Sieg")
@export var spawn: Curve
@export var triumph: Curve
@export_range(0.0, 0.45, 0.01) var spawn_height := 0.20
@export_range(0.0, 0.22, 0.01) var triumph_lift := 0.08
@export_range(-0.5, 0.5, 0.01) var triumph_turn := 0.15
