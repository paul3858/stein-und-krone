extends "res://cinematics/world_clockwork.gd"
## Benchmark-only timing of the authored room's construction steps.

var scene_steps: Dictionary = {}

func _make_gear() -> ArrayMesh:
	var start := Time.get_ticks_usec()
	var result := super._make_gear()
	scene_steps["gear_us"] = Time.get_ticks_usec() - start
	return result

func _make_hull() -> ArrayMesh:
	var start := Time.get_ticks_usec()
	var result := super._make_hull()
	scene_steps["hull_us"] = Time.get_ticks_usec() - start
	return result

func _hall() -> void:
	var start := Time.get_ticks_usec()
	super._hall()
	scene_steps["hall_us"] = Time.get_ticks_usec() - start

func _build_dial_windows() -> void:
	var start := Time.get_ticks_usec()
	super._build_dial_windows()
	scene_steps["dial_us"] = Time.get_ticks_usec() - start

func _guardian(symbol: String, light_side: bool) -> Dictionary:
	var start := Time.get_ticks_usec()
	var result := super._guardian(symbol, light_side)
	scene_steps["guardians_us"] = int(scene_steps.get("guardians_us", 0)) + Time.get_ticks_usec() - start
	return result

func _effects() -> void:
	var start := Time.get_ticks_usec()
	super._effects()
	scene_steps["effects_us"] = Time.get_ticks_usec() - start

func _build_drive_rig() -> void:
	var start := Time.get_ticks_usec()
	super._build_drive_rig()
	scene_steps["drive_us"] = Time.get_ticks_usec() - start

func _build_linkage_stations() -> void:
	var start := Time.get_ticks_usec()
	super._build_linkage_stations()
	scene_steps["linkage_us"] = Time.get_ticks_usec() - start
