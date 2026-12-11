extends SceneTree
## Motion Park tuurshiltiin zurag (bombog barisan, naluu, karta)
var main
func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	root.get_node("/root/GameState").add_profile("Тэмүүлэн", "8А-1234")
	root.get_node("/root/GameState").coins = 60
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_screen("world3d", {"spawn": "motion"})
	for i in 5: await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var p = w.player
	var ex = w.motion
	# 1) naluunuud - hajuugaas
	var cam := Camera3D.new(); cam.fov = 60; cam.far = 500
	w.scene.add_child(cam)
	var park: Node3D = ex.park
	cam.look_at_from_position(park.to_global(Vector3(-4, 4.5, 15)), park.to_global(Vector3(-6, 0.8, 0)))
	cam.current = true
	for i in 40: await process_frame
	root.get_texture().get_image().save_png(out + "/m1_ramps.png")
	# 2) bombog barisan, 2.4 m naluugiin oroid (mor deeguurh kamer)
	cam.current = false
	p.camera.current = true
	var bp: Vector3 = ex.ball.global_position
	p.global_position = Vector3(bp.x - 0.9, 0.3, bp.z)
	for i in 10: await physics_frame
	w.do_interact()
	for i in 50: await physics_frame
	p.global_position = park.to_global(Vector3(-11.6, 2.7, 6))
	p.cam_pivot.rotation.y = deg_to_rad(-90 - 20)
	p.set_camera_mode(1)
	for i in 40: await process_frame
	root.get_texture().get_image().save_png(out + "/m2_carry.png")
	w.do_interact()
	for i in 40: await physics_frame
	w.do_interact()
	for i in 260: await physics_frame
	root.get_texture().get_image().save_png(out + "/m3_result_card.png")
	quit()
