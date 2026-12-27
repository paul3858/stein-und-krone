extends "res://game.gd"
## The headless reviewer exercises the same intro code as a graphical start.

func _should_play_intro(resume: bool) -> bool:
	return not resume and not preferences.reduced_motion
