extends RefCounted
## Locally baked mechanical chimes. Playback uses the active skin's effect bus.

const BANK := {
	"castle_bolt": preload("res://audio/clockwork_cues/castle_bolt.wav"),
	"promotion_rise": preload("res://audio/clockwork_cues/promotion_rise.wav"),
	"mate_resolve": preload("res://audio/clockwork_cues/mate_resolve.wav"),
	"dismantle_rook": preload("res://audio/clockwork_cues/dismantle_rook.wav"),
	"dismantle_queen": preload("res://audio/clockwork_cues/dismantle_queen.wav"),
	"strike_p": preload("res://audio/clockwork_cues/strike_p.wav"),
	"strike_n": preload("res://audio/clockwork_cues/strike_n.wav"),
	"strike_b": preload("res://audio/clockwork_cues/strike_b.wav"),
	"strike_r": preload("res://audio/clockwork_cues/strike_r.wav"),
	"strike_q": preload("res://audio/clockwork_cues/strike_q.wav"),
	"strike_k": preload("res://audio/clockwork_cues/strike_k.wav"),
	"mechanism": preload("res://audio/clockwork_cues/mechanism.wav"),
	"unfold": preload("res://audio/clockwork_cues/unfold.wav"),
	"strike": preload("res://audio/clockwork_cues/strike.wav"),
	"dismantle": preload("res://audio/clockwork_cues/dismantle.wav"),
	"fold": preload("res://audio/clockwork_cues/fold.wav"),
	"lock": preload("res://audio/clockwork_cues/lock.wav"),
	"crown": preload("res://audio/clockwork_cues/crown.wav"),
}
const PREFIX := "clockwork_sequence_"
const VOICES := 3

static func install(audio) -> void:
	for key: String in BANK:
		audio.register_effect(PREFIX + key, BANK[key], 1)

## Select accents by event and piece while keeping the same shared voice budget.
static func select_cue(key: String, kind: String, attacker: String, victim: String) -> String:
	var piece := attacker.to_lower()
	var captured := victim.to_lower()
	if key == "strike":
		if kind == "castle":
			return "castle_bolt"
		if piece in ["p", "n", "b", "r", "q", "k"]:
			return "strike_" + piece
	elif key == "dismantle":
		if captured == "r":
			return "dismantle_rook"
		if captured == "q":
			return "dismantle_queen"
	elif key == "crown":
		if kind == "mate":
			return "mate_resolve"
		if kind == "promotion":
			return "promotion_rise"
	return key

static func play(audio, key: String, strength: float, pitch: float, kind := "", attacker := "", victim := "") -> void:
	key = select_cue(key, kind, attacker, victim)
	if not BANK.has(key):
		return
	var group := PackedStringArray()
	for name: String in BANK:
		group.append(PREFIX + name)
	audio.play_limited_effect(PREFIX + key, group, VOICES, clampf(strength, 0.0, 1.0), clampf(pitch, 0.7, 1.4))
