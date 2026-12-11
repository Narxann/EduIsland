extends SceneTree
## Smoke test: kontent, durem, delgetsuud, 3D lab. Ajilluulah:
## godot --headless --path game -s res://tests/smoke_test.gd

var fails := 0
var main


func check(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FAIL ") + msg)
	if not cond:
		fails += 1


func top():
	return main._content.get_child(main._content.get_child_count() - 1)


func open(name: String, args := {}) -> Node:
	main.show_screen(name, args)
	await process_frame
	await process_frame
	return top()


func _initialize() -> void:
	await process_frame
	var cl = root.get_node("/root/ContentLoader")
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SaveManager")
	var sy = root.get_node("/root/SyncManager")
	sm.reset_all()
	sy.queue = []

	# ---------- kontent: 2 hicheel x 3 buleg ----------
	check(cl.islands.size() == 2, "MVP: 2 aral (fizik, matematik)")
	for isl in cl.islands:
		check(cl.chapters(isl["id"]).size() == 3, "%s 3 bulegtei" % isl["id"])
		for c in range(1, 4):
			check(cl.get_room(isl["id"], c, 1).get("game", "") == "lab3d", "%s %d.1 = 3D lab" % [isl["id"], c])
	print("-- kontent ok")

	# ---------- profile, durem ----------
	gs.add_profile("Од", "8А-1234")
	var first_id: String = gs.current_id
	gs.add_profile("Сар", "")
	gs.switch_profile(first_id)
	check(gs.profile()["nickname"] == "Од" and gs.profiles.size() == 2, "olon profile")
	check(gs.room_unlocked("physics", 1, 1) and not gs.room_unlocked("physics", 1, 2), "uruu shugaman")
	check(not gs.chapter_unlocked("physics", 2), "2-r buleg tsoojtoi")
	var r: Dictionary = gs.add_question_result(true, false)
	check(r["knowledge"] == 10 and r["coins"] == 5, "coin ba medleg tusdaa")

	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	print("-- main ok")

	# ---------- 3D lab: fizik hodolgoon ----------
	var lab = await open("room", {"subject": "physics", "c": 1, "r": 1, "legacy": true})
	check(lab.get_script().resource_path.ends_with("lab3d.gd"), "lab3d togloom neegdlee")
	check(lab.objs.size() == 5, "5 bagaj shiree deer")
	lab.tap("thermo")
	check(lab.wrong == 1 and lab.si == 0, "hamaaraguu bagaj -> aldaa, alham hevendee")
	lab.tap("ball")
	lab.tap("stopwatch")
	check(lab.si == 1 and lab.wrong == 1, "zamaa hemjihees umnu sekundomer -> aldaa")
	lab.wrong = 3
	lab._show_rings()
	check(lab._rings.has("tape") and lab._rings["tape"].visible, "3 aldsanii daraa zuv bagaj gereltene")
	lab.tap("tape")
	lab.tap("ball")
	lab.tap("stopwatch")
	check(lab.rows.size() == 2 and lab.si == 4, "hemjiltiin husnegt 2 mor, buh alham duussan")
	check(sy.pending() >= 4, "alham bur oroldlogo bolj queue-d orson")

	# ---------- 3D lab: matematik jin ----------
	lab = await open("room", {"subject": "math", "c": 1, "r": 1, "legacy": true})
	lab.tap("balance")
	check(lab.si == 1, "jin: tegshitgel bichigdlee")
	lab.tap("wR5")
	check(lab.wrong == 1, "baruun taliig gantsaar avah -> aldaa")
	lab.tap("wL1")
	lab.tap("wL2")
	check(lab.si == 1 and lab.used.size() == 2, "olon bagajtai alham: 2/3")
	lab.tap("wL3")
	check(lab.si == 2 and lab.objs["wR3"].get_meta("gone", false), "3 hos jin avagdlaa (hamt avagdsan)")

	# ---------- 3D lab: matematik harits ----------
	lab = await open("room", {"subject": "math", "c": 2, "r": 1, "legacy": true})
	for i in 3:
		lab.tap("juice")
	for i in 3:
		lab.tap("water")
	lab.tap("jug")
	check(lab.wrong == 1 and int(lab.counts["juice"]) == 0, "3:3 buruu -> aldaa, dahin ehelne")
	for i in 4:
		lab.tap("juice")
	for i in 6:
		lab.tap("water")
	lab.tap("jug")
	check(lab.si == 1, "4:6 zuv harits")

	# ---------- busad lab-uud achaalagdah ----------
	for p in [["physics", 2], ["physics", 3], ["math", 3]]:
		lab = await open("room", {"subject": p[0], "c": p[1], "r": 1, "legacy": true})
		check(lab.objs.size() >= 3 and lab.steps.size() >= 2, "%s %d.1 lab achaalagdlaa" % p)
	print("-- lab ok")

	# ---------- nalu havtgai: jinhene fizik ----------
	lab = await open("room", {"subject": "physics", "c": 1, "r": 3, "legacy": true})
	check(lab.get_script().resource_path.ends_with("physics_ramp.gd"), "fizik 1.3 = nalu havtgai (RigidBody)")
	for a in [10, 30]:
		lab._slider.value = a
		await physics_frame
		lab.start_run()
		var n := 0
		while lab.running and n < 600:
			await physics_frame
			n += 1
	check(lab.results.size() == 2 and lab.results[10] > lab.results[30], "untsug ihseh -> hugatsaa bagasna (%.2f > %.2f)" % [lab.results.get(10, 0.0), lab.results.get(30, 0.0)])
	check(absf(lab.results[30] - sqrt(2.0 * 1.8 / (5.0 / 7.0 * 9.8 * 0.5))) < 0.08, "30°: onoltoi taarna (a = 5/7 g sin)")
	lab.start_run()
	check(lab.wrong == 1 and not lab.running, "ijil untsugaar dahin -> aldaa")

	# ---------- quiz ----------
	gs.complete_room("physics", 1, 1, 3)
	var qz = await open("room", {"subject": "physics", "c": 1, "r": 2, "legacy": true})
	check(qz.get_script().resource_path.ends_with("quiz.gd"), "fizik 1.2 = quiz")

	# ---------- 3D aral: joystick ----------
	gs.complete_room("physics", 1, 2, 3)
	var wm = await open("world", {"legacy": true})
	check(wm != null, "delhii zurag neegdlee")
	var iw = await open("island3d", {"subject": "physics", "legacy": true})
	check(iw._centers.size() == 3 and iw._bridges.size() == 2, "aral: 3 buleg-aral, 2 guur")
	check(iw.joystick_mode and iw.joy != null, "joystick bii")
	var c0: Vector3 = iw._centers[0]
	check(not iw._can_walk(c0 + Vector3(0.5, 0, 0)), "barilgiin dotor orohgui")
	check(iw._can_walk(c0 + Vector3(4.6, 0, 0)), "aral deer yavna")
	check(not iw._can_walk(c0 + Vector3(9, 0, 0)), "tenger luu unahgui")
	iw.player.position = iw._doors[0]
	iw._update_action()
	check(iw._act_text == "Лаб руу орох" and iw._act_btn.visible, "haalganii hajuud 'Лаб руу орох' tovch")
	iw.player.position = c0 + Vector3(4.6, 0, 0)
	var p0: Vector3 = iw.player.position
	iw.joy.value = Vector2(0, 1)
	for i in 10:
		iw._joy_move(0.05)
	iw.joy.value = Vector2.ZERO
	check(iw.player.position.distance_to(p0) > 0.2, "joystick-oor yavna")
	iw.player.position = iw._doors[0]
	iw._update_action()
	iw._act_cb.call()
	await process_frame
	await process_frame
	# 2026-12-11: A-iin 3D lab urgalaas hasagdsan -> navigatsi hub (world3d) ruu ochno
	check(main.current == "world3d", "'Лаб руу орох' -> hub (world3d), A-iin 3D lab hasagdsan")
	var lw = await open("lab", {"subject": "physics", "c": 1, "legacy": true})
	lw.player.position = lw._spos[0] + Vector3(0, 0, 1.3)
	lw._update_action()
	check(lw._act_text == "Дасгал эхлэх", "shireenii umnu 'Дасгал эхлэх'")
	check(not lw._can_walk(lw._spos[0]), "shiree dundaj yavahgui")
	print("-- world ok")

	# ---------- delguur ----------
	gs.coins = 45
	check(gs.buy("glasses") and gs.coins == 5, "delguur: coin-oor avna")
	gs.knowledge = 250
	check(gs.item_state("lab_coat") == "owned", "halat medlegeer neegdene")

	sm.reset_all()
	sy.queue = []
	sy._save()
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
