extends SceneTree
## A second promotion outcome waits for the first room and is cancellable.

const Preparation := preload("res://cinematics/film_preparation.gd")
var failures := 0

class WebFallback extends "res://cinematics/film_preparation.gd":
	func _can_load_in_background() -> bool:
		return false

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error("FIX-037 " + label)

func _run() -> void:
	var primary := Preparation.new()
	var alternative := WebFallback.new()
	root.add_child(primary)
	root.add_child(alternative)
	var size := Vector2i(1280, 800)
	var first := {"skin_id": "stone", "event": "promotion", "attacker": "P", "promotion": "Q"}
	var second := {"skin_id": "stone", "event": "mate", "attacker": "P", "victim": "K",
		"promotion": "N", "mate_promotion": true}
	var first_key: String = primary.request(first, size, 0, 0)
	var second_key: String = alternative.request(second, size, 0, 0, primary)
	for i in range(5):
		await process_frame
	check(alternative._building == null and alternative._cached.is_empty(), "alternative waits")
	# A quick choice cancels the unchosen work and immediately unlocks the choice.
	primary.cancel()
	var deadline := Time.get_ticks_msec() + 20000
	while not alternative.has_ready(second_key) and Time.get_ticks_msec() < deadline:
		await process_frame
	check(alternative.has_ready(second_key), "chosen alternative finishes with web fallback")
	check(not primary.has_ready(first_key), "unchosen room stays cancelled")
	var pack := alternative.take(second_key, second)
	check(not pack.is_empty() and pack.world.event == "mate" and pack.world.promotion == "N", "correct outcome transferred")
	if not pack.is_empty():
		pack.viewport.queue_free()
	# Cancelling a waiting alternative must never build it later.
	primary.request(first, size, 0, 0)
	alternative.request(second, size, 0, 0, primary)
	alternative.cancel()
	primary.cancel()
	for i in range(5):
		await process_frame
	check(alternative._building == null and alternative._cached.is_empty(), "cancelled alternative stays cancelled")
	primary.queue_free()
	alternative.queue_free()
	await process_frame
	await create_timer(0.6).timeout
	print("FIX-037 preparation failures=", failures)
	quit(1 if failures else 0)
