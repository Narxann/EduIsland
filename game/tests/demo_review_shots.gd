extends SceneTree
## Demo review: web demo-giin gol urgsgal (profile -> 3D -> station 1 -> Dulaan tov -> daalgavar) zurag
## xvfb-run godot --path . --resolution 1366x768 -s tests/demo_review_shots.gd -- /tmp/out
var main
var out := ""


func shot(n: String) -> void:
	for i in 30: await process_frame
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)


func _initialize() -> void:
	await process_frame
	out = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await shot("d0_login")
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Test", "")
	gs.set("tour_done", true)
	main.show_screen("world3d", {})
	await shot("d1_spawn")
	var w = main._content.get_child(main._content.get_child_count() - 1)
	# intro/tour hasna
	for c in main.get_children():
		if c.name == "CoachTour" or (c.get_script() and str(c.get_script().resource_path).contains("intro_story")):
			c.queue_free()
	await shot("d1b_spawn_clean")
	# gazriin zurgaas station 1 ruu shuud ochih (world_map_v2-iin zamaar)
	w.open_map()
	await shot("d2_map")
	var st = w.scene.find_children("Station_motion_speed", "", true, false)[0]
	w.map.close_map()
	w.travel_to_station(st)
	for i in 40: await physics_frame
	await shot("d3_travel_st1")
	print("act_btn: ", w.act_btn.visible, " ", w.act_btn.text)
	print("pl ", w.player.global_position, " st ", st.global_position, " cam ", w.player.camera.global_position, " hit ", w.player.spring.get_hit_length(), " mode ", w.player.cam_mode, " vis ", w.player.model.visible)
	# bombog avah
	var ex = w.motion
	var bp: Vector3 = ex.ball.global_position
	w.player.global_position = Vector3(bp.x - 0.9, 0.3, bp.z)
	for i in 10: await physics_frame
	w.do_interact()
	for i in 30: await physics_frame
	await shot("d4_carry")
	# naluugiin oroin hajuu GAZAR deer zogsood tavij chadah eseh (shataar ogsohgvi)
	for lane in 3:
		var z: float = ex.LANES[lane]["z"]
		w.player.global_position = ex.to_global(Vector3(-11.5, 0.3, z + 1.25))
		for i in 15: await physics_frame
		print("lane ", lane, " btn: ", w.act_btn.visible, " ", w.act_btn.text, " pos ", w.player.global_position)
	w.player.global_position = ex.to_global(Vector3(-11.5, 0.3, ex.LANES[1]["z"] + 1.25))
	for i in 15: await physics_frame
	w.do_interact()
	for i in 20: await physics_frame
	print("after place: state ", ex.ball_state, " btn ", w.act_btn.text)
	await shot("d4b_placed")
	w.do_interact()
	for i in 300: await physics_frame
	await shot("d4c_result")
	# Dulaan tov
	w.player.global_position = Vector3(-48, 0.5, -52)
	for i in 30: await physics_frame
	await shot("d5_thermal")
	main.show_screen("assignments", {})
	await shot("d6_assign")
	quit()
