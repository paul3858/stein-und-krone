extends Resource

const Motion = preload("res://piece_motion.gd")

@export var figures: Dictionary[String, Motion] = {}


func for_piece(symbol: String) -> Motion:
	return figures[symbol.to_lower()]
