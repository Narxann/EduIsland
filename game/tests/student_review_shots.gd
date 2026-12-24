extends SceneTree
## 8-r angiin suragchiin nvdeer (v3 dasgalyn tsonh): asuult, buruu -> bubble, zuvlumj, zuv, duusgah,
## aldaanii devter (davtlaga), 3D ruu butsahad sergeh, lab (hariult taslagdahgvi)
var main
var out := ""


func shot(n: String) -> void:
	for i in 25: await process_frame
	root.get_texture().get_image().save_png(out + "/" + n + ".png")
	print("shot ", n)


func cur():
	return main._content.get_child(main._content.get_child_count() - 1)


func pick(scr, ok: bool) -> void:
	var q: Dictionary = scr._q()
	var want: String = str(q["choices"][int(q["answer"])])
	for b in scr._opts.get_children():
		if b is Button and not b.disabled and (str(b.text).ends_with("   " + want) == ok):
			b.pressed.emit()
			return


func _initialize() -> void:
	await process_frame
	out = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Сараа", "")
	main.show_screen("room", {"subject": "physics", "c": 1, "r": 2, "legacy": true})
	await shot("q1_question")
	var scr = cur()
	pick(scr, false)
	await shot("q2_wrong")
	pick(scr, false)
	pick(scr, false)
	scr._on_hint()
	await shot("q3_hint")
	pick(scr, true)
	await shot("q4_correct")
	# 2: too (zuv), 3: mcq (zuv)
	scr._next()
	for i in 5: await process_frame
	for x in scr.find_children("*", "LineEdit", true, false):
		x.text = "300"
	for b in scr.find_children("*", "Button", true, false):
		if b.visible and str(b.text) == "Шалгах":
			b.pressed.emit()
	scr._next()
	for i in 5: await process_frame
	pick(scr, true)
	scr._next()
	await shot("q5_finish")
	print("mistakes: ", gs.mistakes.size(), " last_restore: ", gs.last_restore)
	main.show_screen("world3d", {})
	for i in 60: await physics_frame
	for c in main.get_children():
		if c.name == "CoachTour" or (c.get_script() and str(c.get_script().resource_path).contains("intro_story")):
			c.queue_free()
	await shot("q6_restore")
	main.show_screen("progress", {})
	await shot("q7_progress")
	main.show_screen("room", {"subject": "physics", "c": 1, "r": 2, "legacy": true, "review": true})
	await shot("q8_review")
	scr = cur()
	pick(scr, true)
	scr._next()
	await shot("q9_review_done")
	print("mistakes after: ", gs.mistakes.size())
	main.show_screen("room", {"subject": "math", "c": 1, "r": 1, "legacy": true})
	await shot("q10_math_lab")
	main.show_screen("room", {"subject": "physics", "c": 3, "r": 2, "legacy": true})
	await shot("q11_circuit")
	main.show_screen("character", {})
	await shot("q12_char")
	quit()
