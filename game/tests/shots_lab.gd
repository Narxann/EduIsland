extends SceneTree
## Lab-iin zurag: fizik 3 buleg. xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1280 -s res://tests/shots_lab.gd -- <hawtas> <ner_ugtvar>

func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://"
	var pre: String = a[1] if a.size() > 1 else "lab"
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	for r in [1, 2, 3]:
		gs.complete_room("physics", 1, r, 3)
	gs.complete_room("physics", 2, 1, 3)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for c in [1, 2, 3]:
		main.show_screen("lab", {"subject": "physics", "c": c})
		for i in 25:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s_c%d.png" % [out, pre, c])
	quit()
