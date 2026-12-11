extends SceneTree
# Science District screenshot-uud: godot --path . -s res://scripts/tools/district_shots.gd -- <out_dir>
var out = "/tmp"
func _init():
	var a = OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	var scene = load("res://scenes/main/main_island.tscn").instantiate()
	get_root().add_child(scene)
	await process_frame
	var sd = scene.get_node("ScienceDistrict")
	var L = sd.get_node("Labs")
	var th: Node3D = L.get_node("Physics/ThermalScienceCenter")
	var el: Node3D = L.get_node("Physics/ElectricalEngineeringLab")
	var mo: Node3D = L.get_node("Physics/MotionSpeedPark")
	var ge: Node3D = L.get_node("Mathematics/GeometryDimension")
	var plaza = Vector3(-21, 0, -46.77)
	var tf = th.global_transform.basis.z
	var ef = el.global_transform.basis.z
	var views = [
		["sd_overview", Vector3(40, 55, 10), Vector3(-35, -5, -65)],
		["sd_plaza", plaza + Vector3(12, 6, 14), plaza + Vector3(-4, 3, -6)],
		["sd_motion_park", mo.global_position + Vector3(-22, 9, 18), mo.global_position + Vector3(0, 0, 0)],
		["sd_motion_lanes", mo.global_position + Vector3(-6, 3.5, 14), mo.global_position + Vector3(-8, 0.5, 0)],
		["sd_thermal_ext", th.global_position + tf * 19 + Vector3(5, 6, 0), th.global_position + Vector3(0, 3, 0)],
		["sd_thermal_int", th.global_position + tf * 4.5 + Vector3(0, 2.2, 0), th.global_position - tf * 5 + Vector3(0, 1.0, 0)],
		["sd_electrical_ext", el.global_position + ef * 18 + el.global_transform.basis.x * 8 + Vector3(0, 5, 0), el.global_position + Vector3(0, 3, 0)],
		["sd_electrical_int", el.global_position + ef * 3.0 + Vector3(0, 2.2, 0), el.global_position - ef * 4 + Vector3(0, 1.2, 0)],
		["sd_geometry", ge.global_position + Vector3(14, 8, 16), ge.global_position + Vector3(0, 2.5, 0)],
		["sd_bridge", sd.get_node("Waypoints/BridgeStart").global_position.lerp(sd.get_node("Waypoints/BridgeEnd").global_position, 0.5) + Vector3(10, 5, 6), sd.get_node("Waypoints/BridgeEnd").global_position + Vector3(-4, 1, -4)],
		["sd_from_academy", Vector3(10, 22, 30), plaza + Vector3(-5, 0, -15)],
	]
	scene.get_node("HUD").visible = false
	var cam = Camera3D.new(); cam.far = 900; cam.fov = 62
	scene.add_child(cam)
	var only = a[1] if a.size() > 1 else ""
	for v in views:
		if only != "" and not v[0] in only.split(","):
			continue
		cam.current = true
		cam.look_at_from_position(v[1], v[2])
		for i in 25:
			await process_frame
		get_root().get_texture().get_image().save_png(out + "/" + v[0] + ".png")
		print("saved ", v[0])
	quit()
