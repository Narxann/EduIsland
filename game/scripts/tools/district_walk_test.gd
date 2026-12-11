extends SceneTree
# Avtomat test: toglogch gol araliin zamaar Science District-iin buh lab ruu alhaj hvrch chadah eseh
var p: CharacterBody3D

func walk_to(target: Vector3, max_s := 25.0) -> bool:
	Input.action_press("move_forward")
	var frames = int(max_s * 60)
	for i in frames:
		var d = target - p.global_position
		d.y = 0
		if d.length() < 1.5:
			Input.action_release("move_forward")
			return true
		p.get_node("CamPivot").rotation.y = atan2(-d.x, -d.z)
		await physics_frame
		if p.global_position.y < -5:
			Input.action_release("move_forward")
			return false
	Input.action_release("move_forward")
	return false

func _init():
	var scene = load("res://scenes/main/main_island.tscn").instantiate()
	get_root().add_child(scene)
	p = scene.get_node("Player")
	await physics_frame
	var sd = scene.get_node("ScienceDistrict")
	var plaza = Vector3(-21, 0, -46.77)
	var route = [
		["akademiin zam (1,0)", Vector3(6, 0, 0)],
		["hoid zam tugsgul (1,-6)", Vector3(-12, 0, -31.2)],
		["plaza", plaza + Vector3(4, 0, 4)],
	]
	p.global_position = Vector3(12, 0.3, 0)   # akademiin oroh zam deer ehelne
	for r in route:
		var ok = await walk_to(r[1])
		print("%-28s reached=%s pos=%s" % [r[0], ok, p.global_position.snapped(Vector3.ONE * 0.1)])
	var labs = {
		"Thermal (dotor tov)": sd.get_node("Labs/Physics/ThermalScienceCenter"),
		"Electrical (dotor tov)": sd.get_node("Labs/Physics/ElectricalEngineeringLab"),
		"Motion park (start)": sd.get_node("Labs/Physics/MotionSpeedPark"),
		"Geometry (tov)": sd.get_node("Labs/Mathematics/GeometryDimension"),
	}
	for name in labs:
		var lab: Node3D = labs[name]
		# lab-iin oroh tseg -> dotor
		var tgt = lab.global_position
		if name.begins_with("Motion"):
			tgt += Vector3(-13, 0, -2.6)   # 2-r lane-iin start station
		var front = lab.global_transform.basis.z
		var steps = []
		if name.begins_with("Thermal") or name.begins_with("Electrical"):
			steps = [lab.global_position + front * 9.0, lab.global_position + front * 3.0, tgt + front * 1.0]
		elif name.begins_with("Geometry"):
			var br = sd.get_node("GlassBridge")
			var bdir = br.global_transform.basis.z
			steps = [lab.global_position.lerp(plaza, 0.0) + Vector3.ZERO]
			var W = sd.get_node("Waypoints")
			steps = [W.get_node("ElectricalEntrance").global_position, W.get_node("ElecWest1").global_position, W.get_node("ElecWest2").global_position, W.get_node("BridgeStart").global_position, W.get_node("BridgeEnd").global_position, W.get_node("GeometryGate").global_position, tgt + Vector3(0, 0, 3)]
		else:
			steps = [lab.global_position + Vector3(-15, 0, 2.6), tgt]
		p.global_position = plaza + Vector3(3, 0.3, 3)
		p.velocity = Vector3.ZERO
		var all_ok = true
		if name.begins_with("Geometry"):
			# electrical lab-iin oroh hesgees ehelne
			var el = labs["Electrical (dotor tov)"]
			p.global_position = el.global_position + el.global_transform.basis.z * 10.0 + Vector3(0, 0.3, 0)
		for s in steps:
			var ok = await walk_to(s)
			all_ok = all_ok and ok
			if not ok:
				print("   stuck near ", s.snapped(Vector3.ONE * 0.1), " at ", p.global_position.snapped(Vector3.ONE * 0.1))
				break
		print("%-28s reached=%s pos=%s floor=%s" % [name, all_ok, p.global_position.snapped(Vector3.ONE * 0.1), p.is_on_floor()])
	# shat deer garch start platform hvrch chadah eseh (2.4 m naluu)
	var mo = labs["Motion park (start)"]
	p.global_position = mo.global_position + Vector3(-11, 0.3, 6 + 5.0)
	p.velocity = Vector3.ZERO
	var ok2 = await walk_to(mo.global_position + Vector3(-11, 0, 6.0), 10.0)
	print("%-28s reached=%s y=%.2f (hvleegdeh ~2.4)" % ["Shat -> 2.4m platform", ok2, p.global_position.y])
	quit()
