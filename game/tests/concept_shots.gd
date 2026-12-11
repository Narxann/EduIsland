extends SceneTree
## UI shinechleliin CONCEPT zurguud (togloomd holbogdoogvi):
## xvfb-run godot47 --path game --resolution 1280x720 -s res://tests/concept_shots.gd -- <hawtas>
var main
var w
var layer: CanvasLayer

func shot(out: String, n: String, f := 20) -> void:
	print("shot ", n)
	for i in f: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func overlay(c: Control) -> void:
	for ch in layer.get_children(): ch.queue_free()
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.theme = Theme.new()
	host.theme.default_font = Kit.font(800)
	layer.add_child(host)
	host.add_child(c)

func hide_old_hud() -> void:
	for ch in main.get_children():
		if ch != main._content and ch is Control and ch.get_index() > 0:
			ch.visible = false
	for ch in w.get_children():
		if ch is Control and not (ch is SubViewportContainer):
			ch.visible = false

func _initialize() -> void:
	create_timer(300).timeout.connect(quit)   # aldaa garval hulejij vldehgvi
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.coins = 60
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.show_screen("world3d", {"spawn": "science"})
	for i in 6: await process_frame
	w = main._content.get_child(main._content.get_child_count() - 1)
	w.player.cam_pivot.rotation.y = deg_to_rad(40)
	layer = CanvasLayer.new()
	layer.layer = 20
	root.add_child(layer)
	print("hide")
	hide_old_hud()
	print("overlay")
	overlay(ConceptScreens.ds_board())
	await shot(out, "c0_design_system", 30)
	overlay(ConceptScreens.hub_a())
	await shot(out, "c1_hub_A", 40)
	overlay(ConceptScreens.hub_b())
	await shot(out, "c2_hub_B", 20)
	overlay(ConceptScreens.world_map("circuit_1"))
	await shot(out, "c3_map", 20)
	overlay(ConceptScreens.lessons("physics"))
	await shot(out, "c4_lessons", 20)
	overlay(ConceptScreens.profile_shop(MagePreview.new()))
	await shot(out, "c5_profile_shop", 40)
	# lab: 3D bench-iin hajuud
	var b = null
	for c in w.circuits:
		if c.station_id == "circuit_1": b = c
	var st = w.scene.find_children("Station_circuit_1", "", true, false)[0]
	var p = w.player
	p.global_position = st.global_position + Vector3(0, 0.3, 0)
	var to: Vector3 = b.global_position - st.global_position
	p.cam_pivot.rotation.y = atan2(-to.x, -to.z) - 0.35
	p.set_camera_mode(1)
	p.spring.rotation.x = deg_to_rad(-40)
	for i in 30: await physics_frame
	hide_old_hud()
	overlay(ConceptScreens.lab_card())
	await shot(out, "c6_lab_card", 40)
	overlay(ConceptScreens.reward_popup())
	await shot(out, "c7_reward_popup", 20)
	quit()
