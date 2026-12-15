extends SceneTree
## Angid elselt (Phase 6): ehnii sync -> "pending" (bagsh batlahyg huleene), heartbeat/daalgavar ilgeehgui,
## bagsh batalsny daraa (python /tmp/enr_approved) -> "active". EDU_API, EDU_CLASS env shaardlagatai.
var main
var fails := 0
func check(c: bool, m: String) -> void:
	print(("  OK   " if c else "  FAIL ") + m)
	if not c: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame
func wait_for(cb: Callable, ms := 8000) -> void:
	var t0 := Time.get_ticks_msec()
	while not cb.call() and Time.get_ticks_msec() - t0 < ms:
		await frames(5)

func _initialize() -> void:
	create_timer(90).timeout.connect(quit)
	await process_frame
	var api := OS.get_environment("EDU_API")
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SyncManager")
	sm.api_base = api
	sm.queue = []   # umnuh testuudiin uldegdel event
	sm.outbox = []
	gs.add_profile("Анар", OS.get_environment("EDU_CLASS"))
	var p: Dictionary = gs.profile()
	p["avatar"] = {"tour_done": true}
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames(4)
	var toasts := []
	sm.enrollment_changed.connect(func(s): toasts.append(s))
	sm.log_attempt({"qid": "phy-1-001", "difficulty": 1}, "physics", 1, 2, "2.1", 0, 0, 12.0)
	await wait_for(func(): return sm.enrollment() == "pending" and sm.queue.is_empty())
	check(sm.enrollment() == "pending", "ehnii sync: bagsh batlahyg huleej baina (pending)")
	check(sm.queue.is_empty(), "pending uyed ch dasgal serverd hadgalagdsan (queue hooson)")
	check(not str(gs.profile()["student_code"]).begins_with("local-"), "server jinhene kod ugsun")
	check(toasts == ["pending"], "neg udaa medegdel (toast) garsan")
	check(not sm.can_fetch_assignments(), "pending: daalgavar tatahgui")
	sm._session = {}
	sm.heartbeat()
	check(sm._session.is_empty(), "pending: heartbeat ilgeehgui")
	main.rail.navigate.emit("assignments")
	await frames(4)
	var empty = main._content.get_child(main._content.get_child_count() - 1).find_child("Empty", true, false)
	check(empty != null and str(empty.text).find("хүлээж") >= 0, "daalgavriin delgets: 'Bagsh batlahyg huleej baina'")
	OS.execute("sh", ["-c", "echo %s > /tmp/enr_code" % gs.profile()["student_code"]])
	await wait_for(func(): return FileAccess.file_exists("/tmp/enr_approved"), 20000)
	sm.log_attempt({"qid": "phy-1-002", "difficulty": 1}, "physics", 1, 2, "2.1", 1, 0, 9.0)
	await wait_for(func(): return sm.enrollment() == "active")
	check(sm.enrollment() == "active" and toasts.back() == "active", "bagsh batalsny daraa: active + medegdel")
	check(sm.can_fetch_assignments(), "active: daalgavar tatna")
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
