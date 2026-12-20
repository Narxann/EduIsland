extends SceneTree
## Shine huvilbar shalgah: server-iin code ih bol banner garna, ijil/baga bol garahgvi.
var fails := 0
func check(c: bool, msg: String) -> void:
	print(("  OK   " if c else "  FAIL ") + msg)
	if not c: fails += 1
func _initialize() -> void:
	await process_frame
	var sm = root.get_node("/root/SyncManager")
	var gs = root.get_node("/root/GameState")
	root.get_node("/root/SaveManager").reset_all()
	gs.add_profile("Тест", "8А")
	gs.avatar()["tour_done"] = true
	gs.avatar()["intro_done"] = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	sm.handle_version({"version_code": sm.APP_VERSION_CODE, "version_name": "1.0.0", "url": "https://x"})
	await process_frame
	check(main.find_child("UpdateBanner", false, false) == null, "ijil huvilbar -> banner garahgvi")
	sm.handle_version({"version_code": sm.APP_VERSION_CODE + 1, "version_name": "1.0.1", "url": ""})
	await process_frame
	check(main.find_child("UpdateBanner", false, false) == null, "url hooson -> banner garahgvi")
	sm.handle_version({"version_code": sm.APP_VERSION_CODE + 1, "version_name": "1.0.1", "url": "https://x"})
	await process_frame
	var b = main.find_child("UpdateBanner", false, false)
	check(b != null, "shine huvilbar -> banner garna")
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	var code := -1
	for sec in cfg.get_sections():
		if cfg.get_value(sec, "platform", "") == "Android":
			code = int(cfg.get_value(sec + ".options", "version/code", -1))
	check(code == sm.APP_VERSION_CODE, "export_presets version/code (%d) == APP_VERSION_CODE (%d)" % [code, sm.APP_VERSION_CODE])
	# intro: profile bvrt neg udaa
	var intro = load("res://ui/hud/intro_story.gd")   # autoload-iin daraa achaalna
	gs.add_profile("Шинэ", "8А")
	check(intro.should_show(), "shine profile -> tanilsuulga garna")
	gs.avatar()["intro_done"] = true
	check(not intro.should_show(), "vzsenii daraa dahin garahgvi")
	print("FAIL: ", fails)
	quit(fails)
