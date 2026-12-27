extends RefCounted

const Rules = preload("res://chess_rules.gd")
const PIECE_LETTERS := {"k": "K", "q": "D", "r": "T", "b": "L", "n": "S", "p": ""}
const PIECE_NAMES := {"k": "König", "q": "Dame", "r": "Turm", "b": "Läufer", "n": "Springer", "p": "Bauer"}
const GLYPHS := {"k": "♚", "q": "♛", "r": "♜", "b": "♝", "n": "♞", "p": "♟"}

class Entry:
	var number: int
	var piece: String
	var captured: String
	var source: Vector2i
	var target: Vector2i
	var notation: String
	var board: Dictionary[Vector2i, String]

	func _init(move: Rules.Move, moved: String, victim: String, position: Rules) -> void:
		number = position.fullmoves - int(position.white_to_move)
		piece = moved
		captured = victim
		source = move.source
		target = move.target
		board = position.board.duplicate()
		if move.rook_from != Rules.NONE:
			notation = "0–0" if move.target.x == 6 else "0–0–0"
		else:
			notation = Rules.address(source) + ("–" if captured.is_empty() else "×") + Rules.address(target)
			if not move.promotion.is_empty():
				notation += "=" + PIECE_LETTERS[move.promotion.to_lower()]
		if position.in_check(position.white_to_move):
			notation += "+" if position.has_legal_move() else "#"


static func replay(log: Array[String]) -> Array[Entry]:
	var entries: Array[Entry] = []
	var position: Rules = Rules.from_fen()
	for notation in log:
		var move := position.find_notation(notation)
		if move == null:
			break
		var piece := position.board[move.source]
		var captured: String = position.board.get(move.capture, "")
		position.play(move)
		entries.append(Entry.new(move, piece, captured, position))
	return entries
