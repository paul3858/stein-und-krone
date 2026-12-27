extends SceneTree
## Repeatedly build and release every film. Shared geometry may remain cached,
## but nodes and resource counts must plateau after the first complete pass.

const WORLDS := ["stone", "forest", "forge", "winter", "clockwork", "coral",
	"astral", "porcelain", "jade", "aurora"]
const EVENTS := ["castle", "promotion", "capture_rook", "capture_queen", "mate"]

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var baseline_nodes := get_node_count()
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var warm_resources := -1
	for cycle in range(3):
		for skin: String in WORLDS:
			var script := load("res://cinematics/world_%s.gd" % skin) as GDScript
			for event: String in EVENTS:
				var world: Node3D = script.new()
				root.add_child(world)
				world.call("configure", {"skin_id": skin, "event": event, "attacker": "N",
					"victim": "Q", "promotion": "B", "white": true, "intense_lights": true})
				for p: float in [0.0, 0.33, 0.61, 0.90, 0.33, 1.0]:
					world.call("sample", p)
				world.free()
				if is_instance_valid(world):
					failures += 1
					push_error("CIN-038 world not freed %s/%s" % [skin, event])
		await process_frame
		var nodes := get_node_count()
		var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
		var resources := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		print("CIN-038 lifetime cycle=", cycle, " nodes=", nodes, " orphans=", orphans,
			" resources=", resources)
		if nodes != baseline_nodes or orphans > baseline_orphans:
			failures += 1
			push_error("CIN-038 scene nodes retained after release")
		if cycle == 0:
			warm_resources = resources
		elif resources > warm_resources:
			failures += 1
			push_error("CIN-038 resources increased after the warm pass")
	print("CIN-038 lifetime failures=", failures)
	quit(1 if failures else 0)
