extends SceneTree
# Screenshot avah tool: godot --path . -s res://scripts/tools/screenshot.gd -- <out_dir>
var views = [
	["overview", Vector3(70, 38, 55), Vector3(-6, 0, -2)],
	["player", null, null],
	["academy", Vector3(18, 9, 14), Vector3(-10, 8, -2)],
	["waterfall", Vector3(58, -2, -72), Vector3(18, -14, -18)],
	["side", Vector3(-20, 20, 75), Vector3(-2, -5, 0)],
	["bridge", Vector3(50, 6, 14), Vector3(38, 0, 0)],
]
var out = "/tmp"
func _init():
	var args = OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	var scene = load("res://scenes/main/main_island.tscn").instantiate()
	get_root().add_child(scene)
	var cam = Camera3D.new()
	cam.far = 900
	cam.fov = 60
	scene.add_child(cam)
	for v in views:
		if v[1] == null:
			scene.get_node("Player/CamPivot/SpringArm3D/Camera3D").current = true
		else:
			cam.current = true
			cam.look_at_from_position(v[1], v[2])
		for i in 40:
			await process_frame
		var img = get_root().get_texture().get_image()
		img.save_png(out + "/" + v[0] + ".png")
		print("saved ", v[0], " player=", scene.get_node("Player").global_position)
	quit()
