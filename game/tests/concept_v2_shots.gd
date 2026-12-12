extends SceneTree
## UI v2 CONCEPT zurguud (togloomd holbogdoogvi). Zovhon B-iin 3D ertonts + shine UI.
## xvfb-run godot47 --path game --resolution 1280x720 -s res://tests/concept_v2_shots.gd -- <hawtas>
var main
var w
var layer: CanvasLayer
var host: Control

func shot(out: String, n: String, f := 20) -> void:
	print("shot ", n)
	for i in f: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func overlay(c: Control) -> void:
	for ch in layer.get_children(): ch.queue_free()
	host = Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.theme = load("res://ui/theme/eduisland_theme.tres")
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	create_timer(400).timeout.connect(quit)
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.avatar()["tour_done"] = true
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
	hide_old_hud()
	# gameplay kamer map-iin chimeglel (layer 20)-iig harahgvi
	w.player.camera.cull_mask &= ~(1 << 19)
	overlay(ConceptV2.ds_board())
	await shot(out, "v0_design_system", 30)
	overlay(ConceptV2.hub(0))
	await shot(out, "v1_hub", 30)
	# map
	var iso := IsoMap.new(w.scene.get_world_3d())
	iso.add_decor(w.scene)
	iso.zoom = 230.0
	iso.pan_pixels(Vector2(-150, 10))
	overlay(Control.new())
	host.add_child(iso)
	iso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 15: await process_frame
	var markers := [
		["Академи", "gi/stone-tower", Vector3(-12, 10, 0), "open"],
		["Эхлэх арал", "gi/compass", Vector3(60, 5, 0), "done"],
		["Шинжлэх ухааны арал", "gi/atom", Vector3(-30, 14, -60), "selected"],
		["Математикийн арал", "gi/abacus", Vector3(70, 10, -150), "locked"],
		["Шидийн арал", "gi/crystal-ball", Vector3(-150, 12, 10), "locked"],
		["Адал явдлын арал", "gi/ancient-ruins", Vector3(85, 8, 60), "locked"],
		["Нууцлаг портал", "gi/magic-portal", Vector3(-125, 24, -140), "locked"],
	]
	iso.get_parent().remove_child(iso)
	overlay(ConceptV2.world_map(iso, markers, iso.project))
	await shot(out, "v2_world_map", 30)
	# drag + zoom ajillaj bgaag shalgah (zurag)
	iso.pan_pixels(Vector2(140, -60))
	iso.zoom_by(0.75)
	await shot(out, "v2b_world_map_dragged", 10)
	iso.decor.queue_free()
	overlay(ConceptV2.lessons())
	await shot(out, "v3_lessons", 20)
	overlay(ConceptV2.character(CharPreview.new("Knight"), 2))
	await shot(out, "v4_character", 40)
	overlay(ConceptV2.inventory(0))
	await shot(out, "v5_inventory", 20)
	quit()
