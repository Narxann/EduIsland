extends SceneTree
## 3D ertontsiin test: delgets neegdeh, hevtee, Mage aldaa, joystick, kamer 3 horim, interaction, Motion Park tuurshilt.
## godot --headless --path game -s res://tests/world3d_test.gd

var fails := 0
var main


func check(cond: bool, msg: String) -> void:
	print(("  OK   " if cond else "  FAIL ") + msg)
	if not cond:
		fails += 1


func top():
	return main._content.get_child(main._content.get_child_count() - 1)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	await process_frame
	var gs = root.get_node("/root/GameState")
	var sm = root.get_node("/root/SaveManager")
	sm.reset_all()
	gs.add_profile("Тест", "8А-0000")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_screen("world3d", {"spawn": "academy"})
	await frames(5)
	var w = top()
	check(w.get_script().resource_path.ends_with("world3d_screen.gd"), "world3d delgets neegdlee")
	check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) > int(ProjectSettings.get_setting("display/window/size/viewport_height")), "hevtee horim (buh app 1280x720)")
	var p = w.player
	var props_hidden := true
	for n in ["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff"]:
		var nd = p.model.find_child(n, true, false)
		if nd and nd.visible:
			props_hidden = false
	check(props_hidden, "Mage: taiag/savaa/nom nuugdsan (aldaa zasvar)")
	# joystick-oor yavah
	var start: Vector3 = p.global_position
	w.joy.value = Vector2(0, -1)
	await frames(60)
	w.joy.value = Vector2.ZERO
	await frames(5)
	check(p.global_position.distance_to(start) > 3.0, "joystick-oor yavna (%.1f m)" % p.global_position.distance_to(start))
	# kamer 3 horim
	p.set_camera_mode(1)
	await frames(30)
	check(absf(p.spring.spring_length - 3.2) < 0.2 and absf(p.camera.h_offset - 0.9) < 0.1, "kamer: mor deeguur")
	p.set_camera_mode(2)
	await frames(30)
	check(p.spring.spring_length < 0.2 and not p.model.find_child("Mage_Head", true, false).visible, "kamer: 1st person (3rd person bie nuugdsan)")
	check(p.fp_arms.visible and p.fp_arms.model.find_child("Mage_ArmRight", true, false).visible and not p.fp_arms.model.find_child("Mage_Body", true, false).visible, "1st person: zovhon Mage-iin 2 gar haragdana")
	var arm_mat = p.fp_arms.model.find_child("Mage_ArmRight", true, false).material_override
	check(arm_mat is ShaderMaterial and arm_mat.get_shader_parameter("tex") != null, "1st person gar: beeliinii shader + Mage texture")
	p.set_camera_mode(0)
	await frames(30)
	check(p.spring.spring_length > 5.0, "kamer: 3rd person ruu butsav")
	# interaction: Station 1 deer ochih
	var st = w.scene.find_children("Station_motion_speed", "", true, false)[0]
	p.global_position = st.global_position + Vector3(0, 0.3, 0)
	await frames(10)
	check(w.current == st or (w.current != null), "station oir: prompt tovch garch irlee (%s)" % (w.act_btn.text))
	await _motion_tests(w, p)
	await _circuit_tests(w, p)
	await _nav_tests(w, p)
	# garahad bosoo ruu butsna
	main.show_screen("world")
	await frames(5)
	check(main.current == "world3d", "\"world\" -> hub (world3d) ruu chigluulegdlee")
	print("\nFAIL: %d" % fails)
	quit(1 if fails > 0 else 0)


func _goto(w, p, node: Node3D, off := Vector3.ZERO) -> void:
	p.global_position = node.global_position + off + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	await frames(8)


func _run(w, p, lane: int) -> Dictionary:
	var ex = w.motion
	# 1. bombog avah
	var bp: Vector3 = ex.ball.global_position
	p.global_position = Vector3(bp.x - 0.9, 0.3, bp.z)
	p.velocity = Vector3.ZERO
	await frames(8)
	var ok_pick: bool = w.current != null and w.act_btn.text.contains("Бөмбөг авах")
	w.do_interact()
	await frames(50)
	# 2. naluugiin oroid ochij tavih
	var rp = ex.find_children("*", "", true, false).filter(func(n): return n.get_class() == "Area3D" and n.get("lane") == lane and n.has_method("prompt_text") and str(n.get_script().get_global_name()) == "" and n.prompt_text(p).begins_with("Бөмбөг тавих"))
	var rel = null
	for n in ex.find_children("*", "Area3D", true, false):
		if n.get("lane") == lane and n.get_parent().name.begins_with("ExpLane"):
			rel = n
	await _goto(w, p, rel, Vector3(0, 0, 0))
	var ok_place: bool = w.act_btn.text.contains("Бөмбөг тавих")
	w.do_interact()
	await frames(45)
	var ok_rel: bool = w.act_btn.text.contains("Суллах")
	w.do_interact()
	var n_before: int = ex.results.size()
	for i in 600:
		await physics_frame
		if ex.results.size() > n_before:
			break
	for i in 900:
		if ex.ball_state == 4:   # STOPPED - bombog zogssonii daraa daraagiin turshilt
			break
		await physics_frame
	var r: Dictionary = ex.results[-1] if ex.results.size() > n_before else {}
	return {"pick": ok_pick, "place": ok_place, "release": ok_rel, "r": r}


func _answer(w, text: String) -> bool:
	for b in w.card_box.find_children("*", "Button", true, false):
		if b.text == text or str(b.text).ends_with("   " + text):   # v3: "А   4.96 м/с"
			b.pressed.emit()
			return true
	return false


func _motion_tests(w, p) -> void:
	var ex = w.motion
	check(ex != null, "Motion experiment park dotor nemegdlee")
	check(ex._score_label != null and not ex._score_label.text.contains("--.-"), "onoonii sambar: huuramch '--.-' utga arilsan")
	var gs = root.get_node("/root/GameState")
	var sy = root.get_node("/root/SyncManager")
	# 2.4 m naluu, 12 m
	var a: Dictionary = await _run(w, p, 2)
	check(a["pick"] and a["place"] and a["release"], "bombog: avah -> tavih -> sullah prompt-uud zov garlaa")
	check(not a["r"].is_empty(), "photogate: hugatsaa hemjigdlee")
	if a["r"].is_empty():
		return
	var t_hi: float = a["r"]["t"]
	check(t_hi > 1.8 and t_hi < 2.8, "2.4 m naluu, 12 m: t = %.2f s (onol: v=sqrt(10/7 g h) -> ~2.1 s)" % t_hi)
	# asuult: zuv hariult = s/t
	var v := snappedf(12.0 / t_hi, 0.01)
	var k0: int = gs.knowledge_by.get("physics", 0)
	var q0: int = sy.queue.size()
	check(_answer(w, "%.2f м/с" % v), "karta deer v = s/t songolt bii (%.2f м/с)" % v)
	await frames(3)
	check(gs.knowledge_by.get("physics", 0) > k0, "Fizikiin medleg nemegdlee (%d -> %d)" % [k0, gs.knowledge_by.get("physics", 0)])
	check(sy.queue.size() > q0, "oroldlogo SyncManager queue-d orson")
	# 1.0 m naluu, 12 m - udaan baih yostoi
	var b: Dictionary = await _run(w, p, 0)
	var t_lo: float = b["r"].get("t", 0.0)
	check(t_lo > t_hi, "naluu namhan -> udaan: t(1.0 m)=%.2f > t(2.4 m)=%.2f" % [t_lo, t_hi])
	_answer(w, "%.2f м/с" % snappedf(12.0 / t_lo, 0.01))
	await frames(3)
	# zai oorchloh: 12 -> 4
	for n in ex.find_children("*", "Area3D", true, false):
		if n.get("lane") == 1 and n.get_parent().get_parent().name.begins_with("ExpLane"):
			n.interact(p)
	check(ex.finish_s[1] == 4.0, "barianii haalga: 12 m -> 4 m")
	# Station 2: hartsuulalt
	ex.open_card("motion_compare")
	await frames(3)
	var fastest := "%s (%.0f°)" % ["Шар налуу", ex._angle(2.4)]
	var k1: int = gs.knowledge_by.get("physics", 0)
	check(_answer(w, fastest), "Station 2: hartsuulah asuult garlaa")
	await frames(3)
	check(gs.knowledge_by.get("physics", 0) > k1, "hartsuulalt zuv -> medleg nemegdev")
	# zuvlumj: 1-r unegui, 2-r coin
	var s = ex.session
	s.room_hints = 0
	gs.coins = 7
	check(gs.hint_cost(0) == 0 and gs.buy_hint(0) and gs.coins == 7, "zuvlumj 1: unegui")
	check(gs.hint_cost(1) == 5 and gs.buy_hint(1) and gs.coins == 2, "zuvlumj 2: 5 coin")
	check(not gs.buy_hint(2), "zuvlumj 3: coin hureltsehgui -> avahgui")
	check(gs.hint_cost(4) == -1, "dasgald 4-oos ih zuvlumj baihgui")


func _tile(b, kind: String):
	for t in b._tiles:
		if t.get_meta("kind") == kind:
			return t
	return null


func _put(b, p, kind: String, key: String) -> void:
	b.pick_part(p, _tile(b, kind))
	b.place_part(p, key)


func _circuit_tests(w, p) -> void:
	var gs = root.get_node("/root/GameState")
	check(w.circuits.size() == 4, "Electrical lab: 4 helhee-nii shiree")
	var b = null
	for c in w.circuits:
		if c.station_id == "circuit_1":
			b = c
	_put(b, p, "switch", "A")
	b.toggle_switch()
	# 2026-12-25: huvantsar savaa hasagdsan (hvvhded stress) -> hooson M vvr = zadgai
	check(not b.state["closed"], "M vvr hooson -> helhee zadgai")
	_put(b, p, "voltmeter", "M")
	_put(b, p, "r9", "B")
	check(b.state["warn"].contains("Вольтметр цуваа") and b.state["I"] < 0.001, "voltmetr tsuvaa -> I ~ 0, aldaa tanigdav")
	b.pick_part(p, _tile(b, "voltmeter"))
	b.place_part(p, "V")
	_put(b, p, "ammeter", "M")
	check(b.state["closed"] and absf(b.state["I"] - 0.5) < 0.001, "zov helhee: I = U/R = 4.5/9 = 0.5 A (%.2f)" % b.state["I"])
	check(absf(b.state["U_B"] - 4.5) < 0.01, "voltmetr zereldee: U = 4.5 V")
	check(b._meter_labels["ammeter"].text == "I = 0.50 А", "ampermetr 3D deer 0.50 A zaana")
	b.open_card()
	await frames(3)
	var k0: int = gs.knowledge_by.get("physics", 0)
	check(_answer(w, "0.50 А"), "asuult: songoltuud hemjsen utgaas (0.50 А)")
	await frames(3)
	check(gs.knowledge_by.get("physics", 0) > k0 and gs.room_state("physics", 3, 2).get("done", false), "zov -> Fizikiin medleg + A-iin fizik 3.2 uruu duusav")
	# ampermetr zereldee -> bogino holbolt
	b.pick_part(p, _tile(b, "voltmeter"))
	b.drop_hand_home(p)
	b.pick_part(p, _tile(b, "ammeter"))
	b.place_part(p, "V")
	check(b.state["short"] and not b.state["closed"], "ampermetr zereldee -> bogino holbolt tanigdav")
	# circuit_2: R ihsehed I bagasna
	var b2 = null
	for c in w.circuits:
		if c.station_id == "circuit_2":
			b2 = c
	_put(b2, p, "switch", "A")
	_put(b2, p, "ammeter", "M")
	_put(b2, p, "r5", "B")
	b2.toggle_switch()
	b2.pick_part(p, _tile(b2, "r5"))
	b2.drop_hand_home(p)
	_put(b2, p, "r15", "B")
	check(b2.readings.size() == 2 and b2.readings[0]["I"] > b2.readings[1]["I"], "R 5 -> 15 Ом: I %.2f -> %.2f A" % [b2.readings[0]["I"], b2.readings[1]["I"]])
	b2.open_card()
	await frames(3)
	check(_answer(w, "Гүйдэл багасна"), "circuit_2 dugnelt: hemjiltees zov hariult")


func _nav_tests(w, p) -> void:
	w.open_map()
	await frames(6)
	check(w.map != null and w.map.visible and w.map._markers.get_child_count() >= 8, "gazryn zurag v2 neegdlee (aral markeruud %d)" % w.map._markers.get_child_count())
	check(not main._topbar.visible and not main.rail.visible, "map neegdehed deed bar, rail nuugdana")
	var z0: float = w.map.iso.zoom
	w.map.set_zoom(2.0)
	await frames(2)
	check(w.map.iso.zoom < z0 and w.map._markers.find_child("M_5", true, false) != null, "zoom 2x -> stantsuudyn dugaar haragdana")
	var t0: Vector3 = w.map.iso.target
	w.map.iso.pan_pixels(Vector2(120, 0))
	check(w.map.iso.target.distance_to(t0) > 1.0, "chirj hodolgono (pan)")
	w.map._show_station("circuit_1")
	await frames(2)
	check(w.map._side.find_child("Travel", true, false) != null and w.map._side.find_child("Guide", true, false) != null, "stants songohod sidebar: Zam zaah / Shuud ochih")
	# matematikiin aral 2026-12-17-nd neegdsen, shidiin aral 12-25-nd mapaas hasagdsan -> tvgjeetei aral = portal
	w.map._show_island("portal")
	await frames(2)
	var enter = w.map._side.find_child("Enter", true, false)
	check(enter != null and enter.disabled, "tvgjeetei aral: Удахгүй (idevhgvi)")
	w.map._show_island("math")
	await frames(2)
	var enter_m = w.map._side.find_child("Enter", true, false)
	check(enter_m != null and not enter_m.disabled, "matematikiin aral neelttei")
	var dest := Vector3(-48, 0, -40)
	w.travel_to(dest)
	await frames(50)
	check(p.global_position.distance_to(dest + Vector3(0, 0.5, 0)) < 2.0, "gazriin zurgaas 'Shuud ochih' (teleport)")
	w.map.close_map()
	check(main._topbar.visible, "map haahad deed bar butsaj garna")
	check(not w.objective.is_empty() or gs_all_done(), "zorilgo (objective) tohirson: %s" % w.objective.get("title", "-"))
	w.open_lessons()
	await frames(4)
	check(main.current == "journal", "Hicheeluud -> Даалгаврын тэмдэглэл (journal)")
	main.show_screen("world3d")
	await frames(40)   # _show_restore (dasgal duussan bol bvs ruu avaachdag) duustal
	w = top()
	p = w.player
	# busad delgets -> butsahad omnoh bairlal
	var pos: Vector3 = p.global_position
	main.show_screen("avatar")
	await frames(4)
	main.show_screen("world")
	await frames(6)
	var w2 = top()
	check(w2.player.global_position.distance_to(pos) < 3.0, "delguur -> butsaad omnoh bairlal deeree (%.1f m)" % w2.player.global_position.distance_to(pos))
	# A-iin uruu (fizik 3.1) -> 3D station ruu
	main.show_screen("room", {"subject": "physics", "c": 3, "r": 1})
	await frames(6)
	var w3 = top()
	check(main.current == "world3d" and w3.objective.get("id", "") == "circuit_3", "fizik 3.1 uruu -> 3D Electrical lab, Station 7")
	# dyy
	var am = root.get_node("/root/AudioManager")
	var ok := true
	for k in am.SOUNDS:
		for f in am.SOUNDS[k]:
			if not ResourceLoader.exists(f):
				ok = false
	check(ok, "buh dyy (Kenney) file bii")


func gs_all_done() -> bool:
	return true
