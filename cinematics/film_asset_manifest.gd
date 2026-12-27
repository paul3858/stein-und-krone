extends RefCounted
## Paths used by the film preparer. Keeping the manifest free of resource
## preloads lets preparation load only the figures involved in a move.

const FIRST_WORLDS := ["stone", "forest", "forge", "winter", "clockwork"]
const SECOND_WORLDS := ["coral", "astral", "porcelain", "jade", "aurora"]
const ROLES := ["P", "N", "B", "R", "Q", "K"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]

## Reviewed Blender species are optional so incomplete installations retain
## the previous sculpted guardians.
static func species_path(skin: String, role: String) -> String:
	var key := role.to_upper()
	if not ROLES.has(key) or not (FIRST_WORLDS.has(skin) or SECOND_WORLDS.has(skin)):
		return ""
	return "res://cinematics/species_models/%s_%s.glb" % [skin, key.to_lower()]

static func film_model_path(skin: String, role: String) -> String:
	var path := species_path(skin, role)
	return path if not path.is_empty() and ResourceLoader.exists(path) else sculpture_path(skin, role)

static func sculpture_path(skin: String, role: String) -> String:
	var key := role.to_upper()
	if not ROLES.has(key):
		return ""
	var group := "a" if FIRST_WORLDS.has(skin) else ("b" if SECOND_WORLDS.has(skin) else "")
	if group.is_empty():
		return ""
	return "res://cinematics/sculpted_%s/%s_%s.scn" % [group, skin, key.to_lower()]

static func normal_path(skin: String) -> String:
	if not FIRST_WORLDS.has(skin) and not SECOND_WORLDS.has(skin):
		return ""
	return "res://cinematics/surfaces/%s_normal.png" % skin

static func albedo_path(skin: String) -> String:
	if not FIRST_WORLDS.has(skin) and not SECOND_WORLDS.has(skin):
		return ""
	return "res://cinematics/surfaces/%s.png" % skin

## The atmosphere loads this panorama synchronously when the sky is first built.
## Preload it only for scenes that actually enable the reflective lighting.
static func reflection_path(skin: String) -> String:
	if not FIRST_WORLDS.has(skin) and not SECOND_WORLDS.has(skin):
		return ""
	return "res://cinematics/reflections/%s.hdr" % skin

## The stone hall uses larger baked resources than the other rooms. Keep them
## alive during preparation so constructing the room does not synchronously load them.
static func room_paths(skin: String) -> Array[String]:
	var paths: Array[String] = []
	if skin == "stone":
		var base := "res://cinematics/stone_cliffs_039/meshes/"
		for name: String in ["surface_data", "wall", "scree", "spur_0", "spur_1", "spur_2", "spur_3"]:
			paths.append(base + name + ".res")
	return paths

## Five material voices are reused in different event-specific phrases.
static func foley_path(skin: String, voice: int) -> String:
	if voice < 0 or voice >= 5 or (not FIRST_WORLDS.has(skin) and not SECOND_WORLDS.has(skin)):
		return ""
	return "res://audio/film_foley/%s_%d.wav" % [skin, voice]

## The action accent supplements the five reusable material voices.
static func foley_accent_path(skin: String, event: String) -> String:
	if not EVENTS.has(event) or (not FIRST_WORLDS.has(skin) and not SECOND_WORLDS.has(skin)):
		return ""
	return "res://audio/film_foley/accents/%s_%s.wav" % [skin, event]

static func physical_path(skin: String, event: String) -> String:
	if not EVENTS.has(event) or (not FIRST_WORLDS.has(skin) and not SECOND_WORLDS.has(skin)):
		return ""
	return "res://cinematics/physical_039/meshes/%s_%s.res" % [skin, event]

## Promotion choices share a prepared room. Preload all four choices so
## changing the selection never loads and compiles a sculpture on input.
static func sculpture_roles(context: Dictionary) -> Array[String]:
	var roles: Array[String] = []
	_add_role(roles, String(context.get("attacker", "P")))
	var event := String(context.get("event", ""))
	if event == "castle":
		_add_role(roles, "R")
	elif event == "promotion" or (event == "mate" and bool(context.get("mate_promotion", false))):
		for role: String in ["Q", "R", "B", "N"]:
			_add_role(roles, role)
	if event == "mate":
		_add_role(roles, "K")
	if event.begins_with("capture") or (event == "mate" and bool(context.get("mate_capture", false))):
		var victim := String(context.get("victim", ""))
		if victim.is_empty():
			victim = "R" if event == "capture_rook" else "Q"
		_add_role(roles, victim)
	return roles

static func _add_role(roles: Array[String], value: String) -> void:
	var role := value.to_upper()
	if ROLES.has(role) and not roles.has(role):
		roles.append(role)
