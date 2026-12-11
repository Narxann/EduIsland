extends SceneTree
## Odoogiin buh 2D delgetsiin zurag (UI audit): xvfb-run godot --path game --resolution 1280x720 -s res://tests/audit_shots.gd -- <hawtas>
var main
func shot(out: String, n: String, f := 20) -> void:
	for i in f: await process_frame
	root.get_texture().get_image().save_png(out + "/" + n + ".png")

func _initialize() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_node("/root/SaveManager").reset_all()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await shot(out, "a01_profile_new", 20)
	var gs = root.get_node("/root/GameState")
	gs.add_profile("Тэмүүлэн", "8А-1234")
	gs.coins = 60
	main.show_screen("profile")
	await shot(out, "a02_profile_pick", 15)
	main.show_screen("world3d", {"spawn": "science"})
	await shot(out, "a03_hub", 40)
	main._menu.visible = true
	await shot(out, "a04_menu", 8)
	main._menu.visible = false
	main.toast("Сайн уу, Тэмүүлэн!")
	await shot(out, "a05_toast", 8)
	await shot(out, "a05b_toast_gone", 200)
	main.show_screen("avatar")
	await shot(out, "a06_avatar_shop", 30)
	main.show_screen("island", {"subject": "physics"})
	await shot(out, "a07_lessons_physics", 15)
	main.show_screen("island", {"subject": "math"})
	await shot(out, "a08_lessons_math", 15)
	main.show_screen("room", {"subject": "math", "c": 1, "r": 1, "legacy": true})
	await shot(out, "a09_room_question", 30)
	quit()
