extends "res://tools/cinematic_studio.gd"
## Run with --headless --script res://tests/cinematics/studio_foley_qa039.gd -- --smoke-test.
## Exercise the actual laboratory transport and its connected Foley players.
var qa_failures := 0

func qa_check(ok: bool, label: String) -> void:
	if not ok:
		qa_failures += 1
		if qa_failures <= 20:
			push_error("CIN-039 studio Foley " + label)

func _smoke_test() -> void:
	var cases := 0
	for w in range(WORLDS.size()):
		for e in range(EVENTS.size()):
			_world_choice.select(w)
			_event_choice.select(e)
			_rebuild()
			var label := "%s/%s" % [WORLDS[w], EVENTS[e]]
			qa_check(is_instance_valid(_world), label + " world")
			if not is_instance_valid(_world):
				continue
			qa_check(_context.skin_id == WORLDS[w] and _context.event == EVENTS[e], label + " selection")
			qa_check((_world.get("_identities") as Array).size() >= 2, label + " identities")
			_sound.button_pressed = true
			_seek(0.61)
			_set_playing(true)
			qa_check(is_instance_valid(_score) and is_instance_valid(_spatial) and is_instance_valid(_foley),
				label + " all audio layers")
			if is_instance_valid(_foley):
				qa_check(not (_foley.get("_voices") as Array).is_empty(), label + " voices")
				_speed_changed(0)
				qa_check(is_instance_valid(_foley) and is_equal_approx(float(_foley.get("_rate")), 0.25),
					label + " speed")
				_seek(0.28)
				qa_check(is_instance_valid(_foley) and is_equal_approx(float(_foley.get("_last")), 0.28),
					label + " seek")
			_sound.button_pressed = false
			_sound_changed(false)
			qa_check(not is_instance_valid(_foley) and not is_instance_valid(_score), label + " mute")
			_set_playing(false)
			qa_check(not is_instance_valid(_foley), label + " stop")
			cases += 1
	_stop_audio()
	if is_instance_valid(_world):
		_world.free()
	_world = null
	await create_timer(0.6).timeout
	print("CIN-039 studio integration cases=", cases, " failures=", qa_failures)
	quit(1 if qa_failures or cases != 50 else 0)
