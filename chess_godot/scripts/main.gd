extends Control
## المتحكم الرئيسي: بيبني الواجهة، وبيدير الأدوار (إنسان / AI)، وبيشغّل الـ AI في Thread
## عشان الشاشة متهنجش وهو بيفكر.

const WHITE := ChessRules.WHITE
const BLACK := ChessRules.BLACK

var rules := ChessRules.new()
var evaluator := Evaluation.new()

var state: ChessRules.State
var states: Array = []       # كل الحالات من الأول (عشان Undo)
var moves_played: Array = [] # الحركات (أرقام)
var move_texts: Array = []   # الحركات كنص للعرض
var game_id := 0             # بيزيد مع كل لعبة جديدة عشان نتجاهل نتايج AI قديمة
var ai_busy := false
var game_over := false
var selected := -1
var threads: Array = []

# عناصر الواجهة
var board: BoardView
var bg: ColorRect
var theme_opt: OptionButton
var info_label: Label
var status_label: Label
var think_label: Label
var history_label: RichTextLabel
var undo_btn: Button


func _ready() -> void:
	GameSettings.load_settings()
	_build_ui()
	_new_game()


func _exit_tree() -> void:
	game_id += 1  # أي نتيجة AI جاية متتنفذش
	for t in threads:
		t.wait_to_finish()  # نستنى أي Thread شغال يخلص قبل ما نقفل
	threads.clear()


# ---------------------------------------------------------------
#  بناء الواجهة
# ---------------------------------------------------------------
func _build_ui() -> void:
	bg = ColorRect.new()
	bg.color = Themes.LIST[GameSettings.theme]["bg"]
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	board = BoardView.new()
	root.add_child(board)
	board.square_clicked.connect(_on_square_clicked)

	# اللوحة الجانبية (كارت بخلفية مدورة)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#2a221c")
	style.set_corner_radius_all(14)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)
	root.add_child(card)

	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 10)
	card.add_child(panel)

	var title := Label.new()
	title.text = "CHESS  ·  Minimax AI"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("#f0d9b5"))
	panel.add_child(title)

	info_label = Label.new()
	info_label.add_theme_color_override("font_color", Color("#9a8c7a"))
	panel.add_child(info_label)

	var theme_names: Array = []
	for t in Themes.LIST:
		theme_names.append(t["name"])
	theme_opt = _add_option(panel, "Theme", theme_names)
	theme_opt.select(GameSettings.theme)
	theme_opt.item_selected.connect(_on_theme_changed)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	panel.add_child(buttons)
	var new_btn := Button.new()
	new_btn.text = "New Game"
	new_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	new_btn.pressed.connect(_new_game)
	buttons.add_child(new_btn)
	undo_btn = Button.new()
	undo_btn.text = "Undo"
	undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	undo_btn.pressed.connect(_on_undo)
	buttons.add_child(undo_btn)
	var menu_btn := Button.new()
	menu_btn.text = "Menu"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_btn.pressed.connect(_on_menu)
	buttons.add_child(menu_btn)

	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	panel.add_child(status_label)

	think_label = Label.new()
	think_label.add_theme_color_override("font_color", Color("#e0b252"))
	panel.add_child(think_label)

	var hist_title := Label.new()
	hist_title.text = "Moves"
	hist_title.add_theme_color_override("font_color", Color("#c9b79c"))
	panel.add_child(hist_title)

	history_label = RichTextLabel.new()
	history_label.bbcode_enabled = true
	history_label.scroll_following = true
	history_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_label.custom_minimum_size = Vector2(0, 220)
	panel.add_child(history_label)

	_refresh_controls()


func _add_option(parent: Control, title: String, items: Array) -> OptionButton:
	var lb := Label.new()
	lb.text = title
	lb.add_theme_color_override("font_color", Color("#c9b79c"))
	parent.add_child(lb)
	var ob := OptionButton.new()
	for it in items:
		ob.add_item(str(it))
	parent.add_child(ob)
	return ob


func _refresh_controls() -> void:
	undo_btn.disabled = GameSettings.mode == 1
	var text: String = GameSettings.MODES[GameSettings.mode]
	if GameSettings.mode == 0:
		text += "  ·  you: " + ("White" if GameSettings.side == 0 else "Black")
	if GameSettings.mode != 2:
		text += "  ·  " + GameSettings.level_name()
	info_label.text = text


func _on_theme_changed(idx: int) -> void:
	GameSettings.theme = idx
	GameSettings.save_settings()
	bg.color = Themes.LIST[idx]["bg"]
	board.apply_theme(idx)


func _on_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


# ---------------------------------------------------------------
#  إدارة اللعبة
# ---------------------------------------------------------------
func _human_color() -> int:
	return WHITE if GameSettings.side == 0 else BLACK


## هل الدور على الكمبيوتر؟
func _is_ai_turn() -> bool:
	match GameSettings.mode:
		0:
			return state.turn != _human_color()
		1:
			return true
	return false


func _new_game() -> void:
	game_id += 1  # أي AI شغال من لعبة قديمة هتتتجاهل نتيجته
	ai_busy = false
	game_over = false
	selected = -1
	state = rules.initial_state()
	states = [state]
	moves_played.clear()
	move_texts.clear()
	board.flipped = GameSettings.mode == 0 and _human_color() == BLACK
	board.set_state(state)
	board.input_enabled = true
	_refresh_controls()
	_refresh_history()
	_update_status()
	_next_turn()


func _next_turn() -> void:
	var gid := game_id
	if rules.is_terminal(state):
		_finish()
		return
	if _is_ai_turn():
		if GameSettings.mode == 1:
			# AI ضد AI: وقفة صغيرة عشان تتابع
			await get_tree().create_timer(0.4).timeout
			if gid != game_id:
				return
		_start_ai()
	else:
		board.input_enabled = true
	_update_status()


func _finish() -> void:
	game_over = true
	board.input_enabled = false
	think_label.text = ""
	status_label.text = rules.describe_outcome(state)


func _update_status() -> void:
	if game_over:
		return
	var side := "White" if state.turn == WHITE else "Black"
	var text := side + " to move"
	if rules.is_check(state):
		text += "  —  CHECK!"
	status_label.text = text


# ---------------------------------------------------------------
#  إدخال الإنسان
# ---------------------------------------------------------------
func _on_square_clicked(idx: int) -> void:
	if game_over or ai_busy or board.is_busy() or _is_ai_turn():
		return
	# لو فيه قطعة مختارة والخانة دي من الحركات المتاحة: نلعب الحركة
	if selected != -1:
		for m in rules.legal_actions(state):
			if (m >> 6) == selected and (m & 63) == idx:
				_play_move(m)
				return
	# غير كده: لو دي قطعتي نختارها، وإلا نلغي الاختيار
	var piece := state.board[idx]
	if piece != 0 and (piece > 0) == (state.turn > 0):
		_select(idx)
	else:
		selected = -1
		board.clear_selection()


func _select(idx: int) -> void:
	selected = idx
	var dests: Array = []
	for m in rules.legal_actions(state):
		if (m >> 6) == idx:
			dests.append(m & 63)
	board.selected = idx
	board.targets = dests
	board.queue_redraw()


# ---------------------------------------------------------------
#  تنفيذ الحركة (للإنسان والـ AI)
# ---------------------------------------------------------------
func _move_text(move: int) -> String:
	var capture := state.board[move & 63] != 0
	return "%s%s%s" % [ChessRules.square_name(move >> 6), "x" if capture else "-", ChessRules.square_name(move & 63)]


func _play_move(move: int) -> void:
	var gid := game_id
	board.input_enabled = false
	selected = -1
	board.clear_selection()
	var text := _move_text(move)
	var new_state := rules.result(state, move)
	await board.animate_move(move, new_state)  # الأنيميشن
	if gid != game_id:
		return  # اتبدأت لعبة جديدة أثناء الأنيميشن
	state = new_state
	states.append(state)
	moves_played.append(move)
	move_texts.append(text)
	_refresh_history()
	_update_status()
	_next_turn()


# ---------------------------------------------------------------
#  الـ AI (بيشتغل في Thread)
# ---------------------------------------------------------------
func _start_ai() -> void:
	ai_busy = true
	board.input_enabled = false
	think_label.text = "AI is thinking..."
	var cfg: Dictionary = GameSettings.level_config()
	var t := Thread.new()
	threads.append(t)
	t.start(_ai_job.bind(t, game_id, state, cfg))


## بتشتغل في Thread تاني: بتحسب الحركة وترجّعها للـ Thread الرئيسي
func _ai_job(t: Thread, gid: int, st: ChessRules.State, cfg: Dictionary) -> void:
	var ai := Minimax.new(rules, evaluator.evaluate)
	var move := ai.best_move(st, cfg["depth"], cfg["seconds"], cfg["random"])
	_ai_done.call_deferred(t, gid, move)


func _ai_done(t: Thread, gid: int, move: int) -> void:
	if not threads.has(t):
		return  # اتقفل المشهد واتعمل join للـ Thread خلاص
	t.wait_to_finish()
	threads.erase(t)
	if gid != game_id:
		return  # الحركة دي من لعبة قديمة
	ai_busy = false
	think_label.text = ""
	_play_move(move)


# ---------------------------------------------------------------
#  Undo وسجل الحركات
# ---------------------------------------------------------------
func _on_undo() -> void:
	if ai_busy or board.is_busy() or states.size() <= 1 or GameSettings.mode == 1:
		return
	_pop_state()
	# ضد الكمبيوتر: نرجع لحد ما الدور يبقى عليك
	while GameSettings.mode == 0 and states.size() > 1 and state.turn != _human_color():
		_pop_state()
	game_over = false
	selected = -1
	var last := -1
	var last_to := -1
	if not moves_played.is_empty():
		last = moves_played.back() >> 6
		last_to = moves_played.back() & 63
	board.set_state(state, last, last_to)
	board.input_enabled = true
	_refresh_history()
	_update_status()
	_next_turn()


func _pop_state() -> void:
	states.pop_back()
	state = states.back()
	moves_played.pop_back()
	move_texts.pop_back()


func _refresh_history() -> void:
	var s := ""
	for i in move_texts.size():
		if i % 2 == 0:
			s += "[color=#9a8c7a]%d.[/color] %s" % [(i >> 1) + 1, move_texts[i]]
		else:
			s += "     %s\n" % move_texts[i]
	history_label.text = s
