extends SceneTree
# Avtomat test: player islet-ees akademi ruu (-X) alhaj chadah eseh
func _init():
	var scene = load("res://scenes/main/main_island.tscn").instantiate()
	get_root().add_child(scene)
	var p = scene.get_node("Player")
	await physics_frame
	print("start ", p.global_position)
	Input.action_press("move_forward")
	Input.action_press("sprint")
	for i in 60 * 14:
		await physics_frame
		if i % 60 == 0:
			print("t=", i / 60, "s pos=", p.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " floor=", p.is_on_floor(), " anim=", p.current_anim)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	print("end ", p.global_position)
	quit()
