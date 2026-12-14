extends SceneTree
## Bagshiin daalgavar (Teacher Web v2, Phase 3): rail -> delgets, jagsaalt, offline outbox, togloomiin tuvshin -> uruu.
## Online heseg: EDU_API, EDU_CLASS, EDU_STUDENT env baival jinhene backend-ees tatna, ilgeene.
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
	create_timer(120).timeout.connect(quit)
	await process_frame
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SyncManager")
	var api := OS.get_environment("EDU_API")
	gs.add_profile("Тест", "8А")
	var p: Dictionary = gs.profile()
	p["student_code"] = OS.get_environment("EDU_STUDENT") if api != "" else "S-TEST01"
	p["class_code"] = OS.get_environment("EDU_CLASS") if api != "" else "8А-0000"
	var av: Dictionary = p.get("avatar", {})
	av["tour_done"] = true
	p["avatar"] = av
	sm.outbox = []
	if api == "":
		# ---- offline: cache-d baigaa daalgavar haragdana, hariult outbox-d orno ----
		sm.api_base = "http://127.0.0.1:9"   # holbogdohgui hayag
		sm.assignments["S-TEST01"] = {"fetched_at": Time.get_unix_time_from_system(), "list": [
			{"assignment_id": "A-1", "kind": "custom", "title": "Хурдны бодлого", "instructions": "Бод", "status": "not_submitted",
			 "deadline": null, "total_score": 3, "score": null, "subject": null, "chapter": null, "room": null,
			 "questions": [{"text": "120 км / 2 ц = ?", "score": 2, "options": []}, {"text": "x+3=7", "score": 1, "options": ["3", "4"]}]},
			{"assignment_id": "A-2", "kind": "game_level", "title": "Бөмбөгний хурд", "instructions": "", "status": "not_started",
			 "deadline": Time.get_unix_time_from_system() + 86400, "total_score": 0, "score": null, "subject": "physics", "chapter": 1, "room": 2, "questions": []}]}
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(6)
	check(main.rail.buttons.has("assignments"), "rail: 'Bagshiin daalgavar' tovch bii")
	main.rail.navigate.emit("assignments")
	await frames(4)
	var scr = top()
	check(main.current == "assignments" and main.rail.visible, "delgets neegdene, rail haragdana")
	if api != "":
		# ---- online: backend-ees tatna ----
		var t0 := Time.get_ticks_msec()
		while sm.my_assignments().is_empty() and Time.get_ticks_msec() - t0 < 8000:
			await frames(5)
		check(sm.my_assignments().size() == 1, "backend-ees 1 daalgavar tatagdsan")
		await frames(3)
	var items: Array = sm.my_assignments()
	var custom: Dictionary = items.filter(func(a): return a["kind"] == "custom")[0] if not items.filter(func(a): return a["kind"] == "custom").is_empty() else {}
	check(not custom.is_empty() and str(custom).find("\"answer\"") < 0, "zuv hariult togloomd irehgui")
	check(scr.find_child("A_" + custom.get("assignment_id", "?"), true, false) != null, "jagsaaltad daalgavar haragdana")
	scr.selected = custom["assignment_id"]
	scr._refresh()
	await frames(3)
	var le: LineEdit = scr.find_child("Answer_0", true, false)
	check(le != null, "bichih talbar bii")
	le.text = "60 км/ц"
	var choice: Button = null
	for b in scr._detail.find_children("*", "Button", true, false):
		if b.toggle_mode and b.text == "4":
			choice = b
	check(choice != null, "songolttoi asuult tovchtoi")
	choice.button_pressed = true
	check(scr.answers() == ["60 км/ц", "4"], "hariult unshigdana")
	(scr.find_child("Submit", true, false) as Button).pressed.emit()
	await frames(3)
	if api == "":
		check(sm.outbox.size() == 1 and sm.outbox[0]["answers"] == ["60 км/ц", "4"], "internetgui: outbox-d hadgalagdsan")
		check(FileAccess.file_exists(sm.OUTBOX_PATH), "outbox fail-d bichigdsen (app haagdsan ch uldene)")
		check(sm.my_assignments().filter(func(a): return a["assignment_id"] == "A-1")[0]["status"] == "pending", "tuluv: 'Internet orj irehed ilgeegdene'")
		# togloomiin tuvshin -> uruu
		scr.selected = "A-2"
		scr._refresh()
		await frames(3)
		(scr.find_child("Start", true, false) as Button).pressed.emit()
		await frames(4)
		check(main.current != "assignments", "'Ehluuleh' -> uruu/3D lab ruu shiljine (%s)" % main.current)
	else:
		var t1 := Time.get_ticks_msec()
		while not sm.outbox.is_empty() and Time.get_ticks_msec() - t1 < 8000:
			await frames(5)
		check(sm.outbox.is_empty(), "online: hariult serverd ochson (outbox hooson)")
		var t2 := Time.get_ticks_msec()
		while sm.my_assignments()[0]["status"] == "not_submitted" and Time.get_ticks_msec() - t2 < 8000:
			await frames(5)
		var st: String = sm.my_assignments()[0]["status"]
		check(st == "graded" or st == "needs_review", "server-ees tuluv shinechlegdsen: " + st)
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
