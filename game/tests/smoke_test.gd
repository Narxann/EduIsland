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
	check(gs.next_room("physics").is_empty(), "belen uruu duussan")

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

	sm.reset_all()
	sy.queue = []
	sy._save()
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
