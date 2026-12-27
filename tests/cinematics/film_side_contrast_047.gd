extends SceneTree
## Film-only material palettes must retain each world's hue and separate sides.
const A := preload("res://cinematics/film_guardian_sculpture_a.gd")
const B := preload("res://cinematics/film_guardian_sculpture_b.gd")
const Variants := preload("res://cinematics/film_form_variants_047.gd")
var failures := 0

func _initialize() -> void:
	for skin: String in ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]:
		var pairs: Array = []
		if skin in ["stone", "forest", "forge", "winter", "clockwork"]:
			pairs.append([A._materials(skin, true), A._materials(skin, false)])
		else:
			pairs.append([B._materials(skin, true), B._materials(skin, false)])
		if skin != "clockwork":
			pairs.append([Variants._inks(skin, true), Variants._inks(skin, false)])
		for pair: Array in pairs:
			var light: StandardMaterial3D = pair[0][0]
			var dark: StandardMaterial3D = pair[1][0]
			if light.albedo_color.get_luminance() <= dark.albedo_color.get_luminance():
				failures += 1
				push_error("CIN-047 side contrast " + skin)
	print("CIN-047 side contrast failures=", failures)
	quit(1 if failures else 0)
