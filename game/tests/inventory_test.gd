extends SceneTree
## Dvr, tsvnh, delgvvr: GameState (UI v2). Huuchin save achaalagdah eseh.
var fails := 0
func ok(c: bool, m: String) -> void:
	print(("OK   " if c else "FAIL ") + m)
	if not c: fails += 1

func _initialize() -> void:
	await process_frame
	var sm = root.get_node("/root/SaveManager")
	var gs = root.get_node("/root/GameState")
	sm.reset_all()
	gs.add_profile("Тест", "8А")
	# huuchin save: avatar-d chars/items/equip baihgvi
	var av: Dictionary = gs.avatar()
	av.erase("chars"); av.erase("items"); av.erase("equip"); av.erase("char")
	ok(gs.active_char() == "Mage", "huuchin save -> Mage idevhtei")
	ok(gs.char_state("Knight") == "poor", "coin baihgvi -> poor")
	ok(gs.char_state("Rogue") == "locked", "Rogue tvvshin 3 hvrtel tvgjee")
	ok(gs.inv_state("lantern") == "owned", "dengvv ehnees")
	ok(gs.inv_state("compass") == "earn", "zvg zaagch oldoogvi")
	gs.coins = 1000
	ok(gs.buy_char("Knight") and gs.coins == 700, "Knight 300-aar avsan")
	ok(not gs.buy_char("Knight"), "dahin avahgvi")
	ok(gs.set_char("Knight") and gs.active_char() == "Knight", "Knight songoson")
	ok(not gs.set_char("Barbarian"), "avaagvi dvr songogdohgvi")
	ok(gs.buy_item("cape_storm") and gs.coins == 580, "nomrog 120")
	gs.toggle_equip("cape_storm")
	ok(gs.equipped("cape") == "cape_storm", "tonoglogdson")
	gs.mark_station_done("motion_speed")
	ok(gs.inv_state("compass") == "owned", "1 stants -> zvg zaagch")
	gs.knowledge = 10
	ok(gs.char_state("Rogue") == "owned", "tvvshin 3 -> Rogue")
	# hadgalaad dahin achaalah
	sm.save_profiles(); sm.save_progress()
	var pid: String = gs.current_id
	gs.switch_profile(pid)
	ok(gs.active_char() == "Knight" and gs.equipped("cape") == "cape_storm" and gs.coins == 580, "hadgalsnii daraa hevereeree")
	print("FAIL: ", fails)
	quit()
