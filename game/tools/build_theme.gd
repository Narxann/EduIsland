extends SceneTree
## UIStyle-ees Theme vvsgeed res://ui/theme/eduisland_theme.tres bolgoj hadgalna.
## godot47 --headless --path . -s res://tools/build_theme.gd
func _initialize() -> void:
	var t := UIStyle.build_theme()
	var err := ResourceSaver.save(t, "res://ui/theme/eduisland_theme.tres")
	print("theme saved: ", err == OK)
	quit()
