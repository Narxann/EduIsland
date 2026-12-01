extends SceneTree
## Smoke test: kontent, durem, delgetsuud. Ajilluulah: godot --headless --path game -s res://tests/smoke_test.gd

var fails := 0


func check(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FAIL ") + msg)
	if not cond:
		fails += 1


func _initialize() -> void:
	await process_frame
	var cl = root.get_node("/root/ContentLoader")
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SaveManager")
	var sy = root.get_node("/root/SyncManager")
	sm.reset_all()
	sy.queue = []

	check(cl.islands.size() == 4, "4 aral achaalagdlaa")
	for isl in cl.islands:
		check(cl.chapters(isl["id"]).size() == 4, "%s 4 bulegtei" % isl["id"])
		check(cl.get_room(isl["id"], 1, 1).get("questions", []).size() > 0, "%s 1.1 uruu asuulttai" % isl["id"])

	# profile
	gs.add_profile("Од", "8А-1234")
	check(gs.has_profile() and gs.profile()["nickname"] == "Од", "profile uuslee")
	var first_id: String = gs.current_id
	gs.add_profile("Сар", "")
	gs.switch_profile(first_id)
	check(gs.profile()["nickname"] == "Од" and gs.profiles.size() == 2, "profile solij boloh")

	# shugaman neegdeh durem
	check(gs.room_unlocked("physics", 1, 1), "1.1 neelttei")
	check(not gs.chapter_unlocked("physics", 2), "2-r buleg tsoojtoi")
	gs.complete_room("physics", 1, 1, 3)
	check(gs.chapter_done("physics", 1), "1-r buleg duussan (1 uruutei)")
	check(gs.chapter_unlocked("physics", 2), "2-r buleg neegdlee (guur)")
	check(gs.chapter_unlocked("physics", 3), "uruugui 2-r bulgiig algasaad 3-r buleg neegdene")
	check(gs.next_room("physics") == {"c": 3, "r": 1}, "daraagiin uruu = 3.1 (helhee)")

	# coin ba medleg tusdaa, udriin coin hyazgaar
	var k0: int = gs.knowledge
	var r: Dictionary = gs.add_question_result(true, false)
	check(r["knowledge"] == 10 and r["coins"] == 5, "anh udaa zuv: +10 medleg, +5 coin")
	gs.coins_today = gs.DAILY_COIN_LIMIT
	r = gs.add_question_result(true, false)
	check(r["coins"] == 0 and gs.knowledge == k0 + 20, "udriin coin hyazgaar, medleg hyazgaargui")

	# profile tus bur tusdaa yavtstai
	gs.switch_profile(gs.profiles[1]["id"])
	check(gs.done_count("physics") == 0, "2 dahi profile-iin yavts tusdaa")
	gs.switch_profile(first_id)
	check(gs.done_count("physics") == 1, "1 dehi profile-iin yavts hadgalagdsan")

	# delgetsuud
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for s in ["world", "profile"]:
		main.show_screen(s)
		await process_frame
		check(main.current == s, "%s delgets neegdlee" % s)
	main.show_screen("island", {"subject": "math"})
	await process_frame
	main.show_screen("room", {"subject": "math", "c": 1, "r": 1})
	await process_frame
	var rs = main._content.get_child(main._content.get_child_count() - 1)
	check(rs.data.get("questions", []).size() == 5, "room delgets math 1.1-iig achaallaa")

	# 3 aldval zuvlumj neegdene, bagshaas asuuh
	rs._on_hint()
	check(rs.hints_used == 0, "3 aldahaas umnu zuvlumj neegdehgui")
	for i in 3:
		rs._check(false, null)
	rs._on_hint()
	check(rs.hints_used == 1, "3 aldsanii daraa zuvlumj")
	rs._on_help()
	rs._on_correct()
	check(sy.pending() >= 2, "oroldlogo + tuslamj queue-d orson (offline)")
	var ev: Dictionary = sy.queue[sy.queue.size() - 1]
	check(ev["attempts"] == 4 and ev["hints_used"] == 1 and ev["skill_id"] == "1.2 Тоог тоймлох", "event-iin talbaruud zuv")

	# 3D delhii zurag
	main.show_screen("world")
	await process_frame
	var wm = main._content.get_child(main._content.get_child_count() - 1)
	check(wm._isl.size() == 4, "delhii zurag: 4 huvdug aral")

	# 3D aral = 4 jijig aral + guur
	main.show_screen("island3d", {"subject": "physics"})
	await process_frame
	await process_frame
	var iw = main._content.get_child(main._content.get_child_count() - 1)
	check(iw._centers.size() == 4 and iw._bridges.size() == 3, "aral: 4 buleg-aral, 3 guur")
	check(iw._reachable(2) and not iw._reachable(3), "3-r aral ruu guur zasagdsan, 4-r ruu ugui")
	iw._on_tap(iw._centers[3])
	check(iw._path.is_empty() and iw._target == iw.player.position, "tsoojtoi aral ruu yavahgui")
	var rt: Array = iw._route(2, iw._doors[2])
	check(rt.size() == 5, "1 -> 3 aral: 2 guureer damjina (4 tseg + haalga)")
	iw._go_building(3)
	for i in 400:
		iw._process(0.05)
	await process_frame
	await process_frame
	check(main.current == "lab", "guureer yavj laboratori ruu orno")
	var lw = main._content.get_child(main._content.get_child_count() - 1)
	check(lw._spos.size() == 1, "laboratori: 1 station (3-r buleg)")
	lw._go_station(1)
	for i in 200:
		lw._process(0.05)
	await process_frame
	await process_frame
	check(main.current == "room", "station ruu ochood togloom ehelne")

	# fizikiin helhee togloom
	var pc = main._content.get_child(main._content.get_child_count() - 1)
	check(pc.get_script().resource_path.ends_with("physics_circuit.gd"), "JSON-ii game talbaraar physics_circuit songogdson")
	var before: int = sy.pending()
	pc._select("plastic")
	pc._tap_slot("s1")
	check(pc.wrong == 1 and pc.slots["s1"] == "", "huvantsar savaa = aldaa, uurt orohgui")
	pc._select("switch")
	pc._tap_slot("s1")
	pc._select("resistor")
	pc._tap_slot("s2")
	check(pc.phase == "switch" and sy.pending() == before + 1, "helhee bolson, 1-r alham ML ruu ochloo")
	pc._tap_slot("s1")
	check(pc.phase == "predict" and pc.board.lit, "untraalga haahad chiideng asna")
	pc._answer(0, pc._opts.get_child(0))
	pc._answer(1, pc._opts.get_child(1))
	check(pc.phase == "done" and pc.wrong == 1, "buruu taamag -> aldaa, zuv -> duusna")
	pc.finish()
	check(gs.room_state("physics", 3, 1)["done"], "helhee uruu duussan")
	pc._back()
	await process_frame
	check(main.current == "lab", "togloomoos laboratori ruu butsna")

	# delguur: coin-oor avna, medlegeer neegdene, holihgui
	gs.coins = 45
	check(gs.item_state("glasses") == "buy" and gs.item_state("mongol_hat") == "poor", "coin hureltsehgui bol avahgui")
	check(gs.buy("glasses") and gs.coins == 5 and gs.item_state("glasses") == "owned", "nudnii shil avlaa, coin hasagdsan")
	var k_before: int = gs.knowledge
	check(gs.knowledge == k_before, "delguur medlegiin onoog uurchlohgui")
	gs.toggle_wear("glasses")
	check(gs.avatar()["wear"].get("face", "") == "glasses", "umsluu")
	gs.knowledge = 250
	check(gs.item_state("lab_coat") == "owned", "erdemtnii halat 200 medlegt neegdene")
	main.show_screen("avatar")
	await process_frame
	check(main.current == "avatar", "dur, delguuriin delgets")

	# himi: saarmagjuulah
	gs.complete_room("chemistry", 1, 1, 3)
	main.show_screen("room", {"subject": "chemistry", "c": 2, "r": 1})
	await process_frame
	var ch = main._content.get_child(main._content.get_child_count() - 1)
	check(ch.get_script().resource_path.ends_with("chem_neutralize.gd"), "himi togloom")
	ch._check()
	check(ch.wrong == 1, "huchiltei uyed shalgahad aldaa")
	for i in 6:
		ch._drop(1)
	check(ch.ph() == 7.0, "6 dusal shult -> pH 7")
	ch._check()
	check(ch.steps_done == 1, "saarmag bolloo")

	# medeelel zui: robot
	main.show_screen("room", {"subject": "informatics", "c": 1, "r": 2})
	await process_frame
	var rb = main._content.get_child(main._content.get_child_count() - 1)
	check(rb.get_script().resource_path.ends_with("info_robot.gd"), "robot togloom")
	for c in ["F", "F"]:
		rb._add(c)
	await rb._run()
	check(rb.wrong == 1 and rb.li == 0, "2 alham hureltsehgui -> aldaa")
	await create_timer(0.7).timeout
	rb.program = ["F", "F", "F"]
	await rb._run()
	check(rb.li == 1 and rb.steps_done == 1, "1-r shat duussan")

	# matematik: toonii shuluun
	main.show_screen("room", {"subject": "math", "c": 1, "r": 2})
	await process_frame
	var nl = main._content.get_child(main._content.get_child_count() - 1)
	check(nl.get_script().resource_path.ends_with("math_numberline.gd"), "toonii shuluun togloom")
	nl.guess = 3.0
	nl._check()
	check(nl.wrong == 1 and nl.ti == 0, "√4-iig 3 deer -> aldaa")
	nl.guess = 2.05
	nl._check()
	check(nl.ti == 1, "√4 zuv bairlalaa")

	sm.reset_all()
	sy.queue = []
	sy._save()
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
