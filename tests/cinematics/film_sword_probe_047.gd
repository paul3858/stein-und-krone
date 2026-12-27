extends "res://cinematics/guardian_actions.gd"
var poses: Dictionary = {}
func _put(part: Dictionary, pos: Vector3, basis: Basis, size: Vector3, weight: float) -> void:
    poses[String(part.role) + str(part.index)] = Transform3D(basis.scaled_local(size * maxf(0.00001, weight)), pos)
