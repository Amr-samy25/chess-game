class_name Minimax
extends RefCounted
## Minimax مع Alpha-Beta Pruning (نفس منطق نسخة بايثون).
## الكلاس ده مبيعرفش حاجة عن الشطرنج: بيستخدم بس دوال الـ Game Interface
## (player, legal_actions, result, is_terminal, utility, action_priority) ودالة تقييم بتتبعتله.
##
##  - MAX (الأبيض) عايز أكبر قيمة، MIN (الأسود) عايز أصغر قيمة.
##  - عند عمق 0 بنقدّر الوضع بدالة التقييم.
##  - Alpha-Beta بتوقف أي فرع مش هيغيّر القرار، وترتيب الحركات (الأكل الأول) بيزوّد القطع.
##  - Iterative deepening: عمق 1 ثم 2 ثم 3... لحد الوقت ما يخلص، ونستخدم أحسن حركة من آخر عمق كمّل.

const WIN := 100000
const INF_VAL := 1000000000

var game                 # كائن اللعبة (الـ Game Interface)
var evaluate: Callable   # دالة التقييم
var deadline_ms := 0     # الوقت اللي لازم نخلص قبله (0 = من غير حد)
var nodes := 0           # عدّاد الحالات اللي زرناها
var timed_out := false   # الوقت خلص؟ (GDScript مفيهاش exceptions فبنستخدم متغير)
var rng := RandomNumberGenerator.new()


func _init(g, eval_fn: Callable) -> void:
	game = g
	evaluate = eval_fn
	rng.randomize()


## الحركات القانونية مرتبة: الأولوية الأكبر الأول (الأكل)
func ordered_moves(state) -> Array:
	var scored: Array = []
	for m in game.legal_actions(state):
		scored.append([game.action_priority(state, m), m])
	scored.sort_custom(func(a, b): return a[0] > b[0])
	var moves: Array = []
	for s in scored:
		moves.append(s[1])
	return moves


func minimax(state, depth: int, alpha: int, beta: int, is_max: bool) -> int:
	nodes += 1
	# بنسأل عن الوقت كل 200 حالة بس (عشان سؤال الوقت نفسه بطيء)
	if deadline_ms > 0 and nodes % 200 == 0 and Time.get_ticks_msec() > deadline_ms:
		timed_out = true
	if timed_out:
		return 0
	# 1) اللعبة خلصت: النتيجة × (WIN + العمق المتبقي) => الـ AI يفضّل أسرع كش مات
	if game.is_terminal(state):
		return game.utility(state) * (WIN + depth)
	# 2) آخر عمق: نقدّر الوضع
	if depth == 0:
		return evaluate.call(state)

	if is_max:
		var best := -INF_VAL
		for m in ordered_moves(state):
			var v := minimax(game.result(state, m), depth - 1, alpha, beta, false)
			if timed_out:
				return 0
			best = maxi(best, v)
			alpha = maxi(alpha, best)
			if alpha >= beta:
				break  # قطع (prune)
		return best
	var best := INF_VAL
	for m in ordered_moves(state):
		var v := minimax(game.result(state, m), depth - 1, alpha, beta, true)
		if timed_out:
			return 0
		best = mini(best, v)
		beta = mini(beta, best)
		if alpha >= beta:
			break  # قطع (prune)
	return best


## بترجّع أحسن حركة للاعب اللي عليه الدور
## max_depth: أقصى عمق | seconds: أقصى وقت تفكير (0 = من غير حد)
## random_chance: احتمال إنه يلعب حركة عشوائية (للمستوى السهل)
func best_move(state, max_depth: int, seconds: float = 0.0, random_chance: float = 0.0) -> int:
	var moves: Array = game.legal_actions(state)
	if moves.size() == 1:
		return moves[0]
	if random_chance > 0.0 and rng.randf() < random_chance:
		return moves[rng.randi_range(0, moves.size() - 1)]

	_shuffle(moves)  # نخلط الأول عشان الحركات المتساوية تتغير من لعبة للتانية
	var scored: Array = []
	for m in moves:
		scored.append([game.action_priority(state, m), m])
	scored.sort_custom(func(a, b): return a[0] > b[0])  # ترتيب ثابت (stable) فالخلط بيفضل جوه نفس الأولوية
	moves = []
	for s in scored:
		moves.append(s[1])

	var is_max: bool = game.player(state) == game.max_player
	deadline_ms = (Time.get_ticks_msec() + int(seconds * 1000.0)) if seconds > 0.0 else 0
	timed_out = false
	nodes = 0

	var best: int = moves[0]  # احتياطي لو الوقت خلص قبل ما أي عمق يكمل
	for depth in range(1, max_depth + 1):
		var best_value := -INF_VAL if is_max else INF_VAL
		var depth_best := -1
		var alpha := -INF_VAL
		var beta := INF_VAL
		for m in moves:
			var v := minimax(game.result(state, m), depth - 1, alpha, beta, not is_max)
			if timed_out:
				break
			if is_max and v > best_value:
				best_value = v
				depth_best = m
				alpha = v
			elif (not is_max) and v < best_value:
				best_value = v
				depth_best = m
				beta = v
		if timed_out or depth_best == -1:
			break  # الوقت خلص: نستخدم نتيجة آخر عمق كمّل
		best = depth_best
		moves.erase(best)
		moves.insert(0, best)  # نبدأ بأحسن حركة في العمق اللي بعده
		if absi(best_value) >= WIN:
			break  # لقينا كش مات إجباري
	return best


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
