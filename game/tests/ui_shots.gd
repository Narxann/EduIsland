extends SceneTree
## UI/navigatsi + Electrical lab zurag: xvfb-run godot --path game --resolution 1280x720 -s res://tests/ui_shots.gd -- <hawtas>
var main
func shot(out: String, n: String, f := 30) -> void:
	for i in f: await process_frame
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.coins = 60
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_screen("world3d", {"spawn": "science"})
	for i in 4: await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var p = w.player
	p.cam_pivot.rotation.y = deg_to_rad(40)
	await shot(out, "u1_hub", 50)
	w.open_map()
	await shot(out, "u2_map", 30)
	w.map._select({"name": "Цахилгааны лаб", "pos": Vector3(-36, 0, -83)})
	await shot(out, "u3_map_select", 10)
	w.map.close_map()
	w.open_lessons()
	await shot(out, "u4_lessons", 10)
	w.card_close()
	# Electrical bench, 1st person, ed angi barisan
	var b = null
	for c in w.circuits:
		if c.station_id == "circuit_1":
			b = c
	var st = w.scene.find_children("Station_circuit_1", "", true, false)[0]
	p.global_position = st.global_position + Vector3(0, 0.3, 0)
	var to: Vector3 = b.global_position - st.global_position
	p.cam_pivot.rotation.y = atan2(-to.x, -to.z)
	p.set_camera_mode(2)
	p.spring.rotation.x = deg_to_rad(-38)
	for i in 30: await physics_frame
	b.pick_part(p, b._tiles[1])
	await shot(out, "u5_fp_hands", 40)
	b.place_part(p, "B")
	for t in b._tiles:
		if t.get_meta("kind") == "switch": b.pick_part(p, t); b.place_part(p, "A")
	for t in b._tiles:
		if t.get_meta("kind") == "ammeter": b.pick_part(p, t); b.place_part(p, "M")
	b.toggle_switch()
	await shot(out, "u6_circuit_on", 30)
	p.set_camera_mode(1)
	b.open_card()
	await shot(out, "u7_circuit_card", 30)
	main.show_screen("island", {"subject": "physics"})
	await shot(out, "u8_lessons_list", 15)
	quit()
