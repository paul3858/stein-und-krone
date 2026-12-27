extends Node
## Material Foley for the film director. All cues are scheduled on the film's
## absolute progress. Seeking backwards and skipping never leave a voice alive.
## Cue columns are progress (per mille), voice, source-to-target position,
## gain and pitch in semitones. Voices are strain, release, travel, contact, tail.

const SKINS := ["stone", "forest", "forge", "winter", "clockwork", "coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const GAIN := 0.34
const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const FilmAudio := preload("res://cinematics/film_audio.gd")
## Accent gain, pan along the action and pitch adjustment for each gesture.
const ACCENTS := {
	"castle": Vector3(0.58, 0.50, 0.0), "promotion": Vector3(0.53, 0.20, 0.0),
	"capture_rook": Vector3(0.62, 1.0, 0.0), "capture_queen": Vector3(0.68, 1.0, 0.0),
	"mate": Vector3(0.59, 0.91, 0.0),
}
## Lead and tail timing offsets in milliseconds, source-to-target position,
## impact gain.
## Contact cues remain fixed to the score's contact anchor.
const ROLE_AUDIO := {
	"P": Vector4(10, -12, 0.88, 0.94), "N": Vector4(-15, 16, 1.14, 1.02),
	"B": Vector4(-7, 12, 1.08, 0.97), "R": Vector4(-20, 20, 0.94, 1.06),
	"Q": Vector4(-12, 24, 1.12, 1.04), "K": Vector4(-16, 15, 0.90, 1.01),
}
## How much room to leave for the contact. Values are the lead-in window in
## seconds and the lowest gain for a movement sound that crosses the impact.
const CONTACT_SPACE := {
	"castle": Vector2(0.13, 0.86), "promotion": Vector2(0.19, 0.83),
	"capture_rook": Vector2(0.19, 0.78), "capture_queen": Vector2(0.25, 0.73),
	"mate": Vector2(0.24, 0.76),
}
const MATERIAL_SPACE := {
	"stone": 1.05, "forest": 0.86, "forge": 1.10, "winter": 0.96,
	"clockwork": 1.08, "coral": 0.82, "astral": 0.93, "porcelain": 0.90,
	"jade": 1.00, "aurora": 0.85,
}
## Balance the broad strike and the material accent separately. Stone and
## jade favour weight, while porcelain and water favour their ringing detail.
const CONTACT_COLOR := {
	"stone": Vector2(1.08, 0.95), "forest": Vector2(0.98, 1.08),
	"forge": Vector2(1.07, 1.06), "winter": Vector2(1.03, 1.03),
	"clockwork": Vector2(1.00, 1.10), "coral": Vector2(0.96, 1.10),
	"astral": Vector2(0.98, 1.08), "porcelain": Vector2(0.95, 1.11),
	"jade": Vector2(1.06, 0.98), "aurora": Vector2(0.98, 1.09),
}
## Timing offsets in milliseconds and pitch in semitones for two alternate
## gestures. The impact cues stay on the authored contact anchor.
const VARIANT_GESTURES := {
	"stone": [Vector4(-18, 12, 16, -1), Vector4(12, -16, 24, 1)],
	"forest": [Vector4(22, -9, 18, 1), Vector4(-12, 18, -14, -1)],
	"forge": [Vector4(-24, 8, 24, -1), Vector4(8, -20, -12, 1)],
	"winter": [Vector4(14, -14, 20, 1), Vector4(-16, 9, -18, -1)],
	"clockwork": [Vector4(-20, 14, 12, -1), Vector4(16, -18, 22, 1)],
	"coral": [Vector4(24, -12, 28, -1), Vector4(-14, 20, 12, 1)],
	"astral": [Vector4(-10, 19, 26, 1), Vector4(19, -11, -16, -1)],
	"porcelain": [Vector4(16, -12, 10, 1), Vector4(-18, 16, 24, -1)],
	"jade": [Vector4(-14, 12, 20, -1), Vector4(18, -16, 10, 1)],
	"aurora": [Vector4(20, -18, 30, 1), Vector4(-16, 14, -12, -1)],
}
const PHRASES := {
	"stone": {
		"castle": [[92,0,0.0,0.86,-2],[174,1,1.0,0.72,1],[259,2,0.34,0.84,-1],[363,0,0.72,0.64,-1],[550,3,0.5,0.90,-2],[635,1,0.80,0.62,0],[779,4,0.46,0.72,-1]],
		"promotion": [[104,0,0.1,0.78,-1],[210,1,0.2,0.72,1],[294,0,0.15,0.71,0],[405,2,0.4,0.86,1],[580,3,0.6,0.81,-1],[651,1,0.7,0.67,1],[803,4,0.5,0.75,0]],
		"capture_rook": [[143,0,0.0,0.78,-2],[254,1,0.0,0.77,-1],[371,2,0.55,0.94,1],[540,3,1.0,1.00,-2],[584,1,0.91,0.71,0],[711,4,0.82,0.66,-1]],
		"capture_queen": [[82,0,0.0,0.74,-2],[203,1,0.08,0.83,0],[322,0,0.19,0.62,-1],[462,2,0.54,0.98,1],[610,3,1.0,1.02,-1],[671,1,0.94,0.67,1],[796,4,0.81,0.78,-1]],
		"mate": [[81,0,0.0,0.72,-3],[191,1,0.12,0.70,0],[311,0,0.23,0.77,-2],[473,2,0.50,0.96,0],[650,3,1.0,1.05,-2],[703,1,0.89,0.71,-1],[773,4,0.80,0.81,-1],[893,4,0.37,0.49,2]],
	},
	"forest": {
		"castle": [[71,2,0.2,0.72,1],[190,0,0.91,0.77,0],[291,1,0.0,0.68,2],[396,2,0.58,0.81,-1],[550,3,0.5,0.78,1],[707,4,0.27,0.68,1],[851,1,0.74,0.51,2]],
		"promotion": [[95,0,0.0,0.74,1],[181,2,0.27,0.69,2],[317,1,0.3,0.83,0],[430,0,0.56,0.67,2],[580,3,0.7,0.79,0],[636,4,0.8,0.70,2],[844,2,0.57,0.61,1]],
		"capture_rook": [[128,2,0.05,0.72,0],[255,1,0.12,0.77,2],[382,0,0.48,0.76,1],[467,2,0.78,0.84,2],[540,3,1.0,0.94,0],[638,4,0.82,0.72,1]],
		"capture_queen": [[78,0,0.0,0.70,1],[179,2,0.10,0.78,2],[286,1,0.20,0.84,-1],[419,0,0.39,0.66,1],[518,2,0.71,0.96,2],[610,3,1.0,0.98,-1],[701,4,0.90,0.71,1],[848,2,0.53,0.52,2]],
		"mate": [[69,2,0.0,0.76,0],[214,0,0.11,0.76,1],[342,1,0.25,0.79,0],[480,2,0.49,0.86,2],[569,1,0.81,0.69,1],[650,3,1.0,1.00,-1],[746,4,0.89,0.83,1],[901,2,0.30,0.50,0]],
	},
	"forge": {
		"castle": [[105,0,0.05,0.86,-2],[211,1,0.95,0.79,-1],[294,1,0.10,0.64,1],[409,2,0.53,0.81,-1],[550,3,0.50,0.89,-1],[612,1,0.73,0.74,1],[776,4,0.43,0.75,-1]],
		"promotion": [[74,2,0.04,0.71,-2],[181,0,0.15,0.83,-1],[305,1,0.30,0.77,1],[433,2,0.45,0.88,1],[580,3,0.67,0.96,0],[652,1,0.76,0.72,2],[790,4,0.57,0.83,0]],
		"capture_rook": [[126,0,0.00,0.89,-2],[238,1,0.11,0.80,0],[376,2,0.56,0.96,-1],[540,3,1.0,1.02,-2],[559,1,0.98,0.62,2],[686,4,0.86,0.79,-1]],
		"capture_queen": [[87,0,0.02,0.86,-2],[194,1,0.12,0.82,1],[318,0,0.28,0.72,-1],[452,2,0.55,0.95,1],[610,3,1.0,1.04,-1],[636,1,0.96,0.72,2],[750,4,0.81,0.85,0]],
		"mate": [[91,2,0.0,0.65,-2],[199,0,0.12,0.91,-2],[314,1,0.24,0.81,0],[470,0,0.38,0.73,-1],[545,2,0.67,0.95,1],[650,3,1.0,1.06,-2],[686,1,0.94,0.74,2],[814,4,0.73,0.83,0]],
	},
	"winter": {
		"castle": [[116,1,0.02,0.70,1],[204,0,0.93,0.69,0],[310,2,0.47,0.75,1],[389,1,0.24,0.64,2],[550,3,0.52,0.79,-1],[668,4,0.66,0.72,1]],
		"promotion": [[84,0,0.02,0.72,-1],[222,1,0.13,0.74,1],[329,2,0.36,0.75,2],[455,1,0.58,0.68,2],[580,3,0.70,0.85,0],[612,4,0.76,0.72,1],[798,4,0.48,0.50,2]],
		"capture_rook": [[152,0,0.0,0.69,-1],[260,1,0.10,0.74,2],[366,2,0.45,0.83,2],[540,3,1.0,0.94,0],[565,1,0.97,0.67,1],[718,4,0.82,0.68,0]],
		"capture_queen": [[94,1,0.0,0.72,0],[187,0,0.09,0.77,-1],[303,2,0.33,0.78,1],[464,1,0.63,0.71,2],[523,2,0.77,0.90,2],[610,3,1.0,0.98,-1],[690,4,0.91,0.74,1]],
		"mate": [[76,0,0.0,0.71,-2],[205,1,0.12,0.76,1],[355,2,0.32,0.82,2],[482,0,0.53,0.61,-1],[574,1,0.78,0.72,2],[650,3,1.0,0.99,-1],[731,4,0.85,0.78,1],[882,4,0.32,0.48,2]],
	},
	"clockwork": {
		"castle": [[67,1,0.0,0.70,0],[142,0,0.14,0.76,-1],[237,1,0.87,0.71,2],[330,0,0.38,0.69,1],[412,2,0.54,0.82,-1],[550,3,0.5,0.92,0],[627,1,0.73,0.66,1],[777,4,0.44,0.72,-1]],
		"promotion": [[85,0,0.0,0.78,-1],[169,1,0.11,0.70,0],[246,1,0.25,0.65,2],[367,0,0.39,0.74,1],[456,2,0.55,0.82,1],[580,3,0.71,0.85,0],[649,1,0.77,0.71,2],[796,4,0.52,0.72,0]],
		"capture_rook": [[120,0,0.0,0.77,-1],[231,1,0.1,0.78,1],[307,1,0.25,0.67,2],[407,2,0.58,0.93,0],[540,3,1.0,0.96,-1],[574,1,0.96,0.72,1],[725,4,0.82,0.69,0]],
		"capture_queen": [[76,1,0.0,0.68,0],[149,0,0.08,0.81,-1],[270,1,0.20,0.73,1],[353,0,0.34,0.70,2],[477,2,0.62,0.90,0],[610,3,1.0,1.01,0],[652,1,0.96,0.70,2],[787,4,0.74,0.74,-1]],
		"mate": [[75,0,0.0,0.77,-2],[164,1,0.12,0.68,0],[252,0,0.26,0.73,-1],[365,1,0.35,0.71,2],[511,2,0.59,0.90,1],[650,3,1.0,1.03,-1],[690,1,0.95,0.76,2],[812,4,0.79,0.77,0],[906,1,0.32,0.48,-1]],
	},
	"coral": {
		"castle": [[89,2,0.07,0.74,0],[199,0,0.88,0.73,-1],[307,1,0.08,0.73,1],[418,2,0.49,0.84,2],[550,3,0.50,0.85,-1],[683,4,0.66,0.72,1]],
		"promotion": [[75,0,0.0,0.70,-1],[182,2,0.16,0.76,0],[303,1,0.28,0.75,2],[440,2,0.53,0.82,1],[580,3,0.7,0.85,-1],[627,4,0.77,0.74,1],[815,1,0.48,0.49,2]],
		"capture_rook": [[134,2,0.0,0.68,1],[244,0,0.11,0.76,-1],[354,1,0.29,0.72,2],[438,2,0.60,0.88,2],[540,3,1.0,0.96,-1],[679,4,0.82,0.72,0]],
		"capture_queen": [[83,0,0.0,0.72,0],[207,2,0.10,0.73,1],[327,1,0.29,0.79,2],[463,0,0.49,0.67,-1],[529,2,0.73,0.87,2],[610,3,1.0,0.97,-1],[731,4,0.88,0.75,1]],
		"mate": [[67,2,0.0,0.72,0],[193,0,0.11,0.78,-1],[327,1,0.25,0.76,1],[459,2,0.48,0.82,2],[552,1,0.73,0.67,2],[650,3,1.0,0.99,-1],[748,4,0.88,0.81,1],[893,2,0.31,0.49,0]],
	},
	"astral": {
		"castle": [[81,0,0.04,0.69,-2],[202,1,0.92,0.68,1],[288,2,0.39,0.78,0],[410,1,0.65,0.60,2],[550,3,0.5,0.78,-1],[668,4,0.52,0.72,0]],
		"promotion": [[97,2,0.0,0.68,0],[225,0,0.13,0.73,-1],[354,1,0.32,0.71,2],[450,2,0.51,0.82,1],[580,3,0.7,0.84,-1],[632,4,0.75,0.71,2],[815,4,0.47,0.48,0]],
		"capture_rook": [[140,0,0.0,0.74,-2],[271,1,0.17,0.67,1],[401,2,0.54,0.87,1],[540,3,1.0,0.90,-1],[614,4,0.91,0.67,1]],
		"capture_queen": [[69,2,0.0,0.67,-1],[194,0,0.11,0.73,-2],[318,1,0.26,0.72,1],[453,2,0.54,0.89,2],[610,3,1.0,0.95,-1],[683,4,0.92,0.75,1],[856,4,0.55,0.51,2]],
		"mate": [[70,0,0.0,0.74,-2],[209,2,0.12,0.70,-1],[342,1,0.28,0.72,1],[470,0,0.41,0.64,0],[561,2,0.68,0.88,2],[650,3,1.0,0.98,-1],[731,4,0.86,0.80,1],[900,4,0.30,0.49,2]],
	},
	"porcelain": {
		"castle": [[99,1,0.02,0.70,1],[211,0,0.90,0.69,-1],[292,1,0.19,0.65,0],[404,2,0.54,0.77,1],[550,3,0.50,0.87,0],[649,1,0.79,0.65,2],[793,4,0.46,0.70,1]],
		"promotion": [[81,0,0.01,0.70,-1],[198,1,0.17,0.69,1],[298,2,0.32,0.74,1],[399,1,0.48,0.63,2],[580,3,0.7,0.86,-1],[608,4,0.78,0.70,1],[774,4,0.49,0.54,2]],
		"capture_rook": [[129,1,0.0,0.67,1],[241,0,0.09,0.73,-1],[382,2,0.53,0.84,1],[540,3,1.0,0.94,0],[564,1,0.97,0.67,2],[699,4,0.82,0.68,1]],
		"capture_queen": [[73,0,0.0,0.72,-1],[188,1,0.09,0.71,0],[317,0,0.24,0.62,-1],[456,2,0.55,0.87,1],[610,3,1.0,0.98,-1],[643,1,0.97,0.70,2],[751,4,0.81,0.71,1]],
		"mate": [[75,0,0.0,0.71,-1],[190,1,0.13,0.68,1],[315,2,0.32,0.77,2],[471,0,0.43,0.65,-1],[548,2,0.73,0.88,1],[650,3,1.0,0.99,-1],[685,1,0.96,0.69,2],[810,4,0.75,0.75,1]],
	},
	"jade": {
		"castle": [[84,0,0.02,0.76,-1],[179,1,0.88,0.70,1],[280,2,0.34,0.76,0],[387,0,0.61,0.63,-1],[550,3,0.5,0.84,-1],[660,4,0.56,0.71,1]],
		"promotion": [[99,2,0.02,0.69,-1],[208,0,0.14,0.75,-1],[327,1,0.29,0.71,1],[436,2,0.53,0.80,1],[580,3,0.7,0.87,-1],[645,4,0.77,0.72,1],[820,1,0.49,0.49,2]],
		"capture_rook": [[121,0,0.0,0.76,-1],[244,1,0.12,0.71,1],[380,2,0.52,0.87,0],[540,3,1.0,0.96,-1],[608,4,0.89,0.67,1]],
		"capture_queen": [[80,0,0.0,0.74,-1],[201,1,0.11,0.75,1],[325,2,0.35,0.77,0],[452,0,0.52,0.65,-1],[519,2,0.73,0.87,1],[610,3,1.0,0.97,-1],[744,4,0.86,0.73,1]],
		"mate": [[67,0,0.0,0.74,-2],[203,2,0.11,0.72,0],[330,1,0.25,0.73,1],[473,0,0.43,0.65,-1],[560,2,0.72,0.86,1],[650,3,1.0,1.00,-1],[731,4,0.89,0.77,1],[888,4,0.32,0.50,2]],
	},
	"aurora": {
		"castle": [[95,2,0.02,0.70,1],[204,0,0.90,0.71,-1],[309,1,0.16,0.67,1],[414,2,0.49,0.80,2],[550,3,0.50,0.83,0],[679,4,0.62,0.70,1]],
		"promotion": [[71,0,0.0,0.70,-1],[183,2,0.15,0.73,1],[309,1,0.31,0.72,2],[448,2,0.53,0.82,2],[580,3,0.7,0.86,-1],[625,4,0.78,0.74,1],[811,4,0.47,0.50,2]],
		"capture_rook": [[139,0,0.0,0.67,0],[254,1,0.13,0.72,1],[384,2,0.51,0.86,2],[540,3,1.0,0.94,-1],[577,1,0.96,0.68,2],[711,4,0.83,0.67,1]],
		"capture_queen": [[80,0,0.0,0.70,-1],[197,2,0.10,0.73,1],[322,1,0.26,0.73,2],[453,0,0.43,0.63,-1],[521,2,0.72,0.88,2],[610,3,1.0,0.97,-1],[688,4,0.92,0.74,1]],
		"mate": [[70,2,0.0,0.71,0],[197,0,0.12,0.73,-1],[339,1,0.26,0.72,2],[475,2,0.50,0.81,1],[561,1,0.77,0.65,2],[650,3,1.0,0.99,-1],[740,4,0.87,0.78,1],[890,2,0.30,0.49,0]],
	},
}

static var _prepared: Dictionary = {}
static var _standalone_accents: Dictionary = {}
var _voices: Array[AudioStreamPlayer2D] = []
var _cues: Array = []
var _started: Array[bool] = []
var _seconds := 1.0
var _base_seconds := 1.0
var _rate := 1.0
var _level := 1.0
var _paused := false
var _last := -1.0

## Prepare just one world. The returned array can be held by FilmPreparation.
static func prepare(skin: String) -> Array[AudioStream]:
	var empty: Array[AudioStream] = []
	if not SKINS.has(skin):
		return empty
	if _prepared.has(skin):
		return _prepared[skin]
	var streams: Array[AudioStream] = []
	for i in range(5):
		var path := "res://audio/film_foley/%s_%d.wav" % [skin, i]
		if not ResourceLoader.exists(path):
			return empty
		var stream := load(path) as AudioStream
		if stream == null:
			return empty
		streams.append(stream)
	_prepared[skin] = streams
	return streams

static func cues_for(skin: String, event: String) -> Array:
	if not PHRASES.has(skin) or not EVENTS.has(event):
		return []
	return PHRASES[skin][event]

## Give the contact transient room without raising the master volume or
## changing the timing of the authored material sounds. No per-frame gain
## changes are needed because the overlap is known when the cue is prepared.
static func movement_gain(skin: String, event: String, cue: Array, stream: AudioStream,
		seconds: float, contact: float) -> float:
	if int(cue[1]) in [3, 5] or stream == null or seconds <= 0.0:
		return 1.0
	var until_contact := (contact - float(cue[0]) * 0.001) * seconds
	if until_contact <= 0.0:
		return 1.0
	var space: Vector2 = CONTACT_SPACE.get(event, CONTACT_SPACE["mate"])
	var window := space.x * float(MATERIAL_SPACE.get(skin, 1.0))
	var pitch := pow(2.0, float(cue[4]) / 12.0)
	var end := stream.get_length() / pitch
	var overlap := smoothstep(until_contact - window, until_contact, end)
	return lerpf(1.0, space.y, overlap)

func configure(skin: String, event: String, seconds: float, level: float,
		prepared: Array = [], role: String = "", variant: int = 0, intensity: float = 1.0) -> bool:
	_clear()
	_cues = cues_for(skin, event).duplicate()
	if _cues.is_empty() or seconds <= 0.0:
		return false
	# A supplied array belongs to the preparation service. Missing optional
	# accents never trigger a synchronous load during a live match.
	var streams: Array = prepared.duplicate() if not prepared.is_empty() else prepare(skin).duplicate()
	if streams.size() < 5:
		return false
	if prepared.is_empty():
		# Standalone scene studio and headless tools have no preparation service.
		var path := Manifest.foley_accent_path(skin, event)
		if not path.is_empty() and not _standalone_accents.has(path) and ResourceLoader.exists(path):
			_standalone_accents[path] = load(path) as AudioStream
		streams.append(_standalone_accents.get(path))
	if streams.size() > 5 and streams[5] is AudioStream:
		var accent: Vector3 = ACCENTS[event]
		var anchor := roundi(float(FilmAudio.CONTACT[event]) * 1000.0)
		_cues.append([anchor, 5, accent.y, accent.x, int(accent.z)])
	var contact := roundi(float(FilmAudio.CONTACT[event]) * 1000.0)
	var profile: Vector4 = ROLE_AUDIO.get(role.to_upper(), Vector4(0, 0, 1, 1))
	var color: Vector2 = CONTACT_COLOR.get(skin, Vector2.ONE)
	var gesture := Vector4.ZERO
	if variant > 0 and VARIANT_GESTURES.has(skin):
		gesture = VARIANT_GESTURES[skin][clampi(variant - 1, 0, 1)]
	for i in range(_cues.size()):
		var cue: Array = _cues[i].duplicate()
		var at := int(cue[0])
		var voice := int(cue[1])
		if voice != 3 and voice != 5:
			var shift := profile.x * float(contact - at) / float(contact) if at < contact \
				else profile.y * float(at - contact) / float(1000 - contact)
			cue[0] = clampi(at + roundi(shift), 0, 990)
			var shifted := int(cue[0])
			var offset := gesture.x if shifted < contact else gesture.z
			if voice == 2:
				offset += gesture.y
			# Fade offsets to zero at contact and at the film boundaries.
			var distance := absf(float(shifted - contact))
			var edge := float(contact if shifted < contact else 1000 - contact)
			cue[0] = clampi(shifted + roundi(offset * sin(PI * clampf(distance / maxf(edge, 1.0), 0.0, 1.0))), 0, 990)
			cue[4] = int(cue[4]) + roundi(gesture.w)
			cue[3] = float(cue[3]) * lerpf(0.82, 1.0, clampf(intensity, 0.0, 1.0))
		cue[2] = clampf(0.5 + (float(cue[2]) - 0.5) * profile.z, 0.0, 1.0)
		if voice == 3 or voice == 5:
			cue[3] = float(cue[3]) * profile.w * (color.x if voice == 3 else color.y)
		else:
			cue[3] = float(cue[3]) * movement_gain(skin, event, cue,
				streams[voice] as AudioStream, seconds, float(FilmAudio.CONTACT[event]))
		_cues[i] = cue
	_cues.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	_base_seconds = seconds
	_seconds = seconds
	_rate = 1.0
	_level = clampf(level, 0.0, 1.0)
	for cue: Array in _cues:
		var player := AudioStreamPlayer2D.new()
		player.stream = streams[int(cue[1])] as AudioStream
		player.max_distance = 1000000.0
		player.panning_strength = 0.70
		player.pitch_scale = pow(2.0, float(cue[4]) / 12.0)
		player.volume_db = _volume(float(cue[3]))
		add_child(player)
		_voices.append(player)
		_started.append(false)
	return true

func _volume(gain: float) -> float:
	return linear_to_db(maxf(0.0001, _level * GAIN * gain))

func set_level(level: float) -> void:
	_level = clampf(level, 0.0, 1.0)
	for i in range(_voices.size()):
		_voices[i].volume_db = _volume(float(_cues[i][3]))

## The scene studio can change transport speed. The source position still
## follows normalized film time, while the mixer advances at the new rate.
func set_speed(rate: float) -> void:
	_rate = clampf(rate, 0.25, 2.0)
	_seconds = _base_seconds / _rate
	for i in range(_voices.size()):
		_voices[i].pitch_scale = pow(2.0, float(_cues[i][4]) / 12.0) * _rate

func set_paused(paused: bool) -> void:
	_paused = paused
	# AudioServer applies this change on the next mix. Keep the voices alive so
	# resuming does not introduce a new transient in the middle of a texture.
	for player: AudioStreamPlayer2D in _voices:
		player.stream_paused = paused

func sample(progress: float, source_screen: Vector2, target_screen: Vector2) -> void:
	if _paused or _voices.is_empty():
		return
	var p := clampf(progress, 0.0, 1.0)
	if p >= 1.0:
		stop()
		_last = p
		return
	var jump := _last < 0.0 or p < _last or (p - _last) * _seconds > 0.24
	for i in range(_voices.size()):
		var cue: Array = _cues[i]
		var player := _voices[i]
		var start := float(cue[0]) * 0.001
		var elapsed := (p - start) * _seconds * player.pitch_scale
		player.position = source_screen.lerp(target_screen, float(cue[2]))
		if elapsed < 0.0:
			if player.playing:
				player.stop()
			_started[i] = false
			continue
		if player.stream == null or elapsed >= player.stream.get_length():
			if player.playing:
				player.stop()
			_started[i] = true
			continue
		if not _started[i] or jump:
			player.play(elapsed)
			_started[i] = true
		elif player.playing:
			# Correct only large drift. Restarting on each frame causes clicks.
			var cursor := player.get_playback_position() + AudioServer.get_time_since_last_mix() * player.pitch_scale
			if absf(cursor - elapsed) > 0.26:
				player.seek(elapsed)
	_last = p

func stop() -> void:
	for player: AudioStreamPlayer2D in _voices:
		player.stop()
	_started.fill(false)
	_last = -1.0

func _clear() -> void:
	stop()
	for player: AudioStreamPlayer2D in _voices:
		player.free()
	_voices.clear()
	_started.clear()
	_cues = []
	_paused = false
