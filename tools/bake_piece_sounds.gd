extends SceneTree
## Regenerate the deterministic, mono contact and fracture banks with Godot headless.
## Godot --path . --headless --script res://tools/bake_piece_sounds.gd
## Add -- --new-only to leave the five original banks untouched.

const Bank = preload("res://piece_sound_bank.gd")
const RATE := 24000
const THEMES := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
# Fundamental, decay, noise, and the three resonant partials of each material.
const MATERIALS := [
	[145.0, 0.075, 0.52, 1.0, 1.91, 3.32],
	[205.0, 0.065, 0.39, 1.0, 2.34, 3.76],
	[118.0, 0.150, 0.39, 1.0, 1.49, 2.76],
	[490.0, 0.160, 0.27, 1.0, 2.81, 4.93],
	[267.0, 0.105, 0.33, 1.0, 1.51, 2.27],
	[326.0, 0.090, 0.45, 1.0, 1.74, 3.19],
	[382.0, 0.180, 0.24, 1.0, 1.62, 3.94],
	[547.0, 0.120, 0.32, 1.0, 2.16, 4.67],
	[229.0, 0.110, 0.35, 1.0, 1.83, 2.92],
	[428.0, 0.170, 0.30, 1.0, 2.47, 4.13],
]
const PIECES := ["p", "n", "b", "r", "q"]
# Pitch, ring time, and delay of the secondary strike.
const VOICES := [
	[1.38, 0.66, 0.011], [1.12, 0.85, 0.034], [1.55, 1.04, 0.020],
	[0.76, 1.00, 0.042], [0.94, 1.30, 0.026],
]

func _initialize() -> void:
	var output := ProjectSettings.globalize_path("res://audio/piece_banks")
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Could not create piece sound bank directory")
		quit(1)
		return
	for theme_index in range(THEMES.size()):
		if OS.get_cmdline_user_args().has("--new-only") and theme_index < 5:
			continue
		var bank := Bank.new()
		for piece_index in range(PIECES.size()):
			for event in ["kontakt", "splitter"]:
				var key: String = "%s_%s" % [event, PIECES[piece_index]]
				bank.clips[key] = _voice(theme_index, piece_index, event == "splitter")
		var path := "res://audio/piece_banks/%s.res" % THEMES[theme_index]
		var error := ResourceSaver.save(bank, path, ResourceSaver.FLAG_COMPRESS)
		if error != OK:
			push_error("Could not save %s, error %s" % [path, error])
			quit(2)
			return
		print("Saved ", path)
	quit()

func _voice(theme: int, piece: int, fracture: bool) -> AudioStreamWAV:
	if theme >= 5:
		return _themed_voice(theme - 5, piece, fracture)
	var material: Array = MATERIALS[theme]
	var voice: Array = VOICES[piece]
	var fundamental := float(material[0]) * float(voice[0])
	var decay := float(material[1]) * float(voice[1]) * (1.25 if fracture else 0.82)
	var duration := clampf(decay * 5.0 + (0.12 if fracture else 0.035), 0.12, 0.90)
	var count := int(duration * RATE)
	var values := PackedFloat32Array()
	values.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1709 + theme * 127 + piece * 17 + (7 if fracture else 0)
	var low_noise := 0.0
	var peak := 0.0
	for i in range(count):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low_noise = lerpf(low_noise, noise, 0.16)
		var attack := minf(1.0, t / 0.0018)
		var body := 0.0
		for partial in range(3):
			var ratio := float(material[3 + partial])
			body += sin(TAU * fundamental * ratio * t) * exp(-t / (decay / (1.0 + partial * 0.44))) / (1.0 + partial * 1.7)
		# A second contact separates the horse, tower, and crown from the pawn.
		var echo_time := t - float(voice[2])
		if echo_time > 0.0:
			body += 0.34 * sin(TAU * fundamental * 1.49 * echo_time) * exp(-echo_time / (decay * 0.54))
		var noise_envelope := exp(-t / (0.023 if fracture else 0.008))
		if fracture:
			for crack in range(3):
				var age := t - (0.014 + crack * 0.019 + piece * 0.004)
				if age > 0.0:
					noise_envelope += 0.48 * exp(-age / (0.007 + crack * 0.002))
		var texture := (noise - low_noise if theme in [3, 6, 7, 9] else low_noise * 2.0)
		var sample := attack * (body * 0.58 + texture * float(material[2]) * noise_envelope)
		sample *= minf(1.0, (duration - t) / 0.025)
		values[i] = sample
		peak = maxf(peak, absf(sample))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		data.encode_s16(i * 2, roundi(clampf(values[i] / maxf(peak, 0.001) * 0.72, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream


func _attack(t: float, rise: float) -> float:
	return minf(1.0, maxf(0.0, t / rise))

# Rising air cavities and the small splash around each impact.
func _bubble(t: float, f: float, length: float, gain: float) -> float:
	if t < 0.0 or t > length:
		return 0.0
	var u := t / length
	var phase := TAU * f * (t + 0.85 * length * u * u * u / 3.0)
	return gain * _attack(t, 0.0016) * exp(-3.2 * u) * (sin(phase) + 0.19 * sin(2.07 * phase))

# A short dry ratchet tooth, and a continuous changing gear pitch.
func _tick(t: float, f: float, noise: float, gain: float) -> float:
	if t < 0.0 or t > 0.055:
		return 0.0
	return gain * _attack(t, 0.0005) * exp(-t / 0.007) * (0.60 * noise + 0.40 * sin(TAU * f * t))

func _servo(t: float, length: float, from_hz: float, to_hz: float, gain: float) -> float:
	if t < 0.0 or t > length:
		return 0.0
	var u := t / length
	var phase := TAU * (from_hz * t + (to_hz - from_hz) * t * t / (2.0 * length))
	return gain * pow(sin(PI * u), 0.65) * (sin(phase) + 0.30 * sin(3.0 * phase) + 0.14 * sin(5.0 * phase))

# Porcelain has short, inharmonic, high-frequency modes.
func _ceramic(t: float, f: float, gain: float) -> float:
	if t < 0.0 or t > 0.60:
		return 0.0
	var p := TAU * f * t
	return gain * _attack(t, 0.0008) * (sin(p) * exp(-t / 0.075)
		+ 0.56 * sin(2.71 * p) * exp(-t / 0.042)
		+ 0.31 * sin(4.12 * p) * exp(-t / 0.021)
		+ 0.19 * sin(5.34 * p) * exp(-t / 0.013))

# Wood gives a short, low body followed by a gently swelling gong.
func _wood(t: float, f: float, noise: float, gain: float) -> float:
	if t < 0.0 or t > 0.30:
		return 0.0
	var p := TAU * f * t
	return gain * _attack(t, 0.003) * (sin(p) * exp(-t / 0.067)
		+ 0.48 * sin(1.52 * p) * exp(-t / 0.041)
		+ 0.20 * sin(2.19 * p) * exp(-t / 0.026) + 0.20 * noise * exp(-t / 0.012))

func _gong(t: float, f: float, gain: float) -> float:
	if t < 0.0 or t > 0.90:
		return 0.0
	var p := TAU * f * t
	return gain * (1.0 - exp(-t / 0.018)) * (sin(p) * exp(-t / 0.24)
		+ 0.52 * sin(1.52 * p) * exp(-t / 0.19)
		+ 0.30 * sin(2.19 * p + 0.3 * sin(TAU * 3.1 * t)) * exp(-t / 0.15)
		+ 0.13 * sin(3.92 * p) * exp(-t / 0.09))

# Ice is a collection of short, bright cracks over a moving noise bed.
func _ice(t: float, f: float, noise: float, gain: float) -> float:
	if t < 0.0 or t > 0.11:
		return 0.0
	var p := TAU * f * (t + 1.5 * t * t)
	return gain * _attack(t, 0.0008) * exp(-t / 0.017) * (0.70 * noise + 0.22 * sin(p))

func _themed_voice(theme: int, piece: int, fracture: bool) -> AudioStreamWAV:
	var voice: Array = VOICES[piece]
	var pitch := float(voice[0])
	var weight := float(voice[1])
	var contact_gap := float(voice[2])
	var contact_length: Array = [0.22, 0.22, 0.30, 0.40, 0.22]
	var break_length: Array = [0.57, 0.53, 0.57, 0.78, 0.56]
	var duration := clampf(float(break_length[theme] if fracture else contact_length[theme]) * weight, 0.12, 0.90)
	var count := int(duration * RATE)
	var values := PackedFloat32Array()
	values.resize(count)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7021 + theme * 173 + piece * 31 + (13 if fracture else 0)
	var low := 0.0
	var slow := 0.0
	var peak := 0.0
	for i in range(count):
		var t := float(i) / RATE
		var noise := rng.randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.48)
		slow = lerpf(slow, noise, 0.075)
		var bright := noise - low
		var body := 0.0
		match theme:
			0: # Water cavities break into smaller, rising bubbles.
				body = _bubble(t, 205.0 * pitch, 0.18 * weight, 1.0)
				body += _bubble(t - contact_gap, 410.0 * pitch, 0.105, 0.47)
				body += (low - slow) * exp(-t / 0.038) * 0.45
				if fracture:
					for k in range(3 + piece % 3):
						var age := t - (0.045 + k * 0.048 + k * k * 0.002)
						body += _bubble(age, (360.0 + k * 59.0) * pitch, 0.10, 0.47 - k * 0.035)
			1: # A stop, a servo coast, then irregular ratchet teeth.
				body = _tick(t, 1100.0 * pitch, bright, 1.0)
				body += _servo(t - 0.005, 0.13 * weight, 290.0 * pitch, 150.0 * pitch, 0.40)
				body += _tick(t - contact_gap, 2000.0 * pitch, bright, 0.56)
				if fracture:
					for k in range(4 + piece % 3):
						var age := t - (0.026 + k * 0.027 + k * k * 0.0018)
						body += _tick(age, (1700.0 + k * 140.0) * pitch, bright, 0.72 - k * 0.065)
			2: # A hard, dry ceramic clink and falling chips.
				body = _ceramic(t, 510.0 * pitch, 1.0)
				body += _ceramic(t - contact_gap, 830.0 * pitch, 0.38)
				body += bright * exp(-t / 0.006) * 0.27 * _attack(t, 0.0005)
				if fracture:
					for k in range(3 + piece % 3):
						var age := t - (0.020 + k * 0.034 + k * k * 0.005)
						body += _ceramic(age, (950.0 + k * 125.0) * pitch, 0.36 - k * 0.034)
			3: # Heavy wooden body with a low, slowly decaying resonance.
				body = _wood(t, 124.0 * pitch, low, 1.0)
				body += _wood(t - contact_gap, 205.0 * pitch, low, 0.44)
				if fracture:
					body += _gong(t - 0.010, 78.0 * pitch, 0.69)
					for k in range(2 + piece % 2):
						var age := t - (0.074 + k * 0.080)
						body += _wood(age, (240.0 - k * 27.0) * pitch, low, 0.42 - k * 0.06)
			4: # Uneven ice splinters over a gust of fine frost.
				body = _ice(t, 1200.0 * pitch, bright, 1.0)
				body += _ice(t - contact_gap, 2150.0 * pitch, bright, 0.42)
				if fracture:
					body += (low - slow) * sin(PI * clampf(t / duration, 0.0, 1.0)) * 0.37
					for k in range(8 + piece * 2):
						var age := t - (0.015 + k * 0.019 + k * k * 0.0007)
						body += _ice(age, (1400.0 + (k * 773) % 2200) * pitch, bright, 0.50 - k * 0.016)
		var tail := minf(1.0, (duration - t) / 0.025)
		var sample := body * tail
		values[i] = sample
		peak = maxf(peak, absf(sample))
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		data.encode_s16(i * 2, roundi(clampf(values[i] / maxf(peak, 0.001) * 0.72, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream

