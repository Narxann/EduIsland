extends SceneTree
## v3 delgetsuudiin zurag: map, gadaa, oldvor, temdeglel. Ajilluulah:
## xvfb-run godot --path game --rendering-driver opengl3 --resolution 720x1280 -s res://tests/shots_v3.gd -- <hawtas>

var out := "user://"
var main


func shot(name: String, frames := 12) -> void:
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
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.coins = 120
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.show_screen("map", {"subject": "physics"})
	await shot("v3_1_map", 30)
	main.show_screen("outdoor", {"subject": "physics", "c": 1})
	await shot("v3_2_outdoor", 30)
	var ow = top()
	ow.cam_yaw = 0.9
	await shot("v3_2b_outdoor_yaw", 20)
	ow.cam_yaw = 0.0
	ow.player.position = ow._arts[0]["pos"] + Vector3(1.4, 0, 1.0)
	ow._target = ow.player.position
	ow._update_action()
	await shot("v3_3_near_artifact", 20)
	ow._open_artifact(ow._arts[0])
	await shot("v3_4_artifact_card", 20)
	main.show_screen("room", {"subject": "physics", "c": 1, "r": 1, "from": "outdoor"})
	await shot("v3_5_room_outdoor", 30)
	gs.complete_room("physics", 1, 1, 3)
	gs.save_records("physics", 1, 1, ["Хэмжигдэхүүн", "Утга"], [["Зам (s)", "1.8 м"], ["Хугацаа (t)", "1.2 с"]])
	gs.save_records("physics", 1, 3, ["Өнцөг", "Хугацаа (t)", "Хурд (v = s/t)"], [["10°", "1.73 с", "0.69 м/с"], ["20°", "1.23 с", "0.98 м/с"], ["30°", "1.02 с", "1.18 м/с"]])
	main.show_screen("outdoor", {"subject": "physics", "c": 1, "from": "room"})
	await shot("v3_6_outdoor_after", 40)
	main.show_screen("journal", {"subject": "physics", "back": "map"})
	await shot("v3_7_journal", 20)
	top()._show(1)
	await shot("v3_8_journal_art", 15)
	gs.complete_room("physics", 1, 2, 3)
	gs.complete_room("physics", 1, 3, 3)
	gs.last_restore = {"subject": "physics", "c": 1, "r": 3, "chapter_done": true}
	main.show_screen("map", {"subject": "physics"})
	await shot("v3_9_map_fog_clearing", 40)
	await shot("v3_10_map_after", 90)
	quit()
