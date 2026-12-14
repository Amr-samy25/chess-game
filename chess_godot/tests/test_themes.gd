extends SceneTree
func _initialize() -> void:
	for i in Themes.count():
		var t := Themes.load_theme(i)
		print("theme ", i, " ", t["info"]["name"], " pieces=", t["pieces"].size(), " board=", t["board"] != null)
	quit(0)
