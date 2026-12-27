extends "res://stone_piece.gd"

const Palette = preload("res://craft_palette.gd")

@export var theme: Palette.Style
@export var crest_color := Color.WHITE


func pose(amount: float, light_scale: float) -> void:
	gesture = amount
	var pivot := get_node_or_null("Antrieb") as Node3D
	if pivot != null:
		match symbol.to_lower():
			"p":
				pivot.rotation.x = -amount * 0.20
			"n":
				pivot.rotation.z = amount * 0.37
			"b":
				pivot.rotation.y = amount * 0.52
			"r":
				pivot.scale = Vector3(1.0 + amount * 0.12, 1.0 - amount * 0.07, 1.0 + amount * 0.12)
			"q":
				pivot.rotation.y = amount * 0.36
				pivot.scale.y = 1.0 + amount * 0.13
			"k":
				pivot.rotation.z = -amount * 0.12
	var gearing := get_node_or_null("Taktwerk") as Node3D
	if gearing != null:
		gearing.rotation.z = amount * 0.78
	glow_crown(amount * light_scale * 0.36)


func glow_crown(strength: float) -> void:
	var crest := get_node_or_null("Kern") as MeshInstance3D
	if crest == null:
		return
	if crown_lit.is_empty():
		var copy := crest.material_override.duplicate() as StandardMaterial3D
		copy.emission_enabled = true
		copy.emission = crest_color
		crown_lit.append(copy)
		crest.material_override = copy
	var material := crown_lit[0]
	material.emission_energy_multiplier = 0.12 + maxf(strength, 0.0) * 0.80

