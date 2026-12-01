extends SceneTree
## Delgetsuudiin zurag avna (dizain shalgah). Ajilluulah:
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1280 -s res://tests/screenshot.gd -- <hawtas>

var out := "user://"
var main


func shot(name: String, frames := 10) -> void:
	for i in frames:
		await process_frame
	root.get_texture().get_image().save_png(out + "/" + name + ".png")


func top():
	return main._content.get_child(main._content.get_child_count() - 1)


func _initialize() -> void:
	await process_frame
	if OS.get_cmdline_user_args().size() > 0:
		out = OS.get_cmdline_user_args()[0]
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SaveManager")
	sm.reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.add_profile("Сарнай", "8А-1234")
	gs.complete_room("physics", 1, 1, 3)
	gs.complete_room("math", 1, 1, 3)
	gs.coins = 160
	gs.knowledge = 230
	gs.buy("glasses")
	gs.toggle_wear("glasses")
	gs.toggle_wear("lab_coat")
	gs.last_subject = "physics"
	gs.last_restore = {}
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.show_screen("world")
	await shot("world", 30)
	main.show_screen("island3d", {"subject": "physics"})
	await shot("island3d", 30)
	main.show_screen("avatar")
	await shot("avatar", 20)
	main.show_screen("room", {"subject": "chemistry", "c": 2, "r": 1})
	var ch = top()
	for i in 3:
		ch._drop(1)
	await shot("chem", 8)
	main.show_screen("room", {"subject": "informatics", "c": 1, "r": 2})
	var rb = top()
	rb.li = 2
	rb._start_level()
	for c in ["R", "F", "F", "F", "L"]:
		rb._add(c)
	await shot("robot", 8)
	main.show_screen("room", {"subject": "math", "c": 1, "r": 2})
	var nl = top()
	nl.guess = 2.0
	nl._check()
	nl.guess = 3.4
	await shot("numline", 8)
	nl._check()
	nl.finish()
	await shot("done", 22)
	sm.reset_all()
	quit()
