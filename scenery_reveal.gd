extends Node3D
## Owns decorative groups as they finish loading. The board and shell stay outside.

signal group_ready(group: Node3D)

const STEP_SECONDS := 0.11
const POP_SECONDS := 0.34

var reduced := false
var groups: Array[Node3D] = []
var ready_groups: Dictionary[Node3D, bool] = {}
var animations: Dictionary[Node3D, Tween] = {}
var next_start := 0.0
var intro_held := false

## The match intro takes ownership of group visibility until it releases it.
func set_intro_held(value: bool) -> void:
	intro_held = value
	for animation: Tween in animations.values():
		animation.kill()
	animations.clear()
	next_start = 0.0
	for group: Node3D in ready_groups:
		group.scale = Vector3.ONE
		group.visible = not value

func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)

func make_group(at: Vector3, yaw: float) -> Node3D:
	var group := Node3D.new()
	group.name = "Bodenobjekt%02d" % groups.size()
	group.position = at
	group.rotation.y = yaw
	group.hide()
	add_child(group)
	groups.append(group)
	return group

func mark_ready(group: Node3D) -> void:
	if not is_instance_valid(group) or group.get_parent() != self:
		return
	ready_groups[group] = true
	group_ready.emit(group)
	if intro_held:
		group.hide()
	elif reduced:
		group.show()
	elif is_visible_in_tree():
		_schedule(group)

func set_reduced(value: bool) -> void:
	reduced = value
	if value:
		for group: Node3D in animations.keys():
			animations[group].kill()
		animations.clear()
		next_start = 0.0
		for group: Node3D in ready_groups:
			group.scale = Vector3.ONE
			group.visible = not intro_held

func _on_visibility_changed() -> void:
	if intro_held or not is_visible_in_tree():
		return
	for group: Node3D in groups:
		if ready_groups.has(group) and not group.visible and not animations.has(group):
			if reduced:
				group.show()
			else:
				_schedule(group)

func _schedule(group: Node3D) -> void:
	if intro_held or animations.has(group) or group.visible:
		return
	var now := Time.get_ticks_msec() * 0.001
	var delay := maxf(0.0, next_start - now)
	next_start = maxf(now, next_start) + STEP_SECONDS
	group.scale = Vector3(1.0, 0.035, 1.0)
	var animation := group.create_tween()
	animations[group] = animation
	if delay > 0.0:
		animation.tween_interval(delay)
	animation.tween_callback(group.show)
	animation.tween_property(group, "scale", Vector3.ONE, POP_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animation.tween_callback(_finished.bind(group))

func _finished(group: Node3D) -> void:
	if is_instance_valid(group):
		group.scale = Vector3.ONE
	animations.erase(group)
