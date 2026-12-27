extends SceneTree
## Independently inspect the actual generated PCM, including material differences.
const Worlds := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const Events := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 20:
			push_error("CIN-039 PCM " + label)

func inspect(path: String) -> PackedFloat64Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		check(false, path + " missing")
		return PackedFloat64Array()
	var riff := f.get_buffer(4).get_string_from_ascii()
	f.get_32()
	var wave := f.get_buffer(4).get_string_from_ascii()
	if riff != "RIFF" or wave != "WAVE":
		check(false, path + " not WAVE")
		return PackedFloat64Array()
	var format := 0
	var channels := 0
	var rate := 0
	var bits := 0
	var data := PackedByteArray()
	while f.get_position() + 8 <= f.get_length():
		var chunk := f.get_buffer(4).get_string_from_ascii()
		var size := f.get_32()
		var end := f.get_position() + size
		if end > f.get_length():
			break
		if chunk == "fmt " and size >= 16:
			format = f.get_16()
			channels = f.get_16()
			rate = f.get_32()
			f.get_32()
			f.get_16()
			bits = f.get_16()
		elif chunk == "data":
			data = f.get_buffer(size)
		f.seek(mini(f.get_length(), end + (size % 2)))
	f.close()
	check(format == 1 and channels == 1 and bits == 16 and rate >= 22050, path + " format")
	if format != 1 or channels != 1 or bits != 16 or rate < 22050 or data.size() < rate / 4:
		return PackedFloat64Array()
	var samples := int(data.size() / 2)
	check(float(samples) / float(rate) >= 0.45 and float(samples) / float(rate) <= 3.0,
		path + " duration")
	var envelope := PackedFloat64Array()
	envelope.resize(16)
	var bands := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
	var lp := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	var alpha := PackedFloat64Array([0.04, 0.14, 0.38, 0.72])
	var peak := 0.0
	var sum := 0.0
	var power := 0.0
	var tail := 0.0
	for i in range(samples):
		var x := float(data.decode_s16(i * 2)) / 32768.0
		peak = maxf(peak, absf(x))
		sum += x
		power += x * x
		envelope[mini(15, int(i * 16 / samples))] += x * x
		if i >= samples - 128:
			tail = maxf(tail, absf(x))
		for j in range(4):
			lp[j] += alpha[j] * (x - lp[j])
		var previous := 0.0
		for j in range(4):
			var band := lp[j] - previous
			bands[j] += band * band
			previous = lp[j]
		bands[4] += (x - previous) * (x - previous)
	check(peak < 0.98 and peak > 0.04, path + " peak %.3f" % peak)
	check(sqrt(power / samples) > 0.004 and absf(sum / samples) < 0.025, path + " RMS/DC")
	check(tail < maxf(0.01, peak * 0.08), path + " tail fade")
	var result := PackedFloat64Array()
	for value: float in envelope:
		result.append(sqrt(value / maxf(power, 0.000001)))
	var band_power := 0.000001
	for value: float in bands:
		band_power += value
	for value: float in bands:
		result.append(sqrt(value / band_power))
	return result

func distance(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	var d := 0.0
	for i in range(a.size()):
		var delta := a[i] - b[i]
		d += delta * delta
	return sqrt(d)

func _initialize() -> void:
	var signatures := {}
	for skin: String in Worlds:
		for i in range(Events.size()):
			var signature := inspect("res://audio/film_foley/%s_%d.wav" % [skin, i])
			if not signature.is_empty():
				signatures[skin + "/" + Events[i]] = signature
	var nearest := 1.0
	if signatures.size() == 50:
		for event: String in Events:
			for i in range(Worlds.size()):
				for j in range(i + 1, Worlds.size()):
					var d := distance(signatures[Worlds[i] + "/" + event], signatures[Worlds[j] + "/" + event])
					nearest = minf(nearest, d)
					check(d > 0.025, "%s distinct %s/%s" % [event, Worlds[i], Worlds[j]])
		for skin: String in Worlds:
			for i in range(Events.size()):
				for j in range(i + 1, Events.size()):
					var d := distance(signatures[skin + "/" + Events[i]], signatures[skin + "/" + Events[j]])
					nearest = minf(nearest, d)
					check(d > 0.025, "%s distinct %s/%s" % [skin, Events[i], Events[j]])
	print("CIN-039 PCM files=", signatures.size(), " closest signal distance=", nearest, " failures=", failures)
	quit(1 if failures or signatures.size() != 50 else 0)
