extends SceneTree
## Ajilluulah: xvfb-run godot --path . -s res://tests/perf_measure.gd -- low   (esvel high)
## Grafikiin gorim bvrt draw call, primitive, frame hugatsaa (xvfb/llvmpipe: hugatsaa haritsangvi, harin harituulj bolno)
const SPOTS := [["Эхлэх арал", Vector3(60, 0.3, 4)], ["Академи (танхим)", Vector3(-12, 0.3, 6)], ["Шинжлэх ухааны талбай", Vector3(-21, 0.3, -40)], ["Цахилгааны лаб", Vector3(-36, 0.3, -76)], ["Математикийн арал", Vector3(-93, 0.3, -140)]]
func _initialize():
	var mode: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "high"
	await process_frame
	var G = load("res://scripts/graphics.gd")
	G.set_mode(mode)
	root.get_node("/root/SaveManager").reset_all()
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Perf", "8А")
	gs.avatar()["tour_done"] = true
	gs.avatar()["intro_done"] = true
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 90: await process_frame
	var w = main._content.get_child(main._content.get_child_count() - 1)
	var p = w.player
	for s in SPOTS:
		p.global_position = s[1]
		for i in 40: await process_frame
		var t0 := Time.get_ticks_usec()
		for i in 30: await process_frame
		var ms := (Time.get_ticks_usec() - t0) / 30000.0
		print("PERF %s | %s | draw=%d prim=%dk obj=%d | %.1f ms" % [mode, s[0],
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
			Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), ms])
	G.set_mode("auto")
	quit()
