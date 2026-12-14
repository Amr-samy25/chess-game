class_name Themes
extends RefCounted
## الثيمات (4). كل ثيم ليه فولدر في assets/themes/ فيه صور اللوحة والقطع بتاعته.
##
##   assets/themes/theme_1/board.png                    صورة اللوحة كلها (اختياري)
##   assets/themes/theme_1/light_square.png             خانة فاتحة   (اختياري، لو مفيش board.png)
##   assets/themes/theme_1/dark_square.png              خانة غامقة   (اختياري، لو مفيش board.png)
##   assets/themes/theme_1/pieces/white_king.png ...    12 قطعة (اسم اللون_اسم القطعة)
##
## لو صورة ناقصة: اللوحة بتتلوّن بألوان الثيم تحت، والقطعة بتتاخد من الثيم الأول، وإلا بتبقى حرف.
## تقدر تغيّر الأسماء والألوان هنا بس، وتضيف الصور من غير ما تلمس أي كود تاني.

const ROOT := "res://assets/themes"
const PIECE_NAMES := ["", "pawn", "knight", "bishop", "rook", "queen", "king"]

const LIST := [
	{"folder": "theme_1", "name": "Classic", "light": Color("#f0d9b5"), "dark": Color("#b58863"),
		"frame": Color("#2a1f16"), "bg": Color("#1b1613")},
	{"folder": "theme_2", "name": "Emerald", "light": Color("#e4efe0"), "dark": Color("#5b8a6b"),
		"frame": Color("#142a20"), "bg": Color("#0f1c16")},
	{"folder": "theme_3", "name": "Midnight", "light": Color("#9aa5c4"), "dark": Color("#3d4770"),
		"frame": Color("#141a33"), "bg": Color("#0d1020")},
	{"folder": "theme_4", "name": "Rose", "light": Color("#f3dfe3"), "dark": Color("#b9788a"),
		"frame": Color("#3a1f29"), "bg": Color("#24141a")},
]


static func count() -> int:
	return LIST.size()


## بيدوّر على الصورة بأي امتداد (png/webp/svg/jpg) جوه فولدر الثيم
static func find_texture(theme_idx: int, base: String) -> Texture2D:
	var folder: String = LIST[theme_idx]["folder"]
	for ext in ["png", "webp", "svg", "jpg", "jpeg"]:
		var path := "%s/%s/%s.%s" % [ROOT, folder, base, ext]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


## بيحمّل كل صور الثيم: اللوحة + القطع (والناقص بيتاخد من الثيم الأول)
static func load_theme(idx: int) -> Dictionary:
	var pieces := {}
	for color_name in ["white", "black"]:
		for i in range(1, 7):
			var key: String = "%s_%s" % [color_name, PIECE_NAMES[i]]
			var tex := find_texture(idx, "pieces/" + key)
			if tex == null and idx != 0:
				tex = find_texture(0, "pieces/" + key)  # احتياطي: قطعة الثيم الأول
			if tex != null:
				pieces[key] = tex
	return {
		"info": LIST[idx],
		"board": find_texture(idx, "board"),
		"light_tex": find_texture(idx, "light_square"),
		"dark_tex": find_texture(idx, "dark_square"),
		"pieces": pieces,
	}
