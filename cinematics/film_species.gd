extends RefCounted
## Compact Blender-authored species, shared by both sides. The board identity
## remains owned by FilmIdentity. All offsets are absolute in film time.

const Manifest := preload("res://cinematics/film_asset_manifest.gd")
const NAMES := {
	"stone": ["Schuttskarabäus", "Basaltramm", "Geodenorakel", "Belagerungsschildkröte", "Quarzsphinx", "Kronenmonolith"],
	"forest": ["Wurzelwicht", "Hirschwächter", "Schwebender Waldgeist", "Wanderbaum", "Blütenfalterin", "Uralter Eichenwächter"],
	"forge": ["Glutkäfer", "Schmelzsalander", "Ofenphönix", "Pressenschildkröte", "Schlackendrache", "Tiegelkoloss"],
	"winter": ["Fuchseisling", "Frosthirsch", "Eiskranich", "Gletscherschildkröte", "Schneesternmotte", "Eiskönigin"],
	"clockwork": ["Aufziehspinne", "Chronohengst", "Armillarsphäre", "Belagerungsautomat", "Zahnradlibelle", "Chronoschleife"],
	"coral": ["Riffkrabbe", "Korallenseepferd", "Leuchtqualle", "Muschelrücken", "Riffrochen", "Nautilusfürst"],
	"astral": ["Sternkäfer", "Kometenschlange", "Sternenkranich", "Astrolabiumwächter", "Sternenfalter", "Himmelsdrache"],
	"porcelain": ["Teekesselwicht", "Faltkranich", "Glasurkoi", "Pagodenschildkröte", "Fächerfalter", "Jadekirin"],
	"jade": ["Siegelkröte", "Palastlöwe", "Jadeschlange", "Torwächter", "Jadephönix", "Palastdrache"],
	"aurora": ["Kristallfuchs", "Polarhirsch", "Lichtqualle", "Eismonolith", "Polarlichtrochen", "Himmelswyrm"],
}
const ROLE_ORDER := ["P", "N", "B", "R", "Q", "K"]
static var _inks: Dictionary = {}

# Frequency, bend, twist and asymmetry for each material's movement.
# The role profile below changes the joint axes and the timing of the gesture.
const MOTION := {
	"stone": Vector4(0.65, 0.30, 0.09, 0.20),
	"forest": Vector4(1.45, 0.54, 0.24, 0.65),
	"forge": Vector4(1.10, 0.48, 0.16, 0.35),
	"winter": Vector4(0.85, 0.36, 0.25, 0.50),
	"clockwork": Vector4(2.10, 0.50, 0.35, 0.80),
	"coral": Vector4(1.65, 0.46, 0.32, 0.75),
	"astral": Vector4(1.30, 0.39, 0.48, 0.60),
	"porcelain": Vector4(0.90, 0.42, 0.20, 0.30),
	"jade": Vector4(1.20, 0.49, 0.38, 0.70),
	"aurora": Vector4(1.80, 0.43, 0.43, 0.55),
}
const JOINT_AXES := {
	"P": Vector3(0.85, 0.35, 0.55), "N": Vector3(1.15, 0.55, 0.40),
	"B": Vector3(0.55, 0.90, 0.85), "R": Vector3(0.80, 0.25, 0.65),
	"Q": Vector3(0.65, 1.15, 1.0), "K": Vector3(0.95, 0.75, 0.70),
}

static func form_name(skin: String, role: String) -> String:
	var index := ROLE_ORDER.find(role.to_upper())
	if index < 0 or not NAMES.has(skin):
		return ""
	return String(NAMES[skin][index])

static func attach(form: Node3D, skin: String, role: String, light_side: bool) -> bool:
	var path := Manifest.species_path(skin, role)
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	var packed := ResourceLoader.load(path) as PackedScene
	if packed == null:
		return false
	var model := packed.instantiate() as Node3D
	if model == null:
		return false
	model.name = "SpeciesModel"
	form.add_child(model)
	var pivots: Dictionary = {}
	for label: String in ["Left", "Right", "Crest", "Tail"]:
		var pivot := model.find_child(label, true, false) as Node3D
		if pivot != null:
			pivots[label] = [pivot, pivot.transform]
	form.set_meta(&"species_pivots", pivots)
	form.set_meta(&"species_role", role.to_upper())
	for part: Node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := part as MeshInstance3D
		if instance.mesh == null:
			continue
		for i in range(instance.mesh.get_surface_count()):
			var source := instance.mesh.surface_get_material(i) as StandardMaterial3D
			if source == null:
				continue
			instance.set_surface_override_material(i, _ink(source, skin, light_side))
	return true

static func _ink(source: StandardMaterial3D, skin: String, light_side: bool) -> StandardMaterial3D:
	var key := "%s/%s/%s" % [skin, source.resource_name, str(light_side)]
	if _inks.has(key):
		return _inks[key] as StandardMaterial3D
	var mat := source.duplicate() as StandardMaterial3D
	var name_key := source.resource_name.to_lower()
	var is_glow := name_key.ends_with("_4")
	if not is_glow:
		var tint := Color("#e8d6b5") if light_side else Color("#26314b")
		mat.albedo_color = mat.albedo_color.lerp(tint, 0.12 if light_side else 0.48)
	# World-specific microstructure stays in local space as the creature moves.
	if name_key.ends_with("_0") or name_key.ends_with("_1") or name_key.ends_with("_2"):
		var normal_path := Manifest.normal_path(skin)
		if ResourceLoader.exists(normal_path):
			mat.normal_enabled = true
			mat.normal_texture = ResourceLoader.load(normal_path) as Texture2D
			mat.normal_scale = 0.20
			mat.uv1_triplanar = true
			mat.uv1_scale = Vector3.ONE * 2.8
	_inks[key] = mat
	return mat

static func sample(form: Node3D, skin: String, opened: float, action: float, progress: float) -> void:
	if not form.has_meta(&"species_pivots"):
		return
	var pivots: Dictionary = form.get_meta(&"species_pivots")
	var reveal := clampf(opened, 0.0, 1.0)
	var force := clampf(action, 0.0, 1.0)
	var profile: Vector4 = MOTION.get(skin, MOTION["stone"])
	var axes: Vector3 = JOINT_AXES.get(String(form.get_meta(&"species_role", "P")), Vector3.ONE)
	var phase := progress * TAU * profile.x
	var rhythm := sin(phase)
	# Clockwork joints advance in short strokes; coral and forest joints flow.
	if skin == "clockwork":
		rhythm = tanh(rhythm * 2.8)
	elif skin == "stone" or skin == "forge":
		rhythm = signf(rhythm) * pow(absf(rhythm), 2.0)
	for label: String in pivots:
		var entry: Array = pivots[label]
		var pivot := entry[0] as Node3D
		var rest: Transform3D = entry[1]
		var turn := Vector3.ZERO
		match label:
			"Left", "Right":
				var side := -1.0 if label == "Left" else 1.0
				var wave := sin(phase + side * profile.w)
				turn = Vector3(-force * profile.y * axes.x,
					side * (force * profile.z * axes.y + reveal * wave * 0.055),
					side * (force * profile.y * axes.z * 0.55 + (1.0 - reveal) * 0.12))
			"Crest":
				turn = Vector3(force * profile.y * axes.z * 0.55,
					reveal * rhythm * profile.z * axes.y * 0.30, force * profile.z * 0.18)
			"Tail":
				turn = Vector3(force * profile.y * axes.x * 0.28,
					reveal * rhythm * profile.z * axes.y * 0.65 + force * profile.z * 0.4,
					force * profile.y * axes.z * 0.14)
		pivot.transform = rest * Transform3D(Basis.from_euler(turn), Vector3.ZERO)
