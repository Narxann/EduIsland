extends SceneTree
## Shireenii gorim (v3): suuh, dar -> av, dar -> tav, soli, asaah -> asuult avtomat
var fails := 0


func check(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c:
		fails += 1


func shot(n: String, out: String) -> void:
	for i in 25: await process_frame
	root.get_texture().get_image().save_png(out + "/" + n + ".png")


func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	root.get_node("/root/GameState").add_profile("Test", "")
	main.show_screen("world3d", {})
	for i in 20: await process_frame
	for c in main.get_children():
		if c.name == "CoachTour" or (c.get_script() and str(c.get_script().resource_path).contains("intro_story")):
			c.queue_free()
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var st = w.scene.find_children("Station_circuit_1", "", true, false)[0]
	w.travel_to_station(st)
	for i in 60: await physics_frame
	var b = w.scene.find_children("Bench_circuit_1", "", true, false)[0]
	check(not ("plastic" in b.cfg["parts"]), "huvantsar savaa bhgui")
	await shot("b0_near", out)
	b.enter_bench()
	await shot("b1_seated", out)
	check(b.seated and w.card.visible and w.bench_mode, "shireend suulaa, kart neelttei, HUD nuugdsan")
	var tile := func(k):
		for t in b._tiles:
			if t.get_meta("kind") == k and b._slot_of_tile(t) == "":
				return t
		return null
	var sp := func(key):
		for s in b.SOCKETS:
			if s[0] == key:
				return b._cam.unproject_position(b.to_global(s[1]))
	# buruu: ehleed ampermetr-iig A ruu
	b.click_at(b._cam.unproject_position(tile.call("ammeter").global_position))
	check(b._held != null and b._held.get_meta("kind") == "ammeter", "dar -> ampermetr gart")
	b._mouse = sp.call("B") + Vector2(-60, 40)
	await shot("b2_holding", out)
	b.click_at(sp.call("A"))
	check(b.kind_at("A") == "ammeter", "A-d tavisan")
	# soli: untraalga avaad A deer dar -> ampermetr gart orno
	b.click_at(b._cam.unproject_position(tile.call("switch").global_position))
	b.click_at(sp.call("A"))
	check(b.kind_at("A") == "switch" and b._held and b._held.get_meta("kind") == "ammeter", "solih: switch A, ampermetr gart")
	b.click_at(sp.call("M"))
	b.click_at(b._cam.unproject_position(tile.call("r9").global_position))
	b.click_at(sp.call("B"))
	check(b.kind_at("M") == "ammeter" and b.kind_at("B") == "r9", "M, B tavigdsan")
	await shot("b3_built", out)
	b.click_at(sp.call("A"))   # untraalga asaah
	await process_frame
	check(b.state.get("closed", false), "helhee bitvv")
	var has_q := false
	for l in w.card.find_children("*", "Label", true, false):
		if str(l.text).contains("Амперметр хэд заах"):
			has_q = true
	check(has_q, "asuult avtomat garsan")
	await shot("b4_question", out)
	b.exit_bench()
	await process_frame
	check(not b.seated and not w.bench_mode and not w.player.controls_locked, "shireenees garlaa")
	print("FAIL: ", fails)
	quit()
