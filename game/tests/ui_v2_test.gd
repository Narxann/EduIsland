extends SceneTree
## UI v2: rail, tooltip, navigatsi, dvr avah/solih (3D ertontsod), tsvnh tonoglol, journal -> oroo, scaling.
var main
var fails := 0
func check(c: bool, m: String) -> void:
	print(("  OK   " if c else "  FAIL ") + m)
	if not c: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func top():
	return main._content.get_child(main._content.get_child_count() - 1)

func _initialize() -> void:
	create_timer(300).timeout.connect(quit)
	await process_frame
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тест", "8А")
	gs.coins = 800
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(8)
	check(main.current == "world3d" and main.rail.visible, "hub: rail haragdana")
	# anh udaa: ehleed nomiin sanchiin tanilsuulga (4 kart), daraa ni tovchnuudyn zaavar
	var intro = main.find_child("IntroStory", false, false)
	check(intro != null and main.find_child("CoachTour", false, false) == null, "anhnii udaa: nomiin sanchiin tanilsuulga garna (zaavar hvleene)")
	if intro:
		for k in 4:
			intro.next()
			await frames(2)
		check(gs.avatar().get("intro_done", false) and main.find_child("IntroStory", false, false) == null, "tanilsuulga duusahad alga bolno")
	var tour = main.find_child("CoachTour", false, false)
	check(tour != null, "tanilsuulgyn daraa: 4 alhamt zaavar garna")
	if tour:
		for k in 4:
			tour.next()
			await frames(2)
		check(gs.avatar().get("tour_done", false) and main.find_child("CoachTour", false, false) == null, "zaavar duusahad dahin garahgvi")
	check(main.theme != null and main.theme.resource_path.ends_with("eduisland_theme.tres"), "custom Godot Theme (eduisland_theme.tres)")
	# tooltip
	var rb: Button = main.rail.buttons["journal"]
	rb.mouse_entered.emit()
	await frames(2)
	check(main.rail.tip.visible and main.rail._tip_label.text.begins_with("Даалгаврын"), "rail tooltip garna (hover)")
	rb.mouse_exited.emit()
	# navigatsi
	for id in ["journal", "character", "inventory", "progress", "settings"]:
		main.rail.navigate.emit(id)
		await frames(4)
		check(main.current == id and main.rail.active == id, "rail -> %s (idevhtei icon)" % id)
	main.rail.navigate.emit("map")
	await frames(8)
	check(main.current == "world3d" and top().map != null and top().map.visible, "rail -> gazryn zurag (3D hub deer)")
	top().map.close_map()
	# dvr: avah, songoh, 3D-d solih
	main.show_screen("character")
	await frames(4)
	var cs = top()
	cs.sel = "Knight"
	cs._refresh()
	cs._on_action()
	check(gs.char_state("Knight") == "owned" and gs.coins == 700, "Хамгаалагч 100 оноогоор нээгдсэн")
	cs._on_action()
	check(gs.active_char() == "Knight", "Хамгаалагч идэвхтэй")
	main.show_screen("world3d")
	await frames(8)
	var p = top().player
	check(p.model.find_child("Knight_Body", true, false) != null and p.body_prefix == "Knight_", "3D ertontsod Knight model")
	p.set_camera_mode(2)
	await frames(3)
	var arm = p.fp_arms.model.find_child("Knight_ArmLeft", true, false)
	check(arm != null and arm.visible, "1-r etgeed: Knight-iin gar")
	p.set_camera_mode(0)
	# tsvnh
	main.show_screen("inventory", {"tab": "shop"})
	await frames(4)
	var inv = top()
	inv.sel = "cape_storm"
	inv._refresh()
	var act: Button = inv._detail.find_child("Action", true, false)
	act.pressed.emit()
	await frames(2)
	check(gs.inv_state("cape_storm") == "owned", "delgvvr: nomrog avsan")
	gs.toggle_equip("cape_storm")
	check(gs.equipped("cape") == "cape_storm", "nomrog tonoglogdson")
	# journal -> oroo
	main.show_screen("journal", {"subject": "physics"})
	await frames(4)
	var j = top()
	check(j.find_child("Room_1_1", true, false) != null and j.find_child("Start", true, false) != null, "journal: daalgavar + Эхлэх")
	j.find_child("Tab_math", true, false).pressed.emit()
	await frames(3)
	check(j.subject == "math", "journal: Математик tab")
	j.find_child("Start", true, false).pressed.emit()
	await frames(6)
	check(main.current == "room" and not main.rail.visible, "Эхлэх -> oroo (rail nuugdana)")
	# huuchin zam: "island", "avatar"
	main.show_screen("island", {"subject": "physics"})
	await frames(3)
	check(main.current == "journal", "huuchin 'island' -> journal")
	main.show_screen("avatar")
	await frames(3)
	check(main.current == "character", "huuchin 'avatar' -> character")
	print("FAIL: ", fails)
	quit()
