extends SceneTree
## Dulaanii aral (uvliin zuslan) zurag

func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	for r in [1, 2, 3]:
		gs.complete_room("physics", 1, r, 3)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.show_screen("island3d", {"subject": "physics"})
	for i in 20:
		await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var fwd := Vector3(1, 0, 1).normalized()
	w.player.position = w._doors[1] + fwd * 4.0 + Vector3(0, -0.5 + w.floor_y, 0)
	w._target = w.player.position
	w._snap_camera()
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out + "/winter_1.png")
	w.zoom = 1.8
	w.cam_yaw = PI / 4 + 0.7
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png(out + "/winter_2.png")
	quit()
