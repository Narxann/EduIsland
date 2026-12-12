extends SceneTree
## UI v2 jinhene delgetsvvdiin zurag: xvfb-run godot47 --path game --resolution WxH -s res://tests/ui_v2_shots.gd -- <hawtas>
var main
func shot(out: String, n: String, f := 20) -> void:
	print("shot ", n)
	for i in f: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func top():
	return main._content.get_child(main._content.get_child_count() - 1)

func _initialize() -> void:
	create_timer(400).timeout.connect(quit)
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.avatar()["tour_done"] = true
	gs.coins = 340
	gs.knowledge = 12
	gs.knowledge_by = {"physics": 9, "math": 3}
	gs.mark_station_done("motion_speed")
	gs.mark_station_done("motion_compare")
	gs.complete_room("physics", 1, 1, 3)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_screen("world3d", {"spawn": "science"})
	await shot(out, "r1_hub", 40)
	top().open_map()
	await shot(out, "r2_map", 30)
	top().map._explore(Vector3(-30, 14, -60))
	await shot(out, "r2b_map_stations", 40)
	top().map._show_station("circuit_1")
	await shot(out, "r2c_map_station", 15)
	top().map.close_map()
	main.show_screen("journal", {"subject": "physics"})
	await shot(out, "r3_journal", 20)
	main.show_screen("character")
	await shot(out, "r4_character", 30)
	top().sel = "Knight"
	top()._refresh()
	await shot(out, "r4b_character_knight", 20)
	main.show_screen("inventory")
	await shot(out, "r5_inventory", 20)
	main.show_screen("inventory", {"tab": "shop"})
	await shot(out, "r5b_shop", 20)
	main.show_screen("progress")
	await shot(out, "r6_progress", 20)
	main.show_screen("settings")
	await shot(out, "r7_settings", 20)
	main.show_screen("room", {"subject": "math", "c": 1, "r": 1, "legacy": false})
	await shot(out, "r8_room", 30)
	main.show_screen("profile")
	await shot(out, "r9_profile", 20)
	main.show_screen("world3d", {"goto": "circuit_1"})
	for i in 30: await process_frame
	var w = top()
	for b in w.circuits:
		if b.station_id == "circuit_1":
			b.open_card()
	main.toast("Сайн уу, Тэмүүлэн!")
	await shot(out, "r10_lab_card", 30)
	quit()
