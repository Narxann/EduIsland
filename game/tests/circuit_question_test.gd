extends SceneTree
## Helhee bitvvleh -> station-ii asuult AVTOMAT garch ireh eseh (2026-12-25 hereglegchiin aldaa)
var fails := 0


func check(c: bool, m: String) -> void:
	print(("  ok   " if c else "  FAIL ") + m)
	if not c:
		fails += 1


func _initialize() -> void:
	await process_frame
	root.get_node("/root/SaveManager").reset_all()
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	root.get_node("/root/GameState").add_profile("Test", "")
	main.show_screen("world3d", {})
	for i in 30: await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var benches: Array = []
	for n in w.scene.find_children("*", "", true, false):
		if n.has_method("open_card") and "station_id" in n and str(n.station_id) == "circuit_1":
			benches.append(n)
	check(benches.size() == 1, "circuit_1 bench oldloo")
	var b = benches[0]
	var p = w.player
	var tile_of := func(kind):
		for t in b._tiles:
			if t.get_meta("kind") == kind:
				return t
		return null
	for pair in [["switch", "A"], ["ammeter", "M"], ["r9", "B"]]:
		b.pick_part(p, tile_of.call(pair[0]))
		b.place_part(p, pair[1])
	check(not w.card.visible or not str(w.card).is_empty(), "helhee dutuu")
	b.toggle_switch()
	await process_frame
	check(b.state.get("closed", false), "helhee bitvv")
	check(w.card.visible, "kart avtomat neegdsen")
	var has_q := false
	for l in w.card.find_children("*", "Label", true, false):
		if str(l.text).contains("Амперметр хэд заах"):
			has_q = true
	check(has_q, "asuult kart deer garsan")
	print("FAIL: ", fails)
	quit()
