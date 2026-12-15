extends SceneTree
## Offline daraalal gatsahgui: buruu angiin (404) event-uud parked ruu orj,
## busad suragchiin event-uud urgeljlen ilgeegdene. EDU_API, EDU_CLASS env shaardlagatai.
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

func ev(code: String, cls: String, i: int) -> Dictionary:
	return {"type": "attempt", "qid": "phy-1-00%d" % i, "subject": "physics", "chapter": 1, "room": 1,
		"skill_id": "1.1", "difficulty": 1, "correct": true, "attempts": 1, "hints_used": 0, "sec": 5.0,
		"student_code": code, "class_code": cls, "nickname": "Тест",
		"event_id": "%s-%d-%d" % [code, Time.get_ticks_usec(), i], "ts": Time.get_unix_time_from_system()}

func _initialize() -> void:
	create_timer(60).timeout.connect(quit)
	await process_frame
	root.get_node("/root/SaveManager").reset_all()
	var sm = root.get_node("/root/SyncManager")
	sm.api_base = OS.get_environment("EDU_API")
	sm._http.cancel_request()   # autoload ehleh uyed default api ruu yavsan huselt
	sm._busy = false
	sm.outbox = []
	sm.parked = []
	# A: ustsan/buruu angi (eheend), B: zuv angi (daraa ni)
	sm.queue = [ev("local-a1", "8Z-0000", 1), ev("local-a1", "8Z-0000", 2), ev("local-b1", OS.get_environment("EDU_CLASS"), 3)]
	sm._save()
	sm.try_sync()
	await wait_for(func(): return sm.queue.is_empty(), 20000)
	check(sm.queue.is_empty(), "daraalal gatsaagui: B-giin event ilgeegdsen")
	check(sm.parked.size() == 2, "buruu angiin 2 event parked-d hadgalagdsan (ustaagui)")
	var pk = JSON.parse_string(FileAccess.get_file_as_string("user://queue_parked.json"))
	check(pk is Array and pk.size() == 2, "parked file-d bichigdsen")
	check(sm.online, "server holbogdson gej tootsogdson")
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
