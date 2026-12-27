extends Control

const Art = preload("res://art_ui.gd")


func _draw() -> void:
	var center := size * 0.5
	var unit := minf(size.x, size.y) / 42.0
	var plate := PackedVector2Array()
	for offset: Vector2 in [Vector2(0,-20), Vector2(19,0), Vector2(0,20), Vector2(-19,0)]:
		plate.append(center + offset * unit)
	draw_colored_polygon(plate, Color("#1b2528"))
	for index in range(4):
		draw_line(plate[index], plate[(index + 1) % 4], Art.GOLD.darkened(0.35), 1.0, true)
	var crown := PackedVector2Array()
	for offset: Vector2 in [Vector2(-10,-5), Vector2(-5,-1), Vector2(0,-9), Vector2(5,-1),
			Vector2(10,-5), Vector2(7,6), Vector2(-7,6), Vector2(-10,-5)]:
		crown.append(center + offset * unit)
	draw_polyline(crown, Art.GOLD, 1.6, true)
	draw_line(center + Vector2(-7, 9) * unit, center + Vector2(7, 9) * unit, Art.GOLD, 1.6, true)
