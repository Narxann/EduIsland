class_name WINTER
extends RefCounted
## Dulaanii aral (fizik 2-r buleg): bodit uvliin zuslan.
## Tsastai gazar, hadan ireg (Poly Haven texture), modon gertei urlan (yandantai, utaa),
## tsastai gatsuur, chuluu, hojuul, tulee, torh, galiin golomt (Poly Haven model).
## Busad araluud hevee (SCN) - ehleed ene neg aral deer turshij uzne.

const TOP := 0.5   # araliin deed taliin undur


## SCN.island()-iin uusgesen araliin material-iig tsas, had bolgono
static func reskin(island: Node3D) -> void:
	var snow := PH.mat("snow_02", Vector2.ONE, Color(1.3, 1.32, 1.38))
	var rock := PH.mat("forest_ground_04", Vector2.ONE, Color(0.72, 0.7, 0.68))
	var snow_t: StandardMaterial3D = snow.duplicate()
	snow_t.uv1_triplanar = true
	snow_t.uv1_world_triplanar = true
	snow_t.uv1_scale = Vector3.ONE / 3.0
	snow_t.normal_enabled = false   # disc-d tangent baihgui tul normal map haranhui suurjilt uusgene
	snow_t.roughness_texture = null
	snow_t.roughness = 0.85
	snow_t.cull_mode = BaseMaterial3D.CULL_DISABLED   # SCN-iin disc/ring urvuu ergeltei
	rock.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rock_t: StandardMaterial3D = rock.duplicate()
	rock_t.uv1_triplanar = true
	rock_t.uv1_world_triplanar = true
	rock_t.uv1_scale = Vector3.ONE / 4.0
	rock_t.cull_mode = BaseMaterial3D.CULL_DISABLED
	for m in island.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var om := mi.material_override
		if om is ShaderMaterial:
			continue   # hurhree (shader) hevee
		if om is StandardMaterial3D and (om as StandardMaterial3D).albedo_color.b > (om as StandardMaterial3D).albedo_color.r + 0.15:
			# nuur, gol -> hulduu mus
			var ice := StandardMaterial3D.new()
			ice.albedo_color = Color("#cfe6f2")
			ice.roughness = 0.15
			ice.metallic_specular = 0.9
			mi.material_override = ice
			continue
		var bb := mi.mesh.get_aabb()
		# nimgen, deed tald bui mesh = gazriin gadarga (tsas); busad ni hadan ireg
		# deed gadarga (tom aral ba jijig chuluun araliin oroi) = tsas
		var is_top := bb.size.y < 0.6 and (bb.end.y >= 0.45 or bb.size.y < 0.001)
		mi.material_override = snow_t if is_top else rock_t


## Modon urlan: barilgiin urd tal (1,0,1) zug ruu. front = tuvees urd hana hurtel zai
static func cabin(front := 3.75) -> Node3D:
	var b := Node3D.new()
	var body := Node3D.new()
	body.rotation.y = PI / 4
	b.add_child(body)
	var w := 5.0     # urgun (hajuu)
	var d := 4.6     # gun
	var h := 3.4     # hanan undur
	var cz := front - d / 2   # tuvees urd tiish
	var wood := Color(0.95, 0.82, 0.68)
	# hana (modon havtan)
	body.add_child(PH.box(Vector3(w, h, d), "wood_cabinet_worn_long", Vector3(0, h / 2, cz), 1.2, wood))
	# bulangiin duguilan mod (log)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			body.add_child(PH.box(Vector3(0.32, h + 0.1, 0.32), "wood_table_001", Vector3(sx * w / 2, h / 2, cz + sz * d / 2), 1.0, Color(0.75, 0.6, 0.48)))
	# suuri chuluu
	body.add_child(PH.box(Vector3(w + 0.3, 0.4, d + 0.3), "forest_ground_04", Vector3(0, 0.15, cz), 1.5, Color(0.6, 0.58, 0.56)))
	# deever: hoyor naluu + tsas
	var roof_c := Color(0.35, 0.28, 0.24)
	for sx in [-1, 1]:
		var rf := PH.box(Vector3(w / 2 + 0.7, 0.18, d + 0.8), "wood_table_001", Vector3(sx * (w / 4 + 0.1), h + 0.75, cz), 1.0, roof_c)
		rf.rotation.z = -sx * 0.55
		body.add_child(rf)
		var sn := PH.box(Vector3(w / 2 + 0.6, 0.12, d + 0.7), "snow_02", Vector3(sx * (w / 4 + 0.05), h + 0.9, cz), 2.0, Color(0.98, 0.99, 1.0))
		sn.rotation.z = -sx * 0.55
		body.add_child(sn)
	# urd, ard taliin gurvaljin (frontoon)
	for sz in [-1, 1]:
		var tri := LP.cyl(0.0, w / 2 + 0.2, 0.2, 3, roof_c.lightened(0.2), Vector3(0, h + 0.45, cz + sz * (d / 2 - 0.05)))
		tri.rotation = Vector3(PI / 2, 0, PI)
		tri.scale = Vector3(1.0, 1.0, 0.55)
		body.add_child(tri)
	# yandan (chuluu) + utaa
	body.add_child(PH.box(Vector3(0.7, 2.6, 0.7), "forest_ground_04", Vector3(-w / 2 + 1.0, h + 1.0, cz - d / 4), 0.8, Color(0.55, 0.53, 0.52)))
	body.add_child(SCN.smoke(Vector3(-w / 2 + 1.0, h + 2.5, cz - d / 4)))
	# tsonh: dotor dulaan shar gerel (taatai, ugtaj bui)
	var warm := StandardMaterial3D.new()
	warm.albedo_color = Color("#ffcf8a")
	warm.emission_enabled = true
	warm.emission = Color("#ffb45c")
	warm.emission_energy_multiplier = 1.6
	for sx in [-1.5, 1.5]:
		var win := LP.box(Vector3(1.0, 0.9, 0.06), Color.WHITE, Vector3(sx, 1.9, front + 0.02))
		win.material_override = warm
		body.add_child(win)
		for fx in [-0.5, 0.0, 0.5]:
			body.add_child(LP.box(Vector3(0.07, 1.0, 0.1), Color("#4a3322"), Vector3(sx + fx, 1.9, front + 0.04)))
		body.add_child(LP.box(Vector3(1.1, 0.08, 0.1), Color("#4a3322"), Vector3(sx, 1.9, front + 0.04)))
		body.add_child(LP.box(Vector3(1.2, 0.1, 0.25), Color("#4a3322"), Vector3(sx, 1.42, front + 0.1)))
	return b


## Gatsuur (tsastai): baraan nogoon shovgor davhrag + tsagaan tsas. Hungun (utsand)
static func fir(pos: Vector3, h := 4.0, seed_ := 0) -> Node3D:
	var t := Node3D.new()
	t.position = pos
	t.rotation.y = seed_ * 1.1
	var green: Color = [Color("#1f3b2a"), Color("#25452f"), Color("#1b3426")][seed_ % 3]
	t.add_child(LP.cyl(0.08 * h / 4.0, 0.13 * h / 4.0, h * 0.3, 6, Color("#4b3527"), Vector3(0, h * 0.15, 0)))
	for k in 4:
		var r := (1.05 - k * 0.22) * h / 4.0
		var hh := h * (0.34 - k * 0.04)
		var y := h * 0.22 + k * h * 0.17
		t.add_child(LP.cyl(0.0, r, hh, 7, green, Vector3(0, y + hh / 2, 0)))
		# tsas: davhrag buriin deed taliin tsagaan malgai
		t.add_child(LP.cyl(0.0, r * 0.72, hh * 0.45, 7, Color("#f1f5fa"), Vector3(0, y + hh * 0.78, 0)))
	return t


## Arlyn chimeglel: mod, chuluu, hojuul, tulee, torh, golomt. avoid = [[pos, r], ...]
static func decorate(world: Node3D, center: Vector3, r: float, avoid: Array, seed_ := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var top := Vector3(0, TOP, 0)
	var ok := func(p: Vector3, rad: float) -> bool:
		for a in avoid:
			if Vector2(p.x - a[0].x, p.z - a[0].z).length() < float(a[1]) + rad:
				return false
		return true
	# ireg dagu gatsuur (ard tal ni shiguu)
	var placed := 0
	for i in 40:
		if placed >= 13:
			break
		var a := rng.randf() * TAU
		var d := rng.randf_range(r * 0.68, r * 0.92)
		var p := center + Vector3(cos(a) * d, 0, sin(a) * d)
		if not ok.call(p, 0.9):
			continue
		world.add_child(fir(p + top, rng.randf_range(3.2, 5.2), i))
		avoid.append([p, 0.9])
		placed += 1
	# had, hojuul
	var props := [["boulder_01", 1.0], ["rock_moss_set_01", 1.0], ["tree_stump_01", 1.0], ["boulder_01", 0.7]]
	for i in props.size():
		for t in 20:
			var a := rng.randf() * TAU
			var d := rng.randf_range(r * 0.55, r * 0.85)
			var p := center + Vector3(cos(a) * d, 0, sin(a) * d)
			if ok.call(p, 0.8):
				world.add_child(PH.make(props[i][0], p + top, props[i][1], rng.randf() * 360))
				avoid.append([p, 0.8])
				break


## Haalganii urd: tulee, sukh, torh, hairtsag, galiin golomt, dennuu
static func yard(world: Node3D, door: Vector3) -> void:
	var fwd := Vector3(1, 0, 1).normalized()
	var side := Vector3(1, 0, -1).normalized()
	var base := Vector3(door.x, TOP, door.z)
	# zuun tald: tulee ovoolgo + sukh + hojuul
	var wp := base + side * -2.4 - fwd * 0.4
	for k in 9:
		var lg := PH.box(Vector3(0.9, 0.16, 0.16), "wood_table_001", wp + Vector3(0, 0.08 + (k / 4) * 0.15, 0) + side * ((k % 4) * 0.17 - 0.25), 0.5, Color(0.8, 0.68, 0.55))
		lg.rotation.y = PI / 4 + PI / 2
		world.add_child(lg)
	world.add_child(PH.make("tree_stump_01", base + side * -2.2 + fwd * 1.0, 1.0, 20))
	world.add_child(PH.make("wooden_axe", base + side * -2.2 + fwd * 1.0 + Vector3(0, 0.35, 0), 1.0, 60))
	# baruun tald: torh, hairtsag, hovoo
	world.add_child(PH.make("Barrel_01", base + side * 2.3 - fwd * 0.3, 1.0, 10))
	world.add_child(PH.make("wooden_crate_01", base + side * 2.4 + fwd * 0.6, 1.0, 35))
	world.add_child(PH.make("wooden_bucket_01", base + side * 1.7 + fwd * 0.9, 1.0))
	# zam dagu galiin golomt (dulaan!)
	var fp := base + fwd * 2.6 + side * 1.6
	world.add_child(PH.make("stone_fire_pit", fp, 1.0))
	var fire := OmniLight3D.new()
	fire.light_color = Color("#ff9a4a")
	fire.light_energy = 1.2
	fire.omni_range = 3.5
	fire.position = fp + Vector3(0, 0.5, 0)
	world.add_child(fire)
	var fl := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.25, 0.25)
	fl.mesh = qm
	var fm := SCN.glow_mat(Color("#ff8a2a"), 3.0)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fl.material_override = fm
	fl.amount = 14
	fl.lifetime = 0.8
	fl.position = fp + Vector3(0, 0.25, 0)
	fl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fl.emission_sphere_radius = 0.18
	fl.direction = Vector3.UP
	fl.spread = 15
	fl.initial_velocity_min = 0.6
	fl.initial_velocity_max = 1.1
	fl.gravity = Vector3.ZERO
	fl.scale_amount_min = 0.5
	fl.scale_amount_max = 1.2
	world.add_child(fl)
	# haalganii hajuud dennuu
	world.add_child(PH.make("Lantern_01", base - fwd * 0.2 + side * 0.95 + Vector3(0, 0.0, 0), 1.4))
