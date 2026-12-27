extends SceneTree
## Check that the generated score contains signal around the visual contact.
## The high-frequency ratio is diagnostic only, particularly for fluid themes.

const Base := preload("res://cinematics/world_base.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var failures := 0

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		push_error("IMPACT-034 audio " + label)

func _peak_difference(bytes: PackedByteArray, rate: int, from: float, to: float) -> float:
	var peak := 0.0
	var last := 0.0
	var initialized := false
	for frame in range(int(from * rate), int(to * rate)):
		var offset := 44 + frame * 4
		if offset < 44 or offset + 3 >= bytes.size():
			continue
		var value := (float(bytes.decode_s16(offset)) + float(bytes.decode_s16(offset + 2))) / 65536.0
		if initialized:
			peak = maxf(peak, absf(value - last))
		last = value
		initialized = true
	return peak

func _initialize() -> void:
	var count := 0
	var worst_ratio := INF
	var worst_case := ""
	for skin: String in SKINS:
		for event: String in EVENTS:
			var label := skin + "/" + event
			var path := "res://audio/films/%s_%s.wav" % [skin, event]
			var file := FileAccess.open(path, FileAccess.READ)
			_check(file != null, label + " file")
			if file == null:
				continue
			var bytes := file.get_buffer(file.get_length())
			file.close()
			_check(bytes.size() > 44, label + " header")
			if bytes.size() <= 44:
				continue
			var rate := int(bytes.decode_u32(24))
			_check(rate > 0 and bytes.decode_u16(22) == 2 and bytes.decode_u16(34) == 16,
				label + " stereo PCM16")
			if rate <= 0:
				continue
			var duration := float(bytes.size() - 44) / float(rate * 4)
			var contact := Base.audio_contact_beat(event) * duration
			var pre := _peak_difference(bytes, rate, contact - 0.12, contact - 0.025)
			var hit := _peak_difference(bytes, rate, contact + 0.001, contact + 0.035)
			var ratio := hit / maxf(pre, 0.00001)
			if ratio < worst_ratio:
				worst_ratio = ratio
				worst_case = label
			_check(hit > 0.005, label + " contact signal")
			count += 1
	print("IMPACT-034 audio cases=", count, " minimum transient ratio=", worst_ratio,
		" at=", worst_case, " failures=", failures)
	quit(1 if failures or count != SKINS.size() * EVENTS.size() else 0)
