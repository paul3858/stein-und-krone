extends RefCounted
## Frame-time-based quality control for decorative background effects only.

const SLOW_SECONDS := 1.0 / 45.0
const FAST_SECONDS := 1.0 / 55.0
const SLOW_HOLD := 2.5
const FAST_HOLD := 6.0
const MIN_DWELL := 4.0
const FILTER_SECONDS := 0.75
const START_SECONDS := 1.0 / 60.0

var enabled := true
var reduced := false
var frame_seconds := START_SECONDS
var slow_time := 0.0
var fast_time := 0.0
var dwell := 0.0
var long_frame_time := 0.0


func set_enabled(value: bool) -> bool:
	var changed := reduced and not value
	enabled = value
	if not value:
		reduced = false
	reset_samples()
	return changed


func reset_samples() -> void:
	frame_seconds = START_SECONDS
	slow_time = 0.0
	fast_time = 0.0
	dwell = 0.0
	long_frame_time = 0.0


func reset() -> bool:
	var changed := reduced
	reduced = false
	reset_samples()
	return changed


func sample(seconds: float) -> bool:
	if not enabled or not is_finite(seconds) or seconds <= 0.0:
		return false
	# Ignore isolated stalls, while still reacting to consecutive very long frames.
	if seconds > 0.5:
		slow_time = 0.0
		fast_time = 0.0
		dwell = maxf(0.0, dwell - minf(seconds, 1.0))
		long_frame_time = minf(SLOW_HOLD, long_frame_time + minf(seconds, 1.0))
		if not reduced and long_frame_time >= SLOW_HOLD and dwell <= 0.0:
			reduced = true
			dwell = MIN_DWELL
			return true
		return false
	long_frame_time = 0.0
	var dt := minf(seconds, 0.1)
	frame_seconds = lerpf(frame_seconds, dt, 1.0 - exp(-dt / FILTER_SECONDS))
	dwell = maxf(0.0, dwell - dt)
	if reduced:
		fast_time = fast_time + dt if frame_seconds < FAST_SECONDS else 0.0
		if fast_time >= FAST_HOLD and dwell <= 0.0:
			reduced = false
			slow_time = 0.0
			fast_time = 0.0
			dwell = MIN_DWELL
			return true
	else:
		slow_time = slow_time + dt if frame_seconds > SLOW_SECONDS else 0.0
		if slow_time >= SLOW_HOLD and dwell <= 0.0:
			reduced = true
			slow_time = 0.0
			fast_time = 0.0
			dwell = MIN_DWELL
			return true
	return false
