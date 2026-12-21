extends SceneTree
## Offline -> online sync (jinhene togloomyn SyncManager): suragch internetgvi 3 dasgal, 1 tuslamj hiine
## -> event daraalald hadgalagdana -> internet orj irehed ilgeegdej, bagshiin API-d haragdana.
## Ajilluulah: EDU_API=http://localhost:8811 EDU_CLASS=8Т-8180 EDU_TEACHER=<teacher_token> godot --headless -s res://tests/offline_sync_test.gd
var fails := 0
func check(c: bool, m: String) -> void:
	print(("  OK   " if c else "  FAIL ") + m)
	if not c: fails += 1
func wait_for(cb: Callable, ms := 10000) -> void:
	var t := Time.get_ticks_msec()
	while not cb.call() and Time.get_ticks_msec() - t < ms:
		await process_frame
func _initialize() -> void:
	await process_frame
	var api := OS.get_environment("EDU_API")
	var cls := OS.get_environment("EDU_CLASS")
	var tt := OS.get_environment("EDU_TEACHER")
	if api == "" or cls == "" or tt == "":
		print("EDU_API, EDU_CLASS, EDU_TEACHER env heregtei"); quit(1); return
	var sm = root.get_node("/root/SyncManager")
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	# omnoh testiin vldegdel event-iig tseverlene (queue_park_test parked event vldeedeg)
	sm.queue.clear(); sm.parked.clear(); sm._save()
	gs.add_profile("Жинхэнэ Од", cls)
	# 1) OFFLINE: server ruu hvrehgvi hayag
	sm.api_base = "http://127.0.0.1:9"
	var q := {"qid": "mat-3-201", "difficulty": 1}
	sm.log_attempt(q, "math", 3, 2, "Математик VIII: Пифагорын теорем", 2, 1, 41.0)
	sm.log_attempt({"qid": "mat-3-202", "difficulty": 2}, "math", 3, 2, "Математик VIII: Пифагорын теорем", 0, 0, 22.5)
	sm.log_attempt({"qid": "phy-1-101", "difficulty": 1}, "physics", 1, 1, "Физик VIII: Хурд", 1, 0, 30.0)
	sm.log_help_request("math", 3, 2, "mat-3-202")
	sm.try_sync()
	await wait_for(func(): return not sm._busy, 8000)   # offline huselt aldaa ogtol hvleene
	check(sm.pending() == 4, "internetgvi: 4 event daraalald hadgalagdsan (pending=%d)" % sm.pending())
	# 2) ONLINE
	sm.api_base = api
	sm.try_sync()
	await wait_for(func(): return sm.pending() == 0, 15000)
	check(sm.pending() == 0, "internet orj ireh: daraalal hooson bolson")
	var code: String = gs.profile().get("student_code", "")
	check(code.begins_with("S-"), "server suragchiin kod ogson: " + code)
	sm.heartbeat("active")
	for i in 60: await process_frame
	# 3) BAGSHIIN TALAAS shalgah (HTTP)
	var http := HTTPRequest.new()
	root.add_child(http)
	http.request(api + "/teacher/classes/%s/classroom" % cls.uri_encode(), ["Authorization: Bearer " + tt])
	var res = await http.request_completed
	var d = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	var me = null
	for s in d.get("students", []):
		if s.get("student_code") == code: me = s
	check(me != null, "bagshiin virtual angid 'Жинхэнэ Од' haragdana")
	if me:
		check(int(me.get("attempts", 0)) == 3, "3 dasgal bagshid ochson (attempts=%s)" % me.get("attempts"))
		check(int(me.get("open_help_requests", 0)) == 1, "tuslamj hvselt bagshid ochson")
		check(str(me.get("presence", {}).get("status", "")) in ["active", "idle", "online"], "online temdeg (heartbeat): %s" % me.get("presence", {}).get("status"))
	print("FAIL: ", fails)
	quit(fails)
