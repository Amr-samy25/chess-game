extends SceneTree
## اختبارات القواعد والـ AI. شغّلها بـ:
##   godot --headless --path . --script res://tests/run_tests.gd

var rules := ChessRules.new()
var evaluator := Evaluation.new()  # لازم نحتفظ بيه عشان الـ Callable ميتمسحش

func perft(state, depth: int) -> int:
	if depth == 0:
		return 1
	var n := 0
	for m in rules.legal_actions(state):
		n += perft(rules.result(state, m), depth - 1)
	return n

func make_state(rows: Array, turn: int) -> ChessRules.State:
	# rows: 8 نصوص فيها حروف زي بايثون (حرف كبير = أبيض)
	var b := PackedInt32Array()
	b.resize(64)
	var codes := {"p": 1, "n": 2, "b": 3, "r": 4, "q": 5, "k": 6}
	for r in 8:
		for c in 8:
			var ch: String = rows[r][c]
			if ch != ".":
				var v: int = codes[ch.to_lower()]
				b[r * 8 + c] = v if ch == ch.to_upper() else -v
	return rules.state_from(b, turn)

func _init() -> void:
	var ok := true
	var s := rules.initial_state()
	var expected := [20, 400, 8902, 197281]
	for d in [1, 2, 3]:
		var t := Time.get_ticks_msec()
		var n := perft(s, d)
		print("perft ", d, " = ", n, " (expected ", expected[d - 1], ") ", Time.get_ticks_msec() - t, "ms")
		ok = ok and n == expected[d - 1]

	# كش مات في حركة (Ra8#)
	var mate := make_state(["......k.", ".....ppp", "........", "........", "........", "........", "......PP", "R.....K."], ChessRules.WHITE)
	var ai := Minimax.new(rules, evaluator.evaluate)
	var mv := ai.best_move(mate, 3, 3.0)
	var after := rules.result(mate, mv)
	var mate_ok := rules.is_terminal(after) and rules.utility(after) == 1
	print("mate in 1: ", ChessRules.square_name(mv >> 6), ChessRules.square_name(mv & 63), " checkmate=", mate_ok, " | ", rules.describe_outcome(after))
	ok = ok and mate_ok

	# تكرار 3 مرات = تعادل
	var rep := make_state(["r...k...", "........", "........", "........", "........", "........", "........", "R...K..."], ChessRules.WHITE)
	var seq := [[56, 48], [0, 8], [48, 56], [8, 0]]
	var st := rep
	var terminal_at := -1
	for i in 12:
		var pair: Array = seq[i % 4]
		var m: int = pair[0] * 64 + pair[1]
		assert(m in rules.legal_actions(st))
		st = rules.result(st, m)
		if rules.is_terminal(st):
			terminal_at = i + 1
			break
	print("repetition ends after ", terminal_at, " plies: ", rules.describe_outcome(st) if terminal_at != -1 else "NOT DETECTED")
	ok = ok and terminal_at == 8

	# بات (stalemate)
	var stale := make_state(["k.......", "..Q.....", "........", "........", "........", "........", "........", "K......."], ChessRules.BLACK)
	print("stalemate: ", rules.is_terminal(stale), " | ", rules.describe_outcome(stale))
	ok = ok and rules.is_terminal(stale) and rules.utility(stale) == 0

	# سرعة كل مستوى من أول اللعبة
	for lvl in {"easy": [1, 0.0, 0.3], "medium": [3, 1.0, 0.0], "hard": [6, 1.0, 0.0]}.keys():
		var cfg: Array = {"easy": [1, 0.0, 0.3], "medium": [3, 1.0, 0.0], "hard": [6, 1.0, 0.0]}[lvl]
		var t := Time.get_ticks_msec()
		var a2 := Minimax.new(rules, evaluator.evaluate)
		var m2 := a2.best_move(s, cfg[0], cfg[1], cfg[2])
		print(lvl, " opening move ", ChessRules.square_name(m2 >> 6), ChessRules.square_name(m2 & 63), " in ", Time.get_ticks_msec() - t, "ms, nodes=", a2.nodes)

	print("ALL OK" if ok else "SOME TESTS FAILED")
	quit(0 if ok else 1)
