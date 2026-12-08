extends SceneTree
## Turshiltyn delgets (lab3d): fizik 1.1, 2.1, 3.1
func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	for r in [1, 2, 3]:
		gs.complete_room("physics", 1, r, 3)
	gs.complete_room("physics", 2, 1, 3)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for cr in [[1, 1], [2, 1], [3, 1]]:
		main.show_screen("room", {"subject": "physics", "c": cr[0], "r": cr[1], "from": "lab"})
		for i in 20:
			await process_frame
		var g = main._content.get_child(main._content.get_child_count() - 1)
		var first = g.steps[0].get("target", g.steps[0].get("targets", [""])[0])
		g.tap(first)
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/room_%d.png" % [out, cr[0]])
	quit()
