extends Node3D

var symbol := ""
var gesture := 0.0
var gesture_tween: Tween
var lift_tween: Tween
var rest_height := 0.0
var lifted := false
var crown_parts: Array[MeshInstance3D] = []
var crown_rest: Array[Material] = []
var crown_lit: Array[StandardMaterial3D] = []


func pose(amount: float, light_scale: float) -> void:
	gesture = amount
	match symbol.to_lower():
		"p":
			var head: Node3D = get_node("Head")
			head.position.y = 0.51 + amount * 0.115
			head.rotation.x = -amount * 0.26
		"n":
			var head: Node3D = get_node("Head")
			head.position.y = 0.35 + amount * 0.058
			head.rotation.z = amount * 0.43
		"b":
			var lower: Node3D = get_node("LowerRing")
			var upper: Node3D = get_node("UpperRing")
			lower.rotation.y = amount * 1.05
			lower.rotation.x = -amount * 0.21
			upper.rotation.y = -amount * 0.83
			upper.rotation.z = amount * 0.31
			upper.position.y = 0.613 + amount * 0.046
		"r":
			for hinge: Node3D in get_node("Battlements").get_children():
				hinge.rotation.x = amount * 0.78
				hinge.position.y = 0.705 + amount * 0.035
		"q":
			var crown: Node3D = get_node("CrownPetals")
			crown.rotation.y = amount * 0.26
			for petal: Node3D in crown.get_children():
				petal.rotation.x = amount * 0.88
				petal.position.y = 0.765 + amount * 0.066
		"k":
			glow_crown(amount * light_scale)


func preview(amount: float, light_scale: float, seconds: float, curve: Curve, lift: float) -> void:
	stop_preview()
	if not lifted:
		rest_height = position.y
	lifted = true
	lift_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lift_tween.tween_property(self, "position:y", rest_height + lift, seconds * 0.62)
	var previous := gesture
	gesture_tween = create_tween()
	gesture_tween.tween_method(func(progress: float) -> void:
		var start := previous * (1.0 - smoothstep(0.0, 0.33, progress))
		pose(maxf(start, 0.23 * amount * progress + curve.sample_baked(progress) * amount * 0.84), light_scale),
		0.0, 1.0, seconds)


func settle(light_scale: float, seconds: float) -> void:
	stop_preview()
	if lifted:
		if seconds > 0.0:
			lift_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			lift_tween.tween_property(self, "position:y", rest_height, seconds)
			lift_tween.tween_callback(func() -> void: lifted = false)
		else:
			position.y = rest_height
			lifted = false
	if gesture <= 0.001 or seconds <= 0.0:
		pose(0.0, light_scale)
		return
	gesture_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	gesture_tween.tween_method(pose.bind(light_scale), gesture, 0.0, seconds)


func stop_preview() -> void:
	if gesture_tween != null:
		gesture_tween.kill()
		gesture_tween = null
	if lift_tween != null:
		lift_tween.kill()
		lift_tween = null


func glow_crown(strength: float) -> void:
	if crown_parts.is_empty():
		if strength <= 0.001:
			return
		for child in get_children():
			if not child.has_meta("crown"):
				continue
			var mesh := child as MeshInstance3D
			var light: StandardMaterial3D = mesh.material_override.duplicate()
			light.emission_enabled = true
			light.emission = Color("#f3ad60")
			crown_parts.append(mesh)
			crown_rest.append(mesh.material_override)
			crown_lit.append(light)
	for index in range(crown_parts.size()):
		var part := crown_parts[index]
		if strength <= 0.001:
			if part.material_override != crown_rest[index]:
				part.material_override = crown_rest[index]
		else:
			crown_lit[index].emission_energy_multiplier = strength
			if part.material_override != crown_lit[index]:
				part.material_override = crown_lit[index]
