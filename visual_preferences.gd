extends RefCounted

const DEFAULT_PATH := "user://darstellung.cfg"

var reduced_motion := false
var screen_shake := true
var intense_lights := true
var film_speed := 1.0
var film_intensity := 1.0


func restore(path: String) -> void:
	var settings := ConfigFile.new()
	if settings.load(path) == OK:
		reduced_motion = settings.get_value("darstellung", "reduziert", false) == true
		screen_shake = settings.get_value("darstellung", "kamerawackeln", true) == true
		intense_lights = settings.get_value("darstellung", "lichteffekte", true) == true
		film_speed = _number(settings.get_value("film", "tempo", 1.0), 0.5, 1.5)
		film_intensity = _number(settings.get_value("film", "effektstaerke", 1.0), 0.0, 1.0)


func save(path: String) -> Error:
	var settings := ConfigFile.new()
	settings.set_value("darstellung", "reduziert", reduced_motion)
	settings.set_value("darstellung", "kamerawackeln", screen_shake)
	settings.set_value("darstellung", "lichteffekte", intense_lights)
	settings.set_value("film", "tempo", film_speed)
	settings.set_value("film", "effektstaerke", film_intensity)
	var temporary := "%s.%s.tmp" % [path, OS.get_process_id()]
	var result := settings.save(temporary)
	if result == OK:
		result = DirAccess.rename_absolute(temporary, path)
	if result != OK and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return result

static func _number(value: Variant, low: float, high: float) -> float:
	if not (value is float or value is int) or not is_finite(float(value)):
		return 1.0
	return clampf(float(value), low, high)
