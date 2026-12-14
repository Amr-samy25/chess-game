extends Control
## القايمة الرئيسية: اختيار الثيم (4 كروت بمعاينة) + الوضع + الصعوبة + زر Play.

var bg: ColorRect
var theme_group := ButtonGroup.new()
var cards: Array = []
var mode_opt: OptionButton
var side_opt: OptionButton
var level_opt: OptionButton


func _ready() -> void:
	GameSettings.load_settings()
	_build_ui()
	_refresh_controls()


func _build_ui() -> void:
	bg = ColorRect.new()
	bg.color = Themes.LIST[GameSettings.theme]["bg"]
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	add_child(margin)

	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 24)
	margin.add_child(page)

	# ---- العنوان ----
	var title := Label.new()
	title.text = "CHESS"
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color("#f0d9b5"))
	page.add_child(title)
	var sub := Label.new()
	sub.text = "Minimax AI  ·  8×8"
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color("#9a8c7a"))
	page.add_child(sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(row)

	# ---- الثيمات (شبكة 2×2) ----
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	left.add_child(_section_label("Theme"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 16)
	left.add_child(grid)
	for i in Themes.count():
		var card := _make_card(i)
		grid.add_child(card)
		cards.append(card)

	# ---- الخيارات + Play ----
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size = Vector2(300, 0)
	row.add_child(right)
	right.add_child(_section_label("Game"))
	mode_opt = _add_option(right, "Mode", GameSettings.MODES, GameSettings.mode)
	side_opt = _add_option(right, "You play as", ["White", "Black"], GameSettings.side)
	level_opt = _add_option(right, "AI difficulty", GameSettings.LEVELS.keys(), GameSettings.level)
	mode_opt.item_selected.connect(func(_i): _refresh_controls())

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 14)
	right.add_child(spacer)

	var play := Button.new()
	play.text = "PLAY"
	play.custom_minimum_size = Vector2(0, 64)
	play.add_theme_font_size_override("font_size", 28)
	play.add_theme_stylebox_override("normal", _flat(Color("#e0b252"), Color("#e0b252"), 0))
	play.add_theme_stylebox_override("hover", _flat(Color("#f0c466"), Color("#f0c466"), 0))
	play.add_theme_stylebox_override("pressed", _flat(Color("#c99a3c"), Color("#c99a3c"), 0))
	play.add_theme_color_override("font_color", Color("#1b1613"))
	play.add_theme_color_override("font_hover_color", Color("#1b1613"))
	play.add_theme_color_override("font_pressed_color", Color("#1b1613"))
	play.pressed.connect(_on_play)
	right.add_child(play)

	var quit := Button.new()
	quit.text = "Quit"
	quit.custom_minimum_size = Vector2(0, 44)
	quit.pressed.connect(func(): get_tree().quit())
	right.add_child(quit)


func _section_label(text: String) -> Label:
	var lb := Label.new()
	lb.text = text.to_upper()
	lb.add_theme_font_size_override("font_size", 18)
	lb.add_theme_color_override("font_color", Color("#c9b79c"))
	return lb


func _add_option(parent: Control, title: String, items: Array, selected: int) -> OptionButton:
	var lb := Label.new()
	lb.text = title
	lb.add_theme_color_override("font_color", Color("#9a8c7a"))
	parent.add_child(lb)
	var ob := OptionButton.new()
	ob.custom_minimum_size = Vector2(0, 40)
	for it in items:
		ob.add_item(str(it))
	ob.select(selected)
	parent.add_child(ob)
	return ob


func _flat(fill: Color, border: Color, border_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(12)
	return sb


## كارت ثيم: معاينة + اسم. الكارت المختار بيبقى ليه إطار دهبي
func _make_card(i: int) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = theme_group
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(284, 196)
	var normal := _flat(Color("#2a221c"), Color("#3a2f26"), 2)
	var hover := _flat(Color("#34291f"), Color("#5a4a38"), 2)
	var selected := _flat(Color("#34291f"), Color("#e0b252"), 4)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", selected)
	b.add_theme_stylebox_override("hover_pressed", selected)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	var prev := ThemePreview.new()
	prev.position = Vector2(14, 14)
	prev.size = Vector2(256, 128)
	prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(prev)
	prev.setup(i)

	var lb := Label.new()
	lb.text = Themes.LIST[i]["name"]
	lb.position = Vector2(0, 150)
	lb.size = Vector2(284, 34)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_theme_font_size_override("font_size", 22)
	lb.add_theme_color_override("font_color", Color("#f0d9b5"))
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(lb)

	b.button_pressed = (i == GameSettings.theme)
	b.pressed.connect(_on_theme_picked.bind(i))
	return b


func _on_theme_picked(i: int) -> void:
	GameSettings.theme = i
	bg.color = Themes.LIST[i]["bg"]


func _refresh_controls() -> void:
	side_opt.disabled = mode_opt.selected != 0
	level_opt.disabled = mode_opt.selected == 2


func _on_play() -> void:
	GameSettings.mode = mode_opt.selected
	GameSettings.side = side_opt.selected
	GameSettings.level = level_opt.selected
	GameSettings.save_settings()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
