extends SceneTree
## 3D ertontsiin zurag + gvitsetgel: xvfb-run godot --path game --resolution 1280x720 -s res://tests/world3d_shots.gd -- <hawtas> [noopt]
var main

func _initialize() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://"
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.coins = 60
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var shots := [["w3_academy", "academy", 90.0], ["w3_science", "science", 20.0], ["w3_motion", "motion", -60.0]]
	for s in shots:
		main.show_screen("world3d", {"spawn": s[1]})
		for i in 4: await process_frame
		var w = main._content.get_child(main._content.get_child_count() - 1)
		w.player.cam_pivot.rotation.y = deg_to_rad(s[2])
		for i in 40: await process_frame
		print("%s draw_calls=%d objects=%d prims=%d" % [s[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		root.get_texture().get_image().save_png(out + "/" + s[0] + ".png")
	quit()
