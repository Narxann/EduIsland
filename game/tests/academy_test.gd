extends SceneTree
## Shine Akademi aral deer: huuchin tsaiz baihgvi, gvvrnees alhaj tanhim ruu orno, shatnaar galerei, zurag.
var fails := 0
func ok(c: bool, msg: String) -> void:
	print(("PASS " if c else "FAIL ") + msg)
	if not c: fails += 1
func shot(n: String) -> void:
	for i in 10: await process_frame
	await RenderingServer.frame_post_draw
	if DirAccess.dir_exists_absolute("/home/claude/shots/acad"):
		root.get_texture().get_image().save_png("/home/claude/shots/acad/%s.png" % n)
func walk(w, frames: int) -> void:
	Input.action_press("move_forward")
	var last := ""
	for i in frames:
		await physics_frame
		var p = w.player
		for k in p.get_slide_collision_count():
			var c = p.get_slide_collision(k)
			var col = c.get_collider()
			var sh = c.get_collider_shape()
			var n := "%s/%s" % [col.name if col else "-", sh.name if sh else "-"]
			if n != last and c.get_normal().y < 0.7:
				last = n
				print("  hit ", n, " at local ", w.academy.academy.to_local(p.global_position).snapped(Vector3(0.1,0.1,0.1)), " shape_pos ", w.academy.academy.to_local(sh.global_position).snapped(Vector3(0.1,0.1,0.1)) if sh is Node3D else "")
	Input.action_release("move_forward")
func _initialize() -> void:
	create_timer(220).timeout.connect(func(): print("TIMEOUT"); quit(1))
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
	ok(w.academy != null, "academy attached")
	ok(w.scene.find_child("MagicAcademy", true, false) == null, "old KayKit castle removed")
	var A: Node3D = w.academy.academy
	# gvvrnii dergees baruun tiish (fasad ruu) harna
	w.player.global_position = A.to_global(Vector3(0, 0.6, 30))
	w.player.cam_pivot.rotation.y = deg_to_rad(90.0)
	for i in 20: await physics_frame
	ok(w.zone_name(w.player.global_position) == "Академи", "zone name in courtyard")
	await shot("10_courtyard")
	# oргiluuriin ard talaas tanhim ruu
	w.player.global_position = A.to_global(Vector3(0, 0.6, 20))
	w.player.cam_pivot.rotation.y = deg_to_rad(90.0)
	await walk(w, 200)
	var lp: Vector3 = A.to_local(w.player.global_position)
	print("local after walk ", lp)
	ok(lp.z < 8.0, "walked into hall (local z=%.1f)" % lp.z)
	ok(w.academy.inside, "inside -> warm env")
	await shot("11_hall")
	# shat
	w.player.global_position = A.to_global(Vector3(0, 0.6, 1.0))
	w.player.cam_pivot.rotation.y = deg_to_rad(90.0)
	await walk(w, 260)
	lp = A.to_local(w.player.global_position)
	ok(lp.y > 4.5, "stair -> gallery (local y=%.1f)" % lp.y)
	await shot("12_gallery")
	# baruun jigvvr (muzei)
	w.player.global_position = A.to_global(Vector3(-4, 0.6, 1.5))
	w.player.cam_pivot.rotation.y = deg_to_rad(90.0 + 90.0)
	await walk(w, 120)
	lp = A.to_local(w.player.global_position)
	ok(lp.x < -7.0, "walked into museum wing (local x=%.1f)" % lp.x)
	await shot("13_museum")
	# gadnaas
	w.player.global_position = Vector3(16, 0.6, 6)
	w.player.cam_pivot.rotation.y = deg_to_rad(70.0)
	for i in 30: await physics_frame
	await shot("14_island_view")
	print("ACADEMY TEST fails=", fails)
	quit(fails)
