extends SceneTree
const IDS = ["stone", "forest", "forge"]
const EVENTS = ["castle", "promotion", "capture_rook", "capture_queen", "mate"]
var fails := 0
func _initialize() -> void:
    run.call_deferred()
func run() -> void:
    for id: String in IDS:
        var sigs := {}
        for ev: String in EVENTS:
            for v in 3:
                var script = load("res://cinematics/world_%s.gd" % id)
                if script == null:
                    fails += 1
                    continue
                var w = script.new()
                root.add_child(w)
                w.configure({"skin_id":id, "event":ev, "attacker":"N", "victim":"Q", "promotion":"R", "film_variant":v, "intense_lights":true})
                w.sample(0.52)
                var initial: Array = []
                for p: Dictionary in w.room_reveal.parts:
                    var n: Node3D = p["node"]
                    initial.append(n.transform)
                    if not n.transform.is_finite():
                        fails += 1
                w.sample(0.94)
                w.sample(0.52)
                var index := 0
                for p: Dictionary in w.room_reveal.parts:
                    var n: Node3D = p["node"]
                    if not n.transform.is_equal_approx(initial[index]):
                        fails += 1
                    index += 1
                if ev == "mate":
                    sigs[v] = initial
                w.queue_free()
                await process_frame
        print("SFF ", id, " variants=", sigs.size(), " failures=", fails)
    quit(1 if fails else 0)
