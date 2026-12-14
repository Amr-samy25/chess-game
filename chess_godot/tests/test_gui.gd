extends SceneTree
## اختبار الواجهة من غير شاشة: بيشغّل المشهد الرئيسي ويجرّب AI vs AI وبعدين ضغطات ماوس وUndo.

var main
var phase := 0
var t := 0.0
var failures := 0

func check(cond: bool, msg: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + msg)
	if not cond:
		failures += 1

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _start_phase0() -> void:
	# المرحلة 0: AI ضد AI (سهل) لحد 6 حركات
	GameSettings.mode = 1
	GameSettings.level = 0
	main._new_game()

func _process(delta: float) -> bool:
	t += delta
	if phase == 0 and t < 0.0001 + delta and main.board != null and main.moves_played.is_empty() and not main.get_meta("started", false):
		main.set_meta("started", true)
		_start_phase0()
	match phase:
		0:
			if main.moves_played.size() >= 6:
				check(true, "AI vs AI played 6 moves: " + " ".join(main.move_texts))
				check(main.board.piece_nodes.size() > 0, "board has piece nodes (%d)" % main.board.piece_nodes.size())
				# المرحلة 1: إنسان ضد AI
				GameSettings.mode = 0
				GameSettings.side = 0
				GameSettings.level = 1  # medium
				main._new_game()
				phase = 1
				t = 0.0
		1:
			# ضغطتين ماوس: e2 ثم e4
			if t > 0.2 and main.selected == -1 and main.moves_played.size() == 0 and not main.ai_busy:
				main._on_square_clicked(52)
				check(main.selected == 52 and main.board.targets.size() == 2, "e2 selected, targets=%s" % [main.board.targets])
				main._on_square_clicked(36)
				phase = 2
				t = 0.0
		2:
			if main.moves_played.size() >= 2 and not main.ai_busy and not main.board.is_busy():
				check(true, "human e2-e4 then AI replied: " + " ".join(main.move_texts))
				check(main.state.turn == 1, "it's White's turn again")
				# حركة غلط: نضغط على خانة فاضية من غير اختيار
				main._on_square_clicked(20)
				check(main.selected == -1, "click on empty square selects nothing")
				# Undo يرجّعنا لأول اللعبة
				main._on_undo()
				check(main.moves_played.size() == 0 and main.state.ply == 0, "undo returned to the start position")
				phase = 3
				t = 0.0
		3:
			# المرحلة 3: بالأسود (اللوحة بتتقلب) والـ AI بيلعب الأول
			GameSettings.mode = 0
			GameSettings.side = 1
			main._new_game()
			check(main.board.flipped, "board flipped when playing Black")
			phase = 4
			t = 0.0
		4:
			if main.moves_played.size() >= 1 and not main.ai_busy and not main.board.is_busy():
				check(true, "AI (White) opened with " + main.move_texts[0])
				# تغيير الثيم أثناء اللعب
				main._on_theme_changed(2)
				check(main.board.color_dark == Themes.LIST[2]["dark"] and GameSettings.theme == 2, "live theme switch applied (Midnight)")
				check(main.board.piece_tex.size() == 12, "pieces still loaded after theme switch (fallback to theme_1)")
				phase = 5
				t = 0.0
		5:
			# القايمة: 4 كروت ثيم، واختيار ثيم، وتطبيق الإعدادات
			if t > 0.1:
				main.queue_free()
				var menu = load("res://scenes/menu.tscn").instantiate()
				root.add_child(menu)
				phase = 6
		6:
			var menu2 = root.get_child(root.get_child_count() - 1)
			if menu2.cards.size() == 4:
				check(true, "menu built with 4 theme cards")
				check(menu2.cards[2].button_pressed, "saved theme (Midnight) is pre-selected")
				menu2.cards[3].pressed.emit()
				check(GameSettings.theme == 3, "picking a card updates the theme")
				print("failures: ", failures)
				quit(1 if failures > 0 else 0)
	if t > 60.0:
		print("TIMEOUT in phase ", phase, " moves=", main.move_texts)
		quit(2)
	return false
