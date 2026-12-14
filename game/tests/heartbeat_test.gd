extends SceneTree
## Heartbeat: EDU_API, EDU_CLASS, EDU_STUDENT env-tei bol jinhene backend ruu ilgeene.
## Env-gui bol local- kodtoi profile heartbeat ilgeehgui gedgiig shalgana.
var fails := 0
func check(c: bool, m: String) -> void:
	print(("  OK   " if c else "  FAIL ") + m)
	if not c: fails += 1
func frames(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	create_timer(60).timeout.connect(quit)
	await process_frame
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SyncManager")
	var api := OS.get_environment("EDU_API")
	gs.add_profile("Тест", "8А")
	sm.heartbeat()
	check(sm._session.is_empty(), "local- kodtoi (serverd burtgegdeegui) profile heartbeat ilgeehgui")
	if api == "":
		print("\nFAIL: %d" % fails)
		quit(1 if fails > 0 else 0)
		return
	sm.api_base = api
	var p: Dictionary = gs.profile()
	p["student_code"] = OS.get_environment("EDU_STUDENT")
	p["class_code"] = OS.get_environment("EDU_CLASS")
	sm.heartbeat()
	check(not sm._session.is_empty(), "session uusgej heartbeat ilgeesen")
	var t0 := Time.get_ticks_msec()
	while sm._hhttp.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED and Time.get_ticks_msec() - t0 < 5000:
		await frames(5)
	OS.execute("touch", ["/tmp/hb_active"])
	# python tal shalgaj duusahyg huleene
	t0 = Time.get_ticks_msec()
	while not FileAccess.file_exists("/tmp/hb_checked") and Time.get_ticks_msec() - t0 < 15000:
		await frames(10)
	sm._notification(NOTIFICATION_APPLICATION_PAUSED)
	check(sm._paused, "ard garahad (pause) 'ended' ilgeene")
	t0 = Time.get_ticks_msec()
	while sm._hhttp.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED and Time.get_ticks_msec() - t0 < 5000:
		await frames(5)
	await frames(20)
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)
