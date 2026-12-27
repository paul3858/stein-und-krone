extends SceneTree
## Export the actual role-adjusted runtime cues for the offline mix check.

const Foley := preload("res://cinematics/film_foley.gd")
const Score := preload("res://cinematics/film_audio.gd")
const Manifest := preload("res://cinematics/film_asset_manifest.gd")

func _initialize() -> void:
	var cases: Array = []
	for skin: String in Manifest.FIRST_WORLDS + Manifest.SECOND_WORLDS:
		for event: String in Manifest.EVENTS:
			for role: String in Manifest.ROLES:
				var player := Foley.new()
				if not player.configure(skin, event, Score.duration_for(event), 1.0, [], role):
					push_error("QUALITY-040 missing Foley %s/%s/%s" % [skin, event, role])
					player.free()
					quit(1)
					return
				cases.append({"skin": skin, "event": event, "role": role,
					"seconds": Score.duration_for(event), "contact": Score.CONTACT[event],
					"gain": Foley.GAIN, "cues": player._cues})
				player.free()
	var file := FileAccess.open("res://.godot/quality040/mix-cues.json", FileAccess.WRITE)
	if file == null:
		quit(1)
		return
	file.store_string(JSON.stringify(cases))
	print("QUALITY-040 mix cue cases=", cases.size())
	quit()
