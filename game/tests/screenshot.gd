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
	gs.last_subject = "physics"
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for s in [["profile", {}], ["world", {}], ["island", {"subject": "math"}]]:
		main.show_screen(s[0], s[1])
		await shot(s[0])
	main.show_screen("island3d", {"subject": "physics"})
	await shot("island3d", 30)
	main.show_screen("lab", {"subject": "physics", "c": 3})
	await shot("lab", 30)
	main.show_screen("room", {"subject": "math", "c": 1, "r": 1})
	await shot("room0", 4)
	var rs = top()
	rs._check(false, rs._opts.get_child(0))
	rs._check(false, rs._opts.get_child(2))
	rs._check(false, rs._opts.get_child(3))
	await shot("room")
	# helhee togloom
	main.show_screen("room", {"subject": "physics", "c": 3, "r": 1, "from": "lab"})
	await shot("circuit0", 8)
	var pc = top()
	pc._select("switch")
	pc._tap_slot("s1")
	pc._select("resistor")
	pc._tap_slot("s2")
	pc._tap_slot("s1")
	await shot("circuit", 12)
	pc._answer(1, pc._opts.get_child(1))
	pc.finish()
	await shot("done", 8)
	sm.reset_all()
	quit()
