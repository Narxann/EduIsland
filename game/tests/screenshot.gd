extends SceneTree
## Delgetsuudiin zurag avna (dizain shalgah). Ajilluulah:
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1280 -s res://tests/screenshot.gd -- <hawtas>

func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SaveManager")
	sm.reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.add_profile("Сарнай", "8А-1234")
	gs.complete_room("math", 1, 1, 3)
	gs.last_subject = "physics"
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var shots := [["profile", {}], ["world", {}], ["island", {"subject": "math"}], ["room", {"subject": "physics", "c": 1, "r": 1}]]
	for s in shots:
		main.show_screen(s[0], s[1])
		for i in 6:
			await process_frame
		if s[0] == "room":
			var rs = main._content.get_child(main._content.get_child_count() - 1)
			rs._check(false, rs._opts.get_child(0))
			rs._check(false, rs._opts.get_child(2))
			rs._check(false, rs._opts.get_child(3))
			for i in 6:
				await process_frame
		root.get_texture().get_image().save_png(out + "/" + s[0] + ".png")
	# duussan delgets
	var rs2 = main._content.get_child(main._content.get_child_count() - 1)
	rs2._on_correct()
	rs2.qi = rs2.data["questions"].size() - 1
	rs2._next()
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png(out + "/done.png")
	sm.reset_all()
	quit()
