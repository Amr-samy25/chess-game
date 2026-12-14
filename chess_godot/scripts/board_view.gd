class_name BoardView
extends Control
## عرض اللوحة: بيرسم الأرض والتظليلات، وبيحط القطع (من صورك) ويحرّكها بأنيميشن.
## هو بس بيعرض وبيبعت إشارة لما تدوس على خانة. القواعد كلها في chess_rules.gd.
##
## الصور بتتحمّل من فولدر الثيم (assets/themes/theme_N/) وبتتغير لما تغيّر الثيم. شوف themes.gd.

signal square_clicked(index: int)

const SQUARE := 90                       # حجم الخانة بالبكسل
const MARGIN := 24                       # الحاشية حوالين اللوحة (للأرقام والحروف)
const BOARD_PX := SQUARE * 8
const PIECE_SIZE := 96                   # حجم صورة القطعة (32 × 3 بالظبط عشان البيكسل يطلع حاد)
const PIECE_OFFSET := (PIECE_SIZE - SQUARE) / 2
const ORIGIN := Vector2(MARGIN, MARGIN)  # مكان بداية اللوحة جوه الـ Control

const PIECE_NAMES := ["", "pawn", "knight", "bishop", "rook", "queen", "king"]
const LETTERS := ["", "P", "N", "B", "R", "Q", "K"]

const COLOR_LABEL := Color("#c9b79c")
const COLOR_LAST := Color(0.85, 0.9, 0.25, 0.38)    # آخر حركة
const COLOR_SELECT := Color(0.25, 0.65, 1.0, 0.5)   # القطعة المختارة
const COLOR_CHECK := Color(1.0, 0.15, 0.15, 0.55)   # الملك في كش
const COLOR_TARGET := Color(0.1, 0.1, 0.1, 0.35)    # الخانات المتاحة

var color_light := Color("#f0d9b5")   # ألوان الثيم الحالي (بتتغير في apply_theme)
var color_dark := Color("#b58863")
var color_frame := Color("#2a1f16")

var state: ChessRules.State
var flipped := false          # لو true اللوحة بتتقلب (لما تلعب بالأسود)
var selected := -1            # الخانة المختارة
var targets: Array = []       # الخانات اللي القطعة المختارة تقدر تروحها
var last_from := -1
var last_to := -1
var check_idx := -1           # خانة الملك لو في كش
var input_enabled := true

var board_tex: Texture2D
var light_tex: Texture2D
var dark_tex: Texture2D
var piece_tex := {}           # "white_king" -> Texture2D
var piece_nodes := {}         # رقم الخانة -> الـ node بتاع القطعة
var pieces_layer: Control
var _animating := false


func _ready() -> void:
	custom_minimum_size = Vector2(BOARD_PX + MARGIN * 2, BOARD_PX + MARGIN * 2)
	mouse_filter = Control.MOUSE_FILTER_STOP
	pieces_layer = Control.new()
	pieces_layer.position = ORIGIN
	pieces_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pieces_layer)
	apply_theme(GameSettings.theme)


## بيطبّق ثيم: بيحمّل صوره وألوانه وبيرسم اللوحة والقطع من جديد
func apply_theme(idx: int) -> void:
	var t := Themes.load_theme(idx)
	var info: Dictionary = t["info"]
	color_light = info["light"]
	color_dark = info["dark"]
	color_frame = info["frame"]
	board_tex = t["board"]
	light_tex = t["light_tex"]
	dark_tex = t["dark_tex"]
	piece_tex = t["pieces"]
	_sync_pieces()
	queue_redraw()


func is_busy() -> bool:
	return _animating


# ---------------------------------------------------------------
#  تحديث الحالة
# ---------------------------------------------------------------
func set_state(new_state: ChessRules.State, from_idx := -1, to_idx := -1) -> void:
	state = new_state
	last_from = from_idx
	last_to = to_idx
	selected = -1
	targets = []
	check_idx = -1
	if state != null and ChessRules.in_check(state.board, state.turn):
		check_idx = ChessRules.find_king(state.board, state.turn)
	_sync_pieces()
	queue_redraw()


func clear_selection() -> void:
	selected = -1
	targets = []
	queue_redraw()


## مكان الخانة على الشاشة (بيراعي قلب اللوحة)
func _square_pos(idx: int) -> Vector2:
	var r := idx >> 3
	var c := idx & 7
	if flipped:
		r = 7 - r
		c = 7 - c
	return Vector2(c * SQUARE, r * SQUARE)


## مكان صورة القطعة (متوسّطة على الخانة)
func _piece_pos(idx: int) -> Vector2:
	return _square_pos(idx) - Vector2(PIECE_OFFSET, PIECE_OFFSET)


func _sync_pieces() -> void:
	for n in piece_nodes.values():
		n.queue_free()
	piece_nodes.clear()
	if state == null:
		return
	for idx in 64:
		var piece := state.board[idx]
		if piece != 0:
			var node := _make_piece_node(piece)
			node.position = _piece_pos(idx)
			pieces_layer.add_child(node)
			piece_nodes[idx] = node


## بيعمل node للقطعة: صورتك لو موجودة، وإلا حرف ملون
func _make_piece_node(piece: int) -> Control:
	var color_name := "white" if piece > 0 else "black"
	var kind := absi(piece)
	var key: String = "%s_%s" % [color_name, PIECE_NAMES[kind]]
	var node: Control
	if piece_tex.has(key):
		var tr := TextureRect.new()
		tr.texture = piece_tex[key]
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # بيكسل آرت: من غير تنعيم
		node = tr
	else:
		var lb := Label.new()
		lb.text = LETTERS[kind]
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lb.add_theme_font_size_override("font_size", 58)
		lb.add_theme_color_override("font_color", Color.WHITE if piece > 0 else Color("#1a1a1a"))
		lb.add_theme_color_override("font_outline_color", Color("#1a1a1a") if piece > 0 else Color.WHITE)
		lb.add_theme_constant_override("outline_size", 8)
		node = lb
	node.size = Vector2(PIECE_SIZE, PIECE_SIZE)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## بيحرّك القطعة بأنيميشن (والقطعة المأكولة بتختفي)، وبعدين بيحدّث الحالة
func animate_move(move: int, new_state: ChessRules.State) -> void:
	var from_idx := move >> 6
	var to_idx := move & 63
	var mover = piece_nodes.get(from_idx)
	var victim = piece_nodes.get(to_idx)
	if mover == null:
		set_state(new_state, from_idx, to_idx)
		return
	_animating = true
	mover.z_index = 10
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mover, "position", _piece_pos(to_idx), 0.22) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if victim != null:
		tw.tween_property(victim, "modulate:a", 0.0, 0.22)
	await tw.finished
	_animating = false
	set_state(new_state, from_idx, to_idx)


# ---------------------------------------------------------------
#  الرسم
# ---------------------------------------------------------------
func _cell_rect(idx: int) -> Rect2:
	return Rect2(_square_pos(idx) + ORIGIN, Vector2(SQUARE, SQUARE))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), color_frame)  # الإطار
	# الأرض: صورة اللوحة، أو صور الخانات، أو ألوان
	if board_tex != null:
		draw_texture_rect(board_tex, Rect2(ORIGIN, Vector2(BOARD_PX, BOARD_PX)), false)
	else:
		for idx in 64:
			var light := ((idx >> 3) + (idx & 7)) % 2 == 0
			var tex: Texture2D = light_tex if light else dark_tex
			if tex != null:
				draw_texture_rect(tex, _cell_rect(idx), false)
			else:
				draw_rect(_cell_rect(idx), color_light if light else color_dark)

	# التظليلات (تحت القطع لأن القطع children)
	if last_from != -1:
		draw_rect(_cell_rect(last_from), COLOR_LAST)
		draw_rect(_cell_rect(last_to), COLOR_LAST)
	if check_idx != -1:
		draw_rect(_cell_rect(check_idx), COLOR_CHECK)
	if selected != -1:
		draw_rect(_cell_rect(selected), COLOR_SELECT)
	for t in targets:
		var center: Vector2 = _cell_rect(t).get_center()
		if state != null and state.board[t] != 0:
			draw_arc(center, SQUARE * 0.44, 0.0, TAU, 48, COLOR_TARGET, 6.0, true)  # حلقة = أكل
		else:
			draw_circle(center, SQUARE * 0.14, COLOR_TARGET)  # نقطة = حركة عادية

	# أسماء الأعمدة والصفوف
	var font := ThemeDB.fallback_font
	for d in 8:
		var file_idx: int = (7 - d) if flipped else d
		var rank_num: int = (d + 1) if flipped else (8 - d)
		draw_string(font, Vector2(ORIGIN.x + d * SQUARE + SQUARE * 0.5 - 5, ORIGIN.y + BOARD_PX + 18),
			ChessRules.FILES[file_idx], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLOR_LABEL)
		draw_string(font, Vector2(8, ORIGIN.y + d * SQUARE + SQUARE * 0.5 + 6),
			str(rank_num), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COLOR_LABEL)


# ---------------------------------------------------------------
#  الإدخال بالماوس
# ---------------------------------------------------------------
func _gui_input(event: InputEvent) -> void:
	if not input_enabled or _animating:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position - ORIGIN
		if p.x < 0 or p.y < 0 or p.x >= BOARD_PX or p.y >= BOARD_PX:
			return
		var c := int(p.x / SQUARE)
		var r := int(p.y / SQUARE)
		if flipped:
			r = 7 - r
			c = 7 - c
		square_clicked.emit(r * 8 + c)
