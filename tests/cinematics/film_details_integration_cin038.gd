extends SceneTree
## CIN-038. Exercise the actual film identity setup, seek and promotion retarget.

const Identity := preload("res://cinematics/film_identity.gd")
const Forms := preload("res://cinematics/guardian_forms.gd")
const ClockDetails := preload("res://cinematics/clockwork_film_detail.gd")
const WorldDetails := preload("res://cinematics/world_film_details.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("CIN-038 integrated details " + label)

func _poses(form: Node3D, skin: String) -> Array:
	var key: StringName = ClockDetails.META_ROTORS if skin == "clockwork" else WorldDetails.META_LAYERS
	var poses: Array = []
	if not form.has_meta(key):
		return poses
	for layer: Dictionary in form.get_meta(key):
		var node := layer.node as Node3D
		if is_instance_valid(node):
			poses.append(node.transform)
	return poses

func _run() -> void:
	var cases := 0
	for skin: String in Identity.PALETTES:
		for light: bool in [true, false]:
			var body_inks: Array = Forms._inks(skin, light)
			for i in range(body_inks.size()):
				var ink := body_inks[i] as StandardMaterial3D
				check(ink.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, skin + " opaque")
				check(ink.normal_enabled == (skin != "clockwork" and i in [0, 1]),
					skin + " body normal " + str(i))
				if ink.normal_enabled:
					check(ink.normal_texture != null and ink.uv1_triplanar and ink.normal_scale <= 0.201,
						skin + " restrained normal " + str(i))
			if skin in WorldDetails.WORLDS:
				var detail_inks: Array = WorldDetails._inks(skin, light)
				for i in range(detail_inks.size()):
					var ink := detail_inks[i] as StandardMaterial3D
					check(ink.normal_enabled == (i == WorldDetails.BASE), skin + " detail normal " + str(i))
					check(ink.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED, skin + " detail opaque")
			var actor := Node3D.new()
			root.add_child(actor)
			var identity := Identity.new()
			identity.setup(actor, "P", light, Callable(), skin)
			for role: String in ["P", "N", "Q", "P"]:
				var label := "%s/%s/%s" % [skin, role, str(light)]
				if role != identity.kind:
					var previous: WeakRef = weakref(identity.themed_form)
					check(identity.retarget(role, light, Callable()), label + " retarget")
					check(previous.get_ref() == null, label + " old form released")
				check(not _poses(identity.themed_form, skin).is_empty(), label + " attached")
				identity.sample(0.9, 0.7, 0.4)
				var before := _poses(identity.themed_form, skin)
				identity.sample(0.0, 0.0, 1.0)
				identity.sample(0.9, 0.7, 0.4)
				check(before == _poses(identity.themed_form, skin), label + " deterministic seek")
				cases += 1
			actor.free()
	print("CIN-038 integrated details cases=", cases, " failures=", failures)
	quit(1 if failures else 0)
