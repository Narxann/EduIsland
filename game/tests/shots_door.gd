extends SceneTree
## Haalga neegdeh: aral deer haalganii urd -> neegdeh -> lab

func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.show_screen("island3d", {"subject": "physics"})
	for i in 30:
		await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var fwd := Vector3(1, 0, 1).normalized()
	w.player.position = w._doors[0] + fwd * 2.6 + Vector3(0, -0.5 + w.floor_y, 0)
	w._target = w.player.position
	w.player.rotation.y = atan2(-fwd.x, -fwd.z)
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png(out + "/door_1.png")
	w._enter(0)
	for i in 14:
		await process_frame
	root.get_texture().get_image().save_png(out + "/door_2.png")
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png(out + "/door_3.png")
	print("SCREEN ", main.current)
	quit()
