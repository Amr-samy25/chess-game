class_name Evaluation
extends RefCounted
## دالة التقييم: بتقدّر الوضع كويس لمين. الموجب = الأبيض أحسن، السالب = الأسود أحسن.
##   1) قيمة القطع : بيدق 100، حصان 300، فيل 300، قلعة 500، وزير 900
##   2) المركز     : الحصان والفيل والوزير أقوى في نص اللوحة
##   3) تقدم البيدق: كل خطوة قرّبت البيدق من الترقية بتزوّد 10 نقط

# بالترتيب: فاضي، بيدق، حصان، فيل، قلعة، وزير، ملك (الملك 0 لأنه مبيتاكلش)
const VALUES := [0, 100, 300, 300, 500, 900, 0]


func evaluate(state) -> int:
	var score := 0
	var board: PackedInt32Array = state.board
	for idx in 64:
		var piece := board[idx]
		if piece == 0:
			continue
		var kind := absi(piece)
		var r := idx >> 3
		var c := idx & 7
		var value: int = VALUES[kind]
		if kind == ChessRules.KNIGHT or kind == ChessRules.BISHOP or kind == ChessRules.QUEEN:
			# بونص المركز: الحواف 0 والنص 24
			value += 4 * (mini(r, 7 - r) + mini(c, 7 - c))
		elif kind == ChessRules.PAWN:
			# عدد الخطوات اللي البيدق اتقدمها من صفه الأول
			var steps := (6 - r) if piece > 0 else (r - 1)
			value += 10 * steps
		# قطع الأبيض بتتجمع وقطع الأسود بتتطرح
		score += value if piece > 0 else -value
	return score
