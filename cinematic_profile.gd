extends Resource

enum Response { STEIN, WURZELN, GLUT, FROST, TAKT }

@export_group("Raumwechsel")
@export var match_room_cut := false

@export_group("Damenschlag")
@export var response := Response.STEIN
@export_range(-35.0, 35.0, 0.5) var queen_approach := -11.0
@export_range(-30.0, 30.0, 0.5) var queen_follow_yaw := 3.0
@export_range(-0.45, 0.45, 0.01) var queen_follow_height := 0.015
@export_range(-0.15, 0.65, 0.01) var queen_follow_distance := 0.08
@export_range(0.0, 0.15, 0.005) var queen_hold := 0.08

@export_group("Turmschlag")
@export_range(-30.0, 30.0, 0.5) var rook_approach := -16.0
@export_range(-20.0, 20.0, 0.5) var rook_follow_yaw := 8.0
@export_range(-0.30, 0.30, 0.01) var rook_follow_height := 0.04

@export_group("Umwandlung und Matt")
@export_range(-28.0, 28.0, 0.5) var promotion_orbit := 12.0
@export_range(0.2, 0.75, 0.01) var promotion_rise := 0.42
@export_range(20.0, 49.0, 0.5) var mate_pan := 37.0
@export_range(-0.3, 0.3, 0.01) var mate_drop := -0.07


func follow(age: float) -> float:
	var t := clampf(age, 0.0, 1.0)
	match response:
		Response.WURZELN:
			return smoothstep(0.0, 0.75, t) + sin(PI * smoothstep(0.57, 1.0, t)) * 0.12
		Response.GLUT:
			return 1.0 - pow(1.0 - t, 3.8)
		Response.FROST:
			return smoothstep(0.0, 1.0, t)
		Response.TAKT:
			return 0.78 * smoothstep(0.0, 0.30, t) + 0.22 * smoothstep(0.48, 0.86, t)
		_:
			return smoothstep(0.15, 1.0, t)
