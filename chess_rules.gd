extends RefCounted

const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const NONE := Vector2i(-1, -1)
const KNIGHTS := [Vector2i(1, 2), Vector2i(2, 1), Vector2i(2, -1), Vector2i(1, -2),
	Vector2i(-1, -2), Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, 2)]
const DIAGONALS := [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
const STRAIGHTS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const MATE_MAX_PIECES := 8
const MATE_MAX_DEPTH := 4
const MATE_MAX_NODES := 64

enum MatePossibility { UNKNOWN, POSSIBLE, IMPOSSIBLE }
enum Winner { NONE, WHITE, BLACK }
enum EndReason { NONE, MATE, STALEMATE, NO_MATERIAL, DEAD_POSITION, FIVEFOLD, SEVENTY_FIVE,
	THREEFOLD, FIFTY, AGREEMENT, RESIGNATION }


class Result:
	var reason: EndReason
	var winner: Winner

	func _init(cause: EndReason, winning_side := Winner.NONE) -> void:
		reason = cause
		winner = winning_side

	func label() -> String:
		match reason:
			EndReason.MATE:
				return "Schachmatt · %s gewinnt" % ("Weiß" if winner == Winner.WHITE else "Schwarz")
			EndReason.RESIGNATION:
				return "Weiß gewinnt · Schwarz gibt auf" if winner == Winner.WHITE else "Schwarz gewinnt · Weiß gibt auf"
			EndReason.STALEMATE: return "Remis · Patt"
			EndReason.NO_MATERIAL: return "Remis · kein Mattmaterial"
			EndReason.DEAD_POSITION: return "Remis · tote Stellung"
			EndReason.FIVEFOLD: return "Remis · fünffache Stellungswiederholung"
			EndReason.SEVENTY_FIVE: return "Remis · 75-Züge-Regel"
			EndReason.THREEFOLD: return "Remis · dreifache Stellungswiederholung"
			EndReason.FIFTY: return "Remis · 50-Züge-Regel"
			EndReason.AGREEMENT: return "Remis · vereinbart"
			_: return ""


class Move:
	var source: Vector2i
	var target: Vector2i
	var capture := NONE
	var rook_from := NONE
	var rook_to := NONE
	var promotion := ""

	func _init(from: Vector2i, to: Vector2i) -> void:
		source = from
		target = to

	func notation() -> String:
		return "%s%d%s%d%s" % ["abcdefgh"[source.x], source.y + 1,
			"abcdefgh"[target.x], target.y + 1, promotion]


var board: Dictionary[Vector2i, String] = {}
var white_to_move := true
var castling := ""
var en_passant := NONE
var halfmoves := 0
var fullmoves := 1
var repetitions: Dictionary[String, int] = {}
var move_log: Array[String] = []


static func from_fen(fen: String = START) -> RefCounted:
	var position := new()
	var fields := fen.split(" ")
	var ranks := fields[0].split("/")
	for row in range(8):
		var file := 0
		for symbol: String in ranks[row]:
			if symbol.is_valid_int():
				file += int(symbol)
			else:
				position.board[Vector2i(file, 7 - row)] = symbol
				file += 1
	if fields.size() >= 4:
		position.white_to_move = fields[1] == "w"
		position.castling = fields[2].replace("-", "")
		position.en_passant = parse_address(fields[3])
	if fields.size() >= 6:
		position.halfmoves = int(fields[4])
		position.fullmoves = int(fields[5])
	position.repetitions[position.position_key()] = 1
	return position


static func parse_address(value: String) -> Vector2i:
	if value.length() != 2:
		return NONE
	var square := Vector2i("abcdefgh".find(value[0]), "12345678".find(value[1]))
	return square if inside(square) else NONE


static func address(square: Vector2i) -> String:
	return "abcdefgh"[square.x] + str(square.y + 1) if inside(square) else "-"


static func inside(square: Vector2i) -> bool:
	return square.x >= 0 and square.x < 8 and square.y >= 0 and square.y < 8


static func white(symbol: String) -> bool:
	return symbol == symbol.to_upper()


func king_square(side: bool) -> Vector2i:
	var square: Variant = board.find_key("K" if side else "k")
	return square if square != null else NONE


func in_check(side: bool) -> bool:
	return _attacked(king_square(side), not side)


func checking_pieces(side: bool) -> Array[Vector2i]:
	var attackers: Array[Vector2i] = []
	_attacked(king_square(side), not side, attackers)
	return attackers


func legal_moves_at(square: Vector2i) -> Array[Move]:
	var symbol: String = board.get(square, "")
	var legal: Array[Move] = []
	if symbol.is_empty() or white(symbol) != white_to_move:
		return legal
	for move in _candidate_moves(square, symbol):
		if not _next_position(move).in_check(white_to_move):
			legal.append(move)
	return legal


func all_legal_moves() -> Array[Move]:
	var legal: Array[Move] = []
	for square in board:
		legal.append_array(legal_moves_at(square))
	return legal


func play_notation(notation: String) -> bool:
	var move := find_notation(notation)
	if move == null:
		return false
	play(move)
	return true


func find_notation(notation: String) -> Move:
	if notation.length() < 4 or notation.length() > 5:
		return null
	for move in legal_moves_at(parse_address(notation.substr(0, 2))):
		if move.notation() == notation:
			return move
	return null


func play(move: Move) -> void:
	_apply(move)
	move_log.append(move.notation())
	var key := position_key()
	repetitions[key] = repetitions.get(key, 0) + 1


func position_key() -> String:
	var key := ""
	for rank in range(8):
		for file in range(8):
			key += board.get(Vector2i(file, rank), ".")
	return key + ("w" if white_to_move else "b") + castling + address(_legal_en_passant())


func automatic_result() -> String:
	return automatic_outcome().label()


func automatic_outcome() -> Result:
	var winner := Winner.WHITE if not white_to_move else Winner.BLACK
	var reason := _base_end_reason(has_legal_move())
	if reason == EndReason.NONE and board.size() <= MATE_MAX_PIECES:
		if mate_possibility(true) == MatePossibility.IMPOSSIBLE and mate_possibility(false) == MatePossibility.IMPOSSIBLE:
			reason = EndReason.DEAD_POSITION
	return Result.new(reason, winner if reason == EndReason.MATE else Winner.NONE)


func resignation_outcome() -> Result:
	var opponent := not white_to_move
	if mate_possibility(opponent) == MatePossibility.IMPOSSIBLE:
		return Result.new(EndReason.NO_MATERIAL)
	return Result.new(EndReason.RESIGNATION, Winner.WHITE if opponent else Winner.BLACK)


func _base_end_reason(has_move: bool) -> EndReason:
	if not has_move:
		return EndReason.MATE if in_check(white_to_move) else EndReason.STALEMATE
	if _dead_material():
		return EndReason.NO_MATERIAL
	if _locked_pawn_position():
		return EndReason.DEAD_POSITION
	if repetitions.size() > 0 and repetitions.get(position_key(), 0) >= 5:
		return EndReason.FIVEFOLD
	if halfmoves >= 150:
		return EndReason.SEVENTY_FIVE
	return EndReason.NONE


func mate_possibility(side: bool) -> MatePossibility:
	if not _has_mating_piece(side):
		return MatePossibility.IMPOSSIBLE
	if board.size() > MATE_MAX_PIECES:
		return MatePossibility.UNKNOWN
	# All branches share one budget. An unfinished branch can never prove a draw.
	return _search_mate(side, MATE_MAX_DEPTH, [MATE_MAX_NODES], {})


func _has_mating_piece(side: bool) -> bool:
	for symbol: String in board.values():
		if symbol.to_lower() != "k" and white(symbol) == side:
			return true
	return false


func _search_mate(side: bool, depth: int, budget: Array[int], path: Dictionary) -> MatePossibility:
	if budget[0] == 0:
		return MatePossibility.UNKNOWN
	budget[0] -= 1
	if not _has_mating_piece(side):
		return MatePossibility.IMPOSSIBLE
	var moves := all_legal_moves()
	var terminal := _base_end_reason(not moves.is_empty())
	# A future automatic draw ends that line. It does not prove a dead
	# position before the repetition or move-count threshold is reached.
	if terminal == EndReason.FIVEFOLD or terminal == EndReason.SEVENTY_FIVE:
		return MatePossibility.UNKNOWN
	if terminal != EndReason.NONE:
		return MatePossibility.POSSIBLE if terminal == EndReason.MATE and side != white_to_move else MatePossibility.IMPOSSIBLE
	var key := position_key()
	if depth == 0 or path.has(key):
		return MatePossibility.UNKNOWN
	# Check all immediate mating moves at the root before deeper branches use the budget.
	if depth == MATE_MAX_DEPTH and side == white_to_move and moves.size() > 1:
		for move in moves:
			if budget[0] == 0:
				return MatePossibility.UNKNOWN
			budget[0] -= 1
			var reply := _next_position(move)
			if reply.in_check(not side) and not reply.has_legal_move():
				return MatePossibility.POSSIBLE
	path[key] = true
	var answer := MatePossibility.IMPOSSIBLE
	for move in moves:
		if budget[0] == 0:
			answer = MatePossibility.UNKNOWN
			break
		var child: RefCounted = _next_position(move)
		child.repetitions = repetitions.duplicate()
		var child_key: String = child.position_key()
		child.repetitions[child_key] = child.repetitions.get(child_key, 0) + 1
		var branch: MatePossibility = child._search_mate(side, depth - 1, budget, path)
		if branch == MatePossibility.POSSIBLE:
			answer = branch
			break
		if branch == MatePossibility.UNKNOWN:
			answer = branch
	path.erase(key)
	return answer


func has_legal_move() -> bool:
	for square in board:
		if not legal_moves_at(square).is_empty():
			return true
	return false


func claim_reason() -> String:
	return claim_outcome().label()


func claim_after(move: Move) -> String:
	return claim_outcome(move).label()


func claim_outcome(move: Move = null) -> Result:
	var position: RefCounted = self if move == null else _next_position(move)
	if position.halfmoves >= 100:
		return Result.new(EndReason.FIFTY)
	if repetitions.get(position.position_key(), 0) + int(move != null) >= 3:
		return Result.new(EndReason.THREEFOLD)
	return Result.new(EndReason.NONE)


func _next_position(move: Move) -> RefCounted:
	var position := new()
	position.board = board.duplicate()
	position.white_to_move = white_to_move
	position.castling = castling
	position.en_passant = en_passant
	position.halfmoves = halfmoves
	position.fullmoves = fullmoves
	position._apply(move)
	return position


func _apply(move: Move) -> void:
	var symbol := board[move.source]
	halfmoves = 0 if symbol.to_lower() == "p" or move.capture != NONE else halfmoves + 1
	if move.capture != NONE:
		board.erase(move.capture)
	board.erase(move.source)
	board[move.target] = symbol if move.promotion.is_empty() else (
		move.promotion.to_upper() if white_to_move else move.promotion)
	if move.rook_from != NONE:
		board[move.rook_to] = board[move.rook_from]
		board.erase(move.rook_from)
	if symbol.to_lower() == "k":
		castling = castling.replace("K" if white_to_move else "k", "").replace("Q" if white_to_move else "q", "")
	_remove_rook_right(move.source)
	_remove_rook_right(move.capture)
	en_passant = NONE
	if symbol.to_lower() == "p" and absi(move.target.y - move.source.y) == 2:
		en_passant = Vector2i(move.source.x, (move.source.y + move.target.y) >> 1)
	if not white_to_move:
		fullmoves += 1
	white_to_move = not white_to_move


func _remove_rook_right(square: Vector2i) -> void:
	if square == Vector2i(0, 0):
		castling = castling.replace("Q", "")
	elif square == Vector2i(7, 0):
		castling = castling.replace("K", "")
	elif square == Vector2i(0, 7):
		castling = castling.replace("q", "")
	elif square == Vector2i(7, 7):
		castling = castling.replace("k", "")


func _candidate_moves(square: Vector2i, symbol: String) -> Array[Move]:
	var moves: Array[Move] = []
	match symbol.to_lower():
		"p":
			_pawn_moves(moves, square)
		"n":
			_steps(moves, square, KNIGHTS, 1)
		"b":
			_steps(moves, square, DIAGONALS, 7)
		"r":
			_steps(moves, square, STRAIGHTS, 7)
		"q":
			_steps(moves, square, DIAGONALS + STRAIGHTS, 7)
		"k":
			_steps(moves, square, DIAGONALS + STRAIGHTS, 1)
			_castles(moves, square)
	return moves


func _steps(moves: Array[Move], square: Vector2i, directions: Array, reach: int) -> void:
	for direction: Vector2i in directions:
		for step in range(1, reach + 1):
			var target := square + direction * step
			if not inside(target):
				break
			var occupant: String = board.get(target, "")
			if occupant.is_empty():
				moves.append(Move.new(square, target))
				continue
			if white(occupant) != white_to_move and occupant.to_lower() != "k":
				var capture := Move.new(square, target)
				capture.capture = target
				moves.append(capture)
			break


func _pawn_moves(moves: Array[Move], square: Vector2i) -> void:
	var forward := 1 if white_to_move else -1
	var ahead := square + Vector2i(0, forward)
	if inside(ahead) and not board.has(ahead):
		_add_pawn_move(moves, square, ahead)
		var leap := ahead + Vector2i(0, forward)
		if square.y == (1 if white_to_move else 6) and not board.has(leap):
			moves.append(Move.new(square, leap))
	for side in [-1, 1]:
		var target := ahead + Vector2i(side, 0)
		var occupant: String = board.get(target, "")
		if not occupant.is_empty() and white(occupant) != white_to_move and occupant.to_lower() != "k":
			_add_pawn_move(moves, square, target, target)
		elif target == en_passant and inside(target):
			var behind := target - Vector2i(0, forward)
			if board.get(behind, "") == ("p" if white_to_move else "P"):
				_add_pawn_move(moves, square, target, behind)


func _add_pawn_move(moves: Array[Move], source: Vector2i, target: Vector2i, capture: Vector2i = NONE) -> void:
	var variants := ["q", "r", "b", "n"] if target.y == 0 or target.y == 7 else [""]
	for promotion: String in variants:
		var move := Move.new(source, target)
		move.capture = capture
		move.promotion = promotion
		moves.append(move)


func _castles(moves: Array[Move], square: Vector2i) -> void:
	var rank := 0 if white_to_move else 7
	if square != Vector2i(4, rank) or in_check(white_to_move):
		return
	var rook := "R" if white_to_move else "r"
	for direction: int in [-1, 1]:
		var right := ("K" if direction == 1 else "Q") if white_to_move else ("k" if direction == 1 else "q")
		var rook_file := 7 if direction == 1 else 0
		if not castling.contains(right) or board.get(Vector2i(rook_file, rank), "") != rook:
			continue
		var clear := true
		for file in range(4 + direction, rook_file, direction):
			if board.has(Vector2i(file, rank)):
				clear = false
				break
		var transit := Vector2i(4 + direction, rank)
		if clear and not _next_position(Move.new(square, transit)).in_check(white_to_move):
			var move := Move.new(square, Vector2i(4 + 2 * direction, rank))
			move.rook_from = Vector2i(rook_file, rank)
			move.rook_to = transit
			moves.append(move)


func _attacked(square: Vector2i, by_white: bool, attackers: Variant = null) -> bool:
	var pawn := "P" if by_white else "p"
	var knight := "N" if by_white else "n"
	var king := "K" if by_white else "k"
	for offset in [-1, 1]:
		var point := square + Vector2i(offset, -1 if by_white else 1)
		if board.get(point, "") == pawn:
			if attackers == null:
				return true
			attackers.append(point)
	for direction: Vector2i in KNIGHTS:
		var point := square + direction
		if board.get(point, "") == knight:
			if attackers == null:
				return true
			attackers.append(point)
	for direction: Vector2i in DIAGONALS + STRAIGHTS:
		for distance in range(1, 8):
			var point := square + direction * distance
			if not inside(point):
				break
			var symbol: String = board.get(point, "")
			if symbol.is_empty():
				continue
			if white(symbol) == by_white:
				var slider := "b" if direction.x != 0 and direction.y != 0 else "r"
				if symbol.to_lower() in ["q", slider] or (distance == 1 and symbol == king):
					if attackers == null:
						return true
					attackers.append(point)
			break
	return attackers != null and not attackers.is_empty()


func _legal_en_passant() -> Vector2i:
	if en_passant == NONE:
		return NONE
	var pawn := "P" if white_to_move else "p"
	for offset in [-1, 1]:
		var source := en_passant + Vector2i(offset, -1 if white_to_move else 1)
		if board.get(source, "") == pawn:
			for move in legal_moves_at(source):
				if move.target == en_passant:
					return en_passant
	return NONE


func _dead_material() -> bool:
	var minor_count := 0
	var bishop_color := -1
	var same_bishops := true
	for square in board:
		match board[square].to_lower():
			"p", "r", "q":
				return false
			"n":
				minor_count += 1
				same_bishops = false
			"b":
				minor_count += 1
				var color := (square.x + square.y) % 2
				same_bishops = same_bishops and (bishop_color == -1 or bishop_color == color)
				bishop_color = color
	return minor_count <= 1 or same_bishops


func _locked_pawn_position() -> bool:
	for square in board:
		var symbol := board[square]
		if symbol.to_lower() == "k":
			continue
		if symbol.to_lower() != "p":
			return false
		var forward := Vector2i(0, 1 if white(symbol) else -1)
		var blocking_piece: String = board.get(square + forward, "")
		if blocking_piece.to_lower() != "p":
			return false
		var enemy_pawn := "p" if white(symbol) else "P"
		for offset in [-1, 1]:
			if board.get(square + forward + Vector2i(offset, 0), "") == enemy_pawn:
				return false
	if in_check(true) or in_check(false) or _legal_en_passant() != NONE:
		return false
	# All pawns are fixed until a king captures one. Ignore the other king
	# when searching for a possible first capture so this test stays conservative.
	return not _king_reaches_pawn(true) and not _king_reaches_pawn(false)


func _king_reaches_pawn(side: bool) -> bool:
	var origin := king_square(side)
	var reachable: Array[Vector2i] = [origin]
	var visited := {origin: true}
	var friendly_pawn := "P" if side else "p"
	var enemy_pawn := "p" if side else "P"
	var pawn_attack_rank := 1 if side else -1
	while not reachable.is_empty():
		var square: Vector2i = reachable.pop_back()
		for direction: Vector2i in STRAIGHTS + DIAGONALS:
			var target := square + direction
			if not inside(target) or visited.has(target):
				continue
			visited[target] = true
			var occupant: String = board.get(target, "")
			if occupant == friendly_pawn:
				continue
			if board.get(target + Vector2i(-1, pawn_attack_rank), "") == enemy_pawn:
				continue
			if board.get(target + Vector2i(1, pawn_attack_rank), "") == enemy_pawn:
				continue
			if occupant == enemy_pawn:
				return true
			reachable.append(target)
	return false
