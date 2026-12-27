extends SceneTree
## Prüft legale Züge und Ergebnisse anhand fester Referenzstellungen.

const Rules = preload("res://chess_rules.gd")

var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error("SCHACHREGRESSION: " + message)


func _perft(position, depth: int) -> int:
	var moves: Array = position.all_legal_moves()
	if depth == 1:
		return moves.size()
	var nodes := 0
	for move in moves:
		# Die Kopie verändert weder die Stellung noch die Wiederholungsdaten.
		nodes += _perft(position._next_position(move), depth - 1)
	return nodes


func _run() -> void:
	var start = Rules.from_fen()
	for depth in range(1, 4):
		var expected: int = [20, 400, 8902][depth - 1]
		var actual := _perft(start, depth)
		_check(actual == expected, "Perft %d erwartet %d, erhalten %d" % [depth, expected, actual])
		print("PERFT Tiefe ", depth, " = ", actual)

	var castles = Rules.from_fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	_check(castles.find_notation("e1g1") != null and castles.find_notation("e1c1") != null,
		"Beide weißen Rochaden verfügbar")
	_check(castles.play_notation("e1g1"), "Kurze Rochade spielbar")
	_check(castles.board.get(Rules.parse_address("g1")) == "K" and
		castles.board.get(Rules.parse_address("f1")) == "R" and castles.castling == "kq",
		"König, Turm und Rechte nach Rochade")
	_check(castles.play_notation("e8c8"), "Schwarze lange Rochade spielbar")
	_check(castles.board.get(Rules.parse_address("c8")) == "k" and
		castles.board.get(Rules.parse_address("d8")) == "r" and castles.castling == "",
		"Schwarze Rochade und Rechte")
	var attacked = Rules.from_fen("k4r2/8/8/8/8/8/8/R3K2R w KQ - 0 1")
	_check(attacked.find_notation("e1g1") == null and attacked.find_notation("e1c1") != null,
		"Angegriffenes Durchgangsfeld verhindert nur kurze Rochade")

	var ep = Rules.from_fen("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 2")
	var no_ep = Rules.from_fen("4k3/8/8/3pP3/8/8/8/4K3 w - - 0 2")
	_check(ep.position_key() != no_ep.position_key(), "Legales En passant zählt für Wiederholung")
	_check(ep.play_notation("e5d6"), "En passant spielbar")
	_check(ep.board.get(Rules.parse_address("d6")) == "P" and
		not ep.board.has(Rules.parse_address("d5")), "Geschlagener Bauer entfernt")
	var pinned = Rules.from_fen("k7/8/8/r4pPK/8/8/8/8 w - f6 0 2")
	var pinned_no_ep = Rules.from_fen("k7/8/8/r4pPK/8/8/8/8 w - - 0 2")
	_check(pinned.find_notation("g5f6") == null, "En passant mit freigelegtem König verboten")
	_check(pinned.position_key() == pinned_no_ep.position_key(), "Illegales En passant ändert Schlüssel nicht")

	for promotion: String in ["q", "r", "b", "n"]:
		var white = Rules.from_fen("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
		_check(white.play_notation("a7a8" + promotion), "Weiße Umwandlung " + promotion)
		_check(white.board.get(Rules.parse_address("a8")) == promotion.to_upper(), "Weiße Figur " + promotion)
		var black = Rules.from_fen("4k3/8/8/8/8/8/7p/4K3 b - - 0 1")
		_check(black.play_notation("h2h1" + promotion), "Schwarze Umwandlung " + promotion)
		_check(black.board.get(Rules.parse_address("h1")) == promotion, "Schwarze Figur " + promotion)

	var mate = Rules.from_fen()
	for move: String in ["f2f3", "e7e5", "g2g4", "d8h4"]:
		_check(mate.play_notation(move), "Mattfolge " + move)
	var result = mate.automatic_outcome()
	_check(result.reason == Rules.EndReason.MATE and result.winner == Rules.Winner.BLACK,
		"Narrenmatt mit schwarzem Sieger")
	var stalemate = Rules.from_fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1")
	_check(stalemate.automatic_outcome().reason == Rules.EndReason.STALEMATE, "Patt erkannt")

	var repeated = Rules.from_fen()
	for cycle in range(4):
		for move: String in ["g1f3", "g8f6", "f3g1", "f6g8"]:
			if cycle == 1 and move == "f6g8":
				_check(repeated.claim_outcome(repeated.find_notation(move)).reason == Rules.EndReason.THREEFOLD,
					"Dreifache Wiederholung vor dem Zug beanspruchbar")
			_check(repeated.play_notation(move), "Wiederholungszug " + move)
		if cycle == 1:
			_check(repeated.claim_outcome().reason == Rules.EndReason.THREEFOLD, "Dreifache Wiederholung")
			_check(repeated.automatic_outcome().reason == Rules.EndReason.NONE, "Dreifach noch nicht automatisch")
	_check(repeated.automatic_outcome().reason == Rules.EndReason.FIVEFOLD, "Fünffache Wiederholung automatisch")

	var fifty = Rules.from_fen("4k3/8/8/8/8/8/8/R3K3 w - - 99 50")
	_check(fifty.claim_outcome(fifty.find_notation("a1a2")).reason == Rules.EndReason.FIFTY,
		"50-Züge-Regel vor dem Zug beanspruchbar")
	var seventy_five = Rules.from_fen("4k3/8/8/8/8/8/8/R3K3 w - - 150 76")
	_check(seventy_five.automatic_outcome().reason == Rules.EndReason.SEVENTY_FIVE, "75-Züge-Regel automatisch")
	print("SCHACHREGRESSION Fehler=", failures)
	quit(1 if failures else 0)
