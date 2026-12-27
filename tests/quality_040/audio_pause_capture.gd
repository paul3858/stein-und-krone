extends SceneTree
## Misst den isolierten Audiobus während einer sofortigen und einer späteren Pause.

const Foley := preload("res://cinematics/film_foley.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func rms(capture: AudioEffectCapture) -> float:
	var count := capture.get_frames_available()
	if count == 0:
		return -1.0
	var samples := capture.get_buffer(count)
	var power := 0.0
	for sample: Vector2 in samples:
		power += sample.length_squared() * 0.5
	return sqrt(power / float(samples.size()))

func wait_real(milliseconds: int) -> void:
	var end := Time.get_ticks_msec() + milliseconds
	while Time.get_ticks_msec() < end:
		await process_frame

func _run() -> void:
	var bus := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(bus, "QA040")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 2.0
	AudioServer.add_bus_effect(bus, capture)
	for delay in [false, true]:
		var foley := Foley.new()
		foley.process_mode = Node.PROCESS_MODE_PAUSABLE
		root.add_child(foley)
		if not foley.configure("clockwork", "capture_queen", 16.0, 1.0):
			failures += 1
			foley.free()
			continue
		var cues: Array = foley.get("_cues")
		var voices: Array = foley.get("_voices")
		var accent: AudioStreamPlayer2D
		for i in range(cues.size()):
			voices[i].bus = &"QA040"
			if int(cues[i][1]) == 5:
				accent = voices[i]
		if accent == null:
			failures += 1
			foley.free()
			continue
		# Play only the accent, avoiding other cues on the capture bus.
		accent.play(0.1)
		if delay:
			await wait_real(160)
		var before_flag := accent.stream_paused
		paused = true
		await wait_real(120)
		capture.clear_buffer()
		var cursor := accent.get_playback_position()
		await wait_real(220)
		var silent := rms(capture)
		var drift := accent.get_playback_position() - cursor
		var paused_flag := accent.stream_paused
		paused = false
		await wait_real(120)
		capture.clear_buffer()
		await wait_real(180)
		var resumed := rms(capture)
		print("QA-040 capture delayed=", delay, " initial_flag=", before_flag, " paused_flag=", paused_flag,
			" pause_rms=", silent, " cursor_drift=", drift, " resume_rms=", resumed)
		if silent < 0.0 or resumed < 0.00001 or silent > 0.00001 or absf(drift) > 0.035:
			failures += 1
		accent.stop()
		foley.free()
	await wait_real(300)
	AudioServer.remove_bus_effect(bus, 0)
	AudioServer.remove_bus(bus)
	capture = null
	await wait_real(300)
	print("QA-040 audio capture failures=", failures)
	quit(1 if failures else 0)
