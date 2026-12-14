class_name GameSettings
extends RefCounted
## الإعدادات المشتركة بين القايمة واللعبة (بتتحفظ في ملف عشان تفضل بعد ما تقفل اللعبة).

const PATH := "user://settings.cfg"

# مستويات الصعوبة: depth = عمق البحث، seconds = أقصى وقت تفكير، random = احتمال حركة عشوائية
const LEVELS := {
	"Easy": {"depth": 1, "seconds": 0.0, "random": 0.3},
	"Medium": {"depth": 3, "seconds": 1.0, "random": 0.0},
	"Hard": {"depth": 6, "seconds": 1.0, "random": 0.0},
}
const MODES := ["Human vs AI", "AI vs AI", "Human vs Human"]

static var mode := 0    # 0 = Human vs AI، 1 = AI vs AI، 2 = Human vs Human
static var side := 0    # 0 = بتلعب بالأبيض، 1 = بالأسود (في وضع Human vs AI)
static var level := 1   # رقم المستوى في LEVELS
static var theme := 0   # رقم الثيم (0 لـ 3)
static var _loaded := false


static func level_name() -> String:
	return LEVELS.keys()[level]


static func level_config() -> Dictionary:
	return LEVELS[level_name()]


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	mode = clampi(int(cfg.get_value("game", "mode", mode)), 0, MODES.size() - 1)
	side = clampi(int(cfg.get_value("game", "side", side)), 0, 1)
	level = clampi(int(cfg.get_value("game", "level", level)), 0, LEVELS.size() - 1)
	theme = clampi(int(cfg.get_value("game", "theme", theme)), 0, Themes.count() - 1)


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "mode", mode)
	cfg.set_value("game", "side", side)
	cfg.set_value("game", "level", level)
	cfg.set_value("game", "theme", theme)
	cfg.save(PATH)
