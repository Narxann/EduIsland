extends SceneTree
## Akademi bvs: oroh, alhah (collision), zurag, garah. xvfb-tei ajilluulna.
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c: fails += 1
func shot(n: String) -> void:
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	if DirAccess.dir_exists_absolute("/home/claude/shots/acad"):
		root.get_texture().get_image().save_png("/home/claude/shots/acad/%s.png" % n)
func _initialize() -> void:
	create_timer(200).timeout.connect(func(): print("TIMEOUT"); quit(1))
	await process_frame
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тест", "8А"); gs.avatar()["tour_done"] = true
	gs.set_char("Narnaa")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_screen("world3d", {"spawn": "academy"})
	for i in 40: await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	ok(w.academy != null, "academy zone attached")
	# tsaizni dergeh oroh tseg
	w.player.global_position = AcademyZone.CASTLE + Vector3(6, 0.5, 0)
	for i in 10: await physics_frame
	await process_frame
	ok(w.current != null and w.current.prompt_text(w.player) == "Академид орох", "enter prompt near castle")
	w.do_interact()
	for i in 50: await physics_frame
	await process_frame
	var p: Vector3 = w.player.global_position
	ok(w.academy.inside and w.academy.academy.visible, "inside academy, visible")
	ok(absf(p.y) < 1.0, "standing on courtyard y=%.2f" % p.y)
	ok(w.zone_name(p) == "Академи", "zone name")
	await shot("01_arrive")
	# hoid ruu alhaj tanhim ruu orno (oгiluuriin ard talaas)
	w.player.global_position = AcademyZone.ORIGIN + Vector3(0, 0.4, 21.0)
	w.player.cam_pivot.rotation.y = 0.0
	Input.action_press("move_forward")
	for i in 420: await physics_frame
	p = w.player.global_position
	print("after walk ", p - AcademyZone.ORIGIN)
	ok(p.z - AcademyZone.ORIGIN.z < 8.0, "walked into hall z=%.1f" % (p.z - AcademyZone.ORIGIN.z))
	ok(absf(p.y) < 1.0 or p.y > 5.0, "not fallen y=%.2f" % p.y)
	Input.action_release("move_forward")
	await shot("02_hall")
	# shatnaar galerei ruu
	w.player.global_position = AcademyZone.ORIGIN + Vector3(0, 0.4, 1.5)
	w.player.cam_pivot.rotation.y = 0.0
	Input.action_press("move_forward")
	for i in 300: await physics_frame
	p = w.player.global_position
	Input.action_release("move_forward")
	ok(p.y > 4.5, "climbed stair to gallery y=%.2f" % p.y)
	await shot("03_gallery")
	# garah
	w.academy.go_out()
	for i in 50: await physics_frame
	await process_frame
	ok(not w.academy.inside and not w.academy.academy.visible, "back on island")
	await shot("04_back")
	print("ACADEMY TEST fails=", fails)
	quit(fails)
