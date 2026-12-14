class_name ChessRules
extends RefCounted
## قواعد الشطرنج 8x8 (نفس نسخة بايثون): مفيش طباعة ولا رسم هنا، القواعد بس.
## الـ AI والـ GUI بيتعاملوا مع اللعبة من خلال الدوال اللي في الكلاس ده (الـ Game Interface).
##
## تمثيل اللعبة:
##   board  : PackedInt32Array فيه 64 رقم. الخانة = صف*8 + عمود. الصف 0 = الصف 8 (فوق).
##   القطعة : رقم. 0 = فاضي. الموجب = أبيض، السالب = أسود. القيمة المطلقة = نوع القطعة (PAWN..KING)
##   move   : رقم واحد = من*64 + إلى   (مثال: e2->e4 = 52*64 + 36)
##
## القواعد: شطرنج عادي من غير تبييت (castling) ومن غير en passant، والترقية دايمًا لوزير.

const SIZE := 8
const WHITE := 1
const BLACK := -1
const MAX_PLIES := 200  # ply = نص حركة. 200 يعني 100 حركة لكل لاعب وبعدها تعادل
const FILES := "abcdefgh"

# أنواع القطع
const PAWN := 1
const KNIGHT := 2
const BISHOP := 3
const ROOK := 4
const QUEEN := 5
const KING := 6

# جداول الاتجاهات: Vector2i(x = تغيير الصف, y = تغيير العمود)
const KNIGHT_STEPS := [Vector2i(-2, -1), Vector2i(-2, 1), Vector2i(-1, -2), Vector2i(-1, 2),
		Vector2i(1, -2), Vector2i(1, 2), Vector2i(2, -1), Vector2i(2, 1)]
const KING_STEPS := [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, -1),
		Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1)]
const STRAIGHT := [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]
const DIAGONAL := [Vector2i(-1, -1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(1, 1)]

# قيمة القطعة في ترتيب الحركات فقط (بالترتيب: فاضي، بيدق، حصان، فيل، قلعة، وزير، ملك)
const CAPTURE_VALUE := [0, 1, 3, 3, 5, 9, 10]

var max_player := WHITE  # الـ utility دايمًا من وجهة نظر الأبيض (لاعب MAX)


## حالة اللعبة في لحظة معينة
class State extends RefCounted:
	var board: PackedInt32Array
	var turn: int
	var ply: int
	var history: Array  # مفاتيح المراكز من آخر أكل أو حركة بيدق (لاكتشاف التكرار)
	var key: int        # مفتاح المركز الحالي (بيتحسب مرة واحدة)
	var legal = null    # cache: الحركات القانونية بتتحسب مرة واحدة لكل حالة

	func _init(b: PackedInt32Array, t: int, p: int, h: Array) -> void:
		board = b
		turn = t
		ply = p
		history = h
		key = ChessRules.pos_key(b, t)


# ============================================================
#  دوال مساعدة static (مفيش حاجة بتتغير في الكلاس)
# ============================================================

## اللوحة الابتدائية: الأسود فوق (صف 0 و1) والأبيض تحت (صف 6 و7)
static func start_board() -> PackedInt32Array:
	var b := PackedInt32Array()
	b.resize(64)
	var back := [ROOK, KNIGHT, BISHOP, QUEEN, KING, BISHOP, KNIGHT, ROOK]
	for c in 8:
		b[c] = -back[c]
		b[8 + c] = -PAWN
		b[48 + c] = PAWN
		b[56 + c] = back[c]
	return b


static func square_name(idx: int) -> String:
	return FILES[idx & 7] + str(8 - (idx >> 3))


static func on_board(r: int, c: int) -> bool:
	return r >= 0 and r < 8 and c >= 0 and c < 8


## القطعة تقدر تنزل على خانة لو فاضية أو فيها قطعة للخصم
static func can_land(target: int, color: int) -> bool:
	return target == 0 or (target > 0) != (color > 0)


## كل الحركات حسب قواعد حركة القطع بس (ممكن تسيب الملك في كش، والفلترة بعدين)
static func pseudo_moves(board: PackedInt32Array, color: int) -> Array:
	var moves: Array = []
	for idx in 64:
		var piece := board[idx]
		if piece == 0 or (piece > 0) != (color > 0):
			continue  # فاضي أو قطعة الخصم
		var r := idx >> 3
		var c := idx & 7
		match absi(piece):
			PAWN:
				_pawn_moves(board, r, c, color, moves)
			KNIGHT:
				_step_moves(board, r, c, color, KNIGHT_STEPS, moves)
			KING:
				_step_moves(board, r, c, color, KING_STEPS, moves)
			BISHOP:
				_slide_moves(board, r, c, color, DIAGONAL, moves)
			ROOK:
				_slide_moves(board, r, c, color, STRAIGHT, moves)
			QUEEN:
				_slide_moves(board, r, c, color, STRAIGHT, moves)
				_slide_moves(board, r, c, color, DIAGONAL, moves)
	return moves


## الحصان والملك: قفزة واحدة لكل اتجاه في الجدول
static func _step_moves(board: PackedInt32Array, r: int, c: int, color: int, steps: Array, moves: Array) -> void:
	for s in steps:
		var nr: int = r + s.x
		var nc: int = c + s.y
		if on_board(nr, nc) and can_land(board[nr * 8 + nc], color):
			moves.append((r * 8 + c) * 64 + nr * 8 + nc)


## القلعة والفيل والوزير: بيمشوا في اتجاه لحد ما يتصدموا بقطعة
static func _slide_moves(board: PackedInt32Array, r: int, c: int, color: int, dirs: Array, moves: Array) -> void:
	for d in dirs:
		var nr: int = r + d.x
		var nc: int = c + d.y
		while on_board(nr, nc) and can_land(board[nr * 8 + nc], color):
			moves.append((r * 8 + c) * 64 + nr * 8 + nc)
			if board[nr * 8 + nc] != 0:
				break  # أكلنا قطعة خصم: نقف هنا
			nr += d.x
			nc += d.y


## البيدق: خطوة لقدام، خطوتين من مكانه الأول، وأكل بالقُطر
static func _pawn_moves(board: PackedInt32Array, r: int, c: int, color: int, moves: Array) -> void:
	var step := -color  # الأبيض (1) بيطلع لفوق يعني رقم الصف بيقل (-1)
	var start_row := 6 if color == WHITE else 1
	var nr := r + step
	if nr < 0 or nr > 7:
		return
	var from_idx := r * 8 + c
	if board[nr * 8 + c] == 0:
		moves.append(from_idx * 64 + nr * 8 + c)
		var two := r + 2 * step
		if r == start_row and board[two * 8 + c] == 0:
			moves.append(from_idx * 64 + two * 8 + c)
	for dc in [-1, 1]:
		var nc: int = c + dc
		if nc >= 0 and nc < 8:
			var target := board[nr * 8 + nc]
			if target != 0 and (target > 0) != (color > 0):
				moves.append(from_idx * 64 + nr * 8 + nc)


## هل الخانة (r, c) متهددة من قطع اللون by_color؟
## بنقف على الخانة وننظر حواليها ونشوف فيه قطعة خصم توصلها
static func attacked(board: PackedInt32Array, r: int, c: int, by_color: int) -> bool:
	# البيدق الأبيض بيهدد القُطر اللي فوقه، يعني لازم يكون واقف تحت الخانة بقُطر
	var pr := r + by_color
	for pc in [c - 1, c + 1]:
		if on_board(pr, pc) and board[pr * 8 + pc] == by_color * PAWN:
			return true
	# الحصان والملك
	for s in KNIGHT_STEPS:
		var nr: int = r + s.x
		var nc: int = c + s.y
		if on_board(nr, nc) and board[nr * 8 + nc] == by_color * KNIGHT:
			return true
	for s in KING_STEPS:
		var nr: int = r + s.x
		var nc: int = c + s.y
		if on_board(nr, nc) and board[nr * 8 + nc] == by_color * KING:
			return true
	# القلعة/الوزير في الاتجاهات المستقيمة، والفيل/الوزير في القُطر
	if _ray_hits(board, r, c, STRAIGHT, by_color * ROOK, by_color * QUEEN):
		return true
	return _ray_hits(board, r, c, DIAGONAL, by_color * BISHOP, by_color * QUEEN)


## بنمشي في كل اتجاه لحد أول قطعة: لو هي واحدة من القطعتين المهاجمتين يبقى فيه تهديد
static func _ray_hits(board: PackedInt32Array, r: int, c: int, dirs: Array, p1: int, p2: int) -> bool:
	for d in dirs:
		var nr: int = r + d.x
		var nc: int = c + d.y
		while on_board(nr, nc):
			var piece := board[nr * 8 + nc]
			if piece != 0:
				if piece == p1 or piece == p2:
					return true
				break  # قطعة بتحجب الطريق
			nr += d.x
			nc += d.y
	return false


static func find_king(board: PackedInt32Array, color: int) -> int:
	for idx in 64:
		if board[idx] == color * KING:
			return idx
	return -1


static func in_check(board: PackedInt32Array, color: int) -> bool:
	var k := find_king(board, color)
	if k == -1:
		return false
	return attacked(board, k >> 3, k & 7, -color)


## بترجّع لوحة جديدة بعد الحركة (واللوحة القديمة مبتتغيرش، مهم جدًا للبحث)
static func make_move(board: PackedInt32Array, move: int) -> PackedInt32Array:
	var from_idx := move >> 6
	var to_idx := move & 63
	var nb := board.duplicate()
	var piece := nb[from_idx]
	if piece == PAWN and (to_idx >> 3) == 0:
		piece = QUEEN  # ترقية البيدق الأبيض
	elif piece == -PAWN and (to_idx >> 3) == 7:
		piece = -QUEEN  # ترقية البيدق الأسود
	nb[from_idx] = 0
	nb[to_idx] = piece
	return nb


## القطع الباقية مش كفاية لكش مات؟ (ملوك بس، أو ملك + حصان/فيل واحد)
static func not_enough_material(board: PackedInt32Array) -> bool:
	var count := 0
	var last := 0
	for p in board:
		var k := absi(p)
		if k != 0 and k != KING:
			count += 1
			last = k
	return count == 0 or (count == 1 and (last == KNIGHT or last == BISHOP))


## مفتاح المركز (لوحة + دور) عشان نعرف التكرار
static func pos_key(board: PackedInt32Array, turn: int) -> int:
	return (hash(board) << 1) | (1 if turn == WHITE else 0)


## هل الحركة دي قانونية؟ بنجرّبها على لوحة مؤقتة (من غير نسخ) ونرجّعها زي ما كانت
static func _is_legal(b: PackedInt32Array, move: int, color: int) -> bool:
	var from_idx := move >> 6
	var to_idx := move & 63
	var moved := b[from_idx]
	var captured := b[to_idx]
	b[to_idx] = moved
	b[from_idx] = 0
	var safe := not in_check(b, color)
	b[from_idx] = moved
	b[to_idx] = captured
	return safe


# ============================================================
#  الـ Game Interface: الـ AI مسموح له يستخدم الدوال دي بس
# ============================================================

func initial_state() -> State:
	return state_from(start_board(), WHITE)


## بيعمل حالة من لوحة ودور (بتتستخدم في البداية وفي الاختبارات)
func state_from(board: PackedInt32Array, turn: int) -> State:
	var st := State.new(board, turn, 0, [])
	st.history.append(st.key)
	return st


func player(state: State) -> int:
	return state.turn


## كل الحركات القانونية (اللي مش بتسيب ملكنا في كش)
func legal_actions(state: State) -> Array:
	if state.legal == null:
		var legal: Array = []
		var scratch := state.board.duplicate()
		for m in pseudo_moves(state.board, state.turn):
			if _is_legal(scratch, m, state.turn):
				legal.append(m)
		state.legal = legal
	return state.legal.duplicate()  # نسخة عشان اللي بيرتّب ميبوّظش الـ cache


## فيه حركة قانونية واحدة على الأقل؟ (أسرع من توليد الكل: بيقف عند أول حركة صح)
func has_legal_move(state: State) -> bool:
	if state.legal != null:
		return not state.legal.is_empty()
	var scratch := state.board.duplicate()
	for m in pseudo_moves(state.board, state.turn):
		if _is_legal(scratch, m, state.turn):
			return true
	return false


## الحالة الجديدة بعد الحركة
func result(state: State, move: int) -> State:
	var board := make_move(state.board, move)
	var from_idx := move >> 6
	var to_idx := move & 63
	# بعد حركة بيدق أو أكل مفيش مركز قديم هيتكرر، فبنصفّر السجل
	var irreversible := absi(state.board[from_idx]) == PAWN or state.board[to_idx] != 0
	var hist: Array = [] if irreversible else state.history.duplicate()
	var st := State.new(board, -state.turn, state.ply + 1, hist)
	st.history.append(st.key)
	return st


## نفس المركز (ونفس الدور) ظهر 3 مرات؟
func repeated(state: State) -> bool:
	return state.history.count(state.key) >= 3


func is_terminal(state: State) -> bool:
	if state.ply >= MAX_PLIES or not_enough_material(state.board) or repeated(state):
		return true
	return not has_legal_move(state)  # مفيش حركات = كش مات أو بات


## +1 الأبيض كسب، -1 الأسود كسب، 0 تعادل
func utility(state: State) -> int:
	if not has_legal_move(state) and is_check(state):
		return -state.turn  # اللي عليه الدور اتعمله كش مات فهو الخسران
	return 0


# ---------- دوال مساعدة للـ GUI ولترتيب الحركات ----------
func is_check(state: State) -> bool:
	return in_check(state.board, state.turn)


## أولوية الحركة: الأكل الأول (ضحية كبيرة بمهاجم صغير). بتخلي Alpha-Beta تقطع أكتر
func action_priority(state: State, move: int) -> int:
	var victim := state.board[move & 63]
	if victim == 0:
		return 0
	var attacker := state.board[move >> 6]
	return 100 + 10 * CAPTURE_VALUE[absi(victim)] - CAPTURE_VALUE[absi(attacker)]


func describe_outcome(state: State) -> String:
	if legal_actions(state).is_empty():
		if is_check(state):
			return "Checkmate! %s wins." % ("Black" if state.turn == WHITE else "White")
		return "Stalemate - draw."
	if repeated(state):
		return "Draw - the same position happened 3 times."
	if not_enough_material(state.board):
		return "Draw - not enough pieces to checkmate."
	return "Draw - %d half-moves reached." % MAX_PLIES
