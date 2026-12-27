extends SceneTree
## Film poses must be reproducible when seeking and must stage the target.

const Base := preload("res://cinematics/world_base.gd")
const Caption := preload("res://cinematics/film_caption.gd")
const SKINS := ["stone", "forest", "forge", "winter", "clockwork",
	"coral", "astral", "porcelain", "jade", "aurora"]
const EVENTS := ["capture_rook", "capture_queen", "castle", "promotion", "mate"]
const KINDS := ["P", "N", "B", "R", "Q", "K"]

var failures := 0
var cases := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("ACTION-032 " + label)

func _run() -> void:
	for skin: String in SKINS:
		var script := load("res://cinematics/world_%s.gd" % skin) as GDScript
		for event: String in EVENTS:
			var world := script.new() as Node3D
			root.add_child(world)
			var kind: String = KINDS[cases % KINDS.size()]
			world.call("configure", {"skin_id": skin, "event": event, "attacker": kind,
				"victim": "R" if event == "capture_rook" else "Q",
				"promotion": "N", "white": cases % 2 == 0, "intense_lights": true})
			var ids: Array = world.get("_identities")
			var label := skin + "/" + event
			_check(ids.size() == 2, label + " identities")
			if ids.size() != 2:
				world.free()
				continue
			var lead := (ids[0] as Node).get_parent() as Node3D
			var partner := (ids[1] as Node).get_parent() as Node3D
			world.call("sample", Base.audio_contact_beat(event))
			var pose := lead.transform
			var other_pose := partner.transform
			var rig := world.get("_action_rig") as Node3D
			_check(is_instance_valid(rig) and rig.visible, label + " action at contact")
			_check((ids[0] as Node).get("guardian").visible, label + " visible form")
			if event in ["capture_rook", "capture_queen", "mate"]:
				var start: Vector3 = world.get("_lead_landmark")
				var actual: Vector3 = world.call("_actor_position", 0)
				var horizontal := Vector2(actual.x - start.x, actual.z - start.z).length()
				_check(horizontal < 1.3, label + " lead planted at contact")
			world.call("sample", 0.20)
			world.call("sample", Base.audio_contact_beat(event))
			_check(lead.transform.is_equal_approx(pose), label + " lead seek")
			_check(partner.transform.is_equal_approx(other_pose), label + " partner seek")
			world.call("sample", 0.98)
			_check(not rig.visible, label + " action ends")
			world.free()
			cases += 1
	var caption := Caption.new()
	root.add_child(caption)
	caption.configure({"skin_id": "stone", "event": "capture_queen", "attacker": "N",
		"victim": "Q", "white": true}, Color.GOLD)
	caption.sample_caption(0.2)
	_check(caption.get("_piece").text == "Weißer Springer", "original caption")
	caption.sample_caption(0.55)
	_check(caption.get("_form").text == "Gestalt · Steingolem", "form caption")
	_check(caption.get("_partner").text == "Geschlagen · Schwarze Dame", "target caption")
	caption.free()
	print("ACTION-032 scenes=", cases, " failures=", failures)
	quit(1 if failures else 0)
