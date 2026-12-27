extends SceneTree
## Check the short contact forms and their light option without a GPU.

const Impact := preload("res://cinematics/impact_presentation.gd")
const Base := preload("res://cinematics/world_base.gd")
const Audio := preload("res://cinematics/film_audio.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
const SOURCE := Vector3(-2, 0, 0)
const TARGET := Vector3(2, 0, 0)
const VIEW := Vector3(3, 3, 7)

var failures := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		if failures <= 30:
			push_error("IMPACT-034 flash " + label)

func _initialize() -> void:
	var cases := 0
	for skin: String in SKINS:
		for event: String in EVENTS:
			var label := skin + "/" + event
			var rig := Impact.new()
			root.add_child(rig)
			rig.configure(skin, event)
			var contact: float = Base.contact_beat(event, skin)
			var seconds: float = Audio.duration_for(event)
			var flashes: Array = rig.get("_flashes")
			_check(flashes.size() == 2, label + " two contact forms")
			if flashes.size() != 2:
				rig.free()
				continue
			rig.sample_impact(contact, SOURCE, TARGET, contact, true, VIEW)
			for flash: MeshInstance3D in flashes:
				_check(not flash.visible, label + " no premature flash")
				_check(flash.mesh != null and flash.mesh.get_surface_count() > 0
					and flash.mesh.get_aabb().size.length() > 0.1, label + " shaped mesh")
			var peak := contact + 0.04 / seconds
			rig.sample_impact(peak, SOURCE, TARGET, contact, true, VIEW)
			var center := TARGET
			if event == "promotion":
				center = SOURCE
			elif event == "castle":
				center = SOURCE.lerp(TARGET, 0.5)
			var normal := (VIEW - center).normalized()
			for i in range(flashes.size()):
				var flash := flashes[i] as MeshInstance3D
				_check(flash.is_visible_in_tree(), label + " lit visible")
				var expected := center + Vector3.UP * 0.92 + normal * (0.62 + float(i) * 0.025) - Vector3.RIGHT * 0.12
				_check(flash.transform.is_finite() and flash.position.distance_to(expected) < 0.01,
					label + " contact placement")
			var material := (flashes[0] as MeshInstance3D).material_override as StandardMaterial3D
			_check(material != null and material.albedo_color.a > 0.5, label + " peak opacity")
			var first: Transform3D = (flashes[0] as MeshInstance3D).transform
			var second: Transform3D = (flashes[1] as MeshInstance3D).transform
			_check(first.basis.z.normalized().dot(normal) > 0.99
				and absf(first.basis.z.normalized().dot(second.basis.z.normalized()) - cos(0.70)) < 0.01,
				label + " camera-facing planes")
			rig.sample_impact(peak, SOURCE, TARGET, contact, false, VIEW)
			_check(rig.visible, label + " material reaction retained")
			for flash: MeshInstance3D in flashes:
				_check(not flash.is_visible_in_tree(), label + " reduced light hides flash")
			rig.sample_impact(contact + 0.50 / seconds, SOURCE, TARGET, contact, true, VIEW)
			for flash: MeshInstance3D in flashes:
				_check(not flash.visible, label + " flash decays")
			rig.sample_impact(peak, SOURCE, TARGET, contact, true, VIEW)
			_check(first.is_equal_approx((flashes[0] as MeshInstance3D).transform),
				label + " seek restored")
			rig.free()
			cases += 1
	print("IMPACT-034 flash cases=", cases, " failures=", failures)
	quit(1 if failures or cases != SKINS.size() * EVENTS.size() else 0)
