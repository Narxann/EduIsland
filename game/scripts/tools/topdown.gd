extends SceneTree
# Ustaas haragdah zurag (layout shalgah): godot --path . -s res://scripts/tools/topdown.gd -- out.png cx cz size
func _init():
	var a = OS.get_cmdline_user_args()
	var scene = load("res://scenes/main/main_island.tscn").instantiate()
	get_root().add_child(scene)
	scene.get_node("Clouds").visible = false
	scene.get_node("HUD").visible = false
	var c = Camera3D.new(); scene.add_child(c)
	c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = float(a[3]); c.far = 500
	c.look_at_from_position(Vector3(float(a[1]), 150, float(a[2])), Vector3(float(a[1]), 0, float(a[2])), Vector3(0, 0, -1))
	c.current = true
	for i in 30: await process_frame
	get_root().get_texture().get_image().save_png(a[0]); quit()
