class_name ThemePreview
extends Control
## معاينة صغيرة للثيم في القايمة: جزء من اللوحة + كام قطعة من صور الثيم.

var data: Dictionary = {}

# القطع اللي بتظهر في المعاينة: [اسم القطعة، العمود، الصف]  (4 أعمدة × صفين)
const SAMPLE := [["black_rook", 0, 0], ["black_king", 1, 0], ["black_knight", 3, 0],
		["white_pawn", 1, 1], ["white_queen", 2, 1], ["white_bishop", 3, 1]]


func setup(idx: int) -> void:
	data = Themes.load_theme(idx)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _draw() -> void:
	if data.is_empty():
		return
	var info: Dictionary = data["info"]
	var sq := size.x / 4.0
	var board_tex: Texture2D = data["board"]
	if board_tex != null:
		# أول 4 أعمدة وأول صفين من صورة اللوحة (ربع العرض × ربع الارتفاع)
		var tw := board_tex.get_width()
		var th := board_tex.get_height()
		draw_texture_rect_region(board_tex, Rect2(0, 0, size.x, sq * 2),
			Rect2(0, 0, tw * 0.5, th * 0.25))
	else:
		for r in 2:
			for c in 4:
				var light := (r + c) % 2 == 0
				var tex: Texture2D = data["light_tex"] if light else data["dark_tex"]
				var rect := Rect2(c * sq, r * sq, sq, sq)
				if tex != null:
					draw_texture_rect(tex, rect, false)
				else:
					draw_rect(rect, info["light"] if light else info["dark"])
	for s in SAMPLE:
		var tex: Texture2D = data["pieces"].get(s[0])
		if tex != null:
			draw_texture_rect(tex, Rect2(s[1] * sq, s[2] * sq, sq, sq), false)
