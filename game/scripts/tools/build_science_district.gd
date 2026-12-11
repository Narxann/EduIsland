extends SceneTree
# =====================================================================
# EduIsland - Science District uusgegch
# Ajilluulah (build_island.gd-ees OMNO):
#   godot --headless --path . -s res://scripts/tools/build_science_district.gd
# Ur dun:
#   scenes/science_district/ScienceDistrict.tscn            (gol district)
#   scenes/science_district/Physics/MotionSpeedPark/MotionSpeedPark.tscn
#   scenes/science_district/Physics/ThermalScienceCenter/ThermalScienceCenter.tscn
#   scenes/science_district/Physics/ElectricalEngineeringLab/ElectricalEngineeringLab.tscn
#   scenes/science_district/Mathematics/GeometryDimension/GeometryDimension.tscn
#   scenes/science_district/Shared/experiment_station.tscn
# Asset: KayKit (Space Base, Prototype, Furniture, Restaurant, Medieval Hexagon) + Kenney - bvgd CC0
# =====================================================================

const S := 3.0
const SQ3 := 1.7320508
const SD := "res://scenes/science_district/"
const TILES := "res://assets/islands/kaykit_hexagon_tiles/"
const NAT := "res://assets/nature/kaykit_hexagon/nature/"
const SB := "res://assets/science/kaykit_space_base/"
const PR := "res://assets/science/kaykit_prototype/"
const FU := "res://assets/science/kaykit_furniture/"
const RE := "res://assets/science/kaykit_restaurant/"
const KC := "res://assets/science/kenney_city/"
const KR := "res://assets/science/kenney_racing/"
const MAT := "res://assets/materials/"
const FS := 0.75     # tavilga, character-tai taaruulah masshtab (Mage 0.75)

# district-iin gol tsegvvd (delhiin koordinat)
var P_PLAZA: Vector3
var P_MOTION: Vector3
var P_THERMAL: Vector3
var P_ELEC: Vector3
var P_GEO: Vector3

var world: Node3D
var col_faces := PackedVector3Array()
var rng := RandomNumberGenerator.new()
var mats := {}
var reserved: Array = []   # [center Vector3, radius] - mod tavihgui bvs
var path_segs: Array = []  # [a, b] - zamyn shugam

func hexpos(q: float, r: float) -> Vector3:
	return Vector3(2.0 * (q + r * 0.5), 0.0, SQ3 * r) * S

func hexdist(a: Vector2i, b: Vector2i) -> int:
	var dq = a.x - b.x
	var dr = a.y - b.y
	return int((abs(dq) + abs(dr) + abs(dq + dr)) / 2)

func m(name: String) -> Material:
	if not mats.has(name):
		mats[name] = load(MAT + name + ".tres")
	return mats[name]

# ---------------- tuslah: node/instance ----------------
func world_xf(n: Node) -> Transform3D:
	var t: Transform3D = n.transform
	var p = n.get_parent()
	while p != null and p != world:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t

func add_faces(n: Node3D):
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = world_xf(mi)
		for v in mi.mesh.get_faces():
			col_faces.append(xf * v)
	if n is MeshInstance3D:
		var xf2: Transform3D = world_xf(n)
		for v in n.mesh.get_faces():
			col_faces.append(xf2 * v)

func own(n: Node, parent: Node) -> Node:
	parent.add_child(n)
	n.owner = world
	return n

func grp(name: String, parent: Node) -> Node3D:
	var n = Node3D.new()
	n.name = name
	return own(n, parent)

func inst(path: String, parent: Node, pos: Vector3, rot_deg := 0.0, scl = 1.0, solid := false, mat: Material = null) -> Node3D:
	var n: Node3D = load(path).instantiate()
	parent.add_child(n)
	n.owner = world
	n.name = path.get_file().get_basename()
	n.position = pos
	n.rotation_degrees.y = rot_deg
	n.scale = scl if scl is Vector3 else Vector3.ONE * scl
	if mat != null:
		# editable instance - material override tscn-d hadgalagdana
		world.set_editable_instance(n, true)
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat
	if solid:
		add_faces(n)
	return n

func mesh(parent: Node, name: String, msh: Mesh, pos: Vector3, mat: Material, solid := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.name = name
	mi.mesh = msh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	own(mi, parent)
	if solid:
		add_faces(mi)
	return mi

func box(sz: Vector3) -> BoxMesh:
	var b = BoxMesh.new()
	b.size = sz
	return b

func label(parent: Node, txt: String, pos: Vector3, size := 64, col := Color(1, 1, 1), rot_y := 0.0, billboard := false, outline := Color(0.1, 0.25, 0.45)) -> Label3D:
	var l = Label3D.new()
	l.text = txt
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_modulate = outline
	l.outline_size = 10
	l.position = pos
	l.rotation_degrees.y = rot_y
	if billboard:
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.name = "Label"
	return own(l, parent)

func holo_screen(parent: Node, pos: Vector3, rot_y: float, w: float, h: float, title: String, body: String, purple := false) -> Node3D:
	# holographic delgets: hagas tungalag panel + hvree + text
	var g = grp("HoloScreen", parent)
	g.position = pos
	g.rotation_degrees.y = rot_y
	var q = QuadMesh.new()
	q.size = Vector2(w, h)
	mesh(g, "Panel", q, Vector3.ZERO, m("holo_purple" if purple else "holo_cyan"))
	var frame = m("glow_purple" if purple else "glow_cyan")
	mesh(g, "FrameTop", box(Vector3(w + 0.1, 0.05, 0.05)), Vector3(0, h / 2, 0), frame)
	mesh(g, "FrameBottom", box(Vector3(w + 0.1, 0.05, 0.05)), Vector3(0, -h / 2, 0), frame)
	var c = Color(0.85, 0.97, 1) if not purple else Color(0.96, 0.9, 1)
	var o = Color(0.05, 0.3, 0.5) if not purple else Color(0.3, 0.15, 0.55)
	label(g, title, Vector3(0, h / 2 - 0.28, 0.02), 44, c, 0, false, o)
	if body != "":
		var b = label(g, body, Vector3(0, h / 2 - 0.55, 0.02), 34, c, 0, false, o)
		b.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		b.width = w / 0.006 * 0.9
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return g

func station(parent: Node, id: String, title: String, task: String, pos: Vector3, purple := false) -> Node3D:
	var st: Node3D = load(SD + "Shared/experiment_station.tscn").instantiate()
	own(st, parent)
	st.name = "Station_" + id
	st.position = pos
	st.station_id = id
	st.station_title = title
	st.task_text = task
	world.set_editable_instance(st, true)
	st.get_node("Prompt").text = "[E]  " + title
	st.get_node("Info").text = title + "\n\n" + task
	if purple:
		st.get_node("Ring").material_override = m("glow_purple")
	return st

func marker(parent: Node, name: String, pos: Vector3):
	# DARAAGIIN SHATAND oruulah lab-iin bagajnii bairshil (odoohondoo haragdahgui)
	var mk = Marker3D.new()
	mk.name = "TODO_" + name
	mk.position = pos
	own(mk, parent)

func save_scene(path: String) -> Node3D:
	var body = StaticBody3D.new()
	body.name = "Collision"
	own(body, world)
	if col_faces.size() > 0:
		var shape = ConcavePolygonShape3D.new()
		shape.set_faces(col_faces)
		shape.backface_collision = true
		var cs = CollisionShape3D.new()
		cs.name = "Trimesh"
		cs.shape = shape
		own(cs, body)
	var ps = PackedScene.new()
	var e1 = ps.pack(world)
	var e2 = ResourceSaver.save(ps, path)
	print("saved ", path.get_file(), " pack=", e1, " save=", e2, " faces=", col_faces.size() / 3)
	return world

func begin_scene(name: String) -> Node3D:
	world = Node3D.new()
	world.name = name
	get_root().add_child(world)
	col_faces = PackedVector3Array()
	return world

# ---------------- mesh generators ----------------
func underside_mesh(radius: float, depth: float, seed_v: int) -> ArrayMesh:
	var r2 = RandomNumberGenerator.new()
	r2.seed = seed_v
	var seg = 18
	var rings = 7
	var pts = []
	for k in rings + 1:
		var t = float(k) / rings
		var ring = []
		var rad = radius * (1.0 - pow(t, 1.25)) + 0.15
		var y = -depth * t
		for i in seg:
			var a = TAU * i / seg + (0.17 if k % 2 == 1 else 0.0)
			var jr = rad * r2.randf_range(0.82, 1.08)
			if k == rings:
				jr = r2.randf_range(0.0, 0.6)
			var jy = y + r2.randf_range(-0.12, 0.12) * depth / rings
			if k == 0:
				jy = 0.0
				jr = radius * r2.randf_range(0.93, 1.0)
			ring.append(Vector3(cos(a) * jr, jy, sin(a) * jr))
		pts.append(ring)
	var cols = [Color(0.40, 0.62, 0.20), Color(0.66, 0.43, 0.22), Color(0.60, 0.39, 0.21),
		Color(0.54, 0.36, 0.22), Color(0.49, 0.34, 0.23), Color(0.44, 0.32, 0.25), Color(0.40, 0.30, 0.27), Color(0.36, 0.28, 0.28)]
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in rings:
		for i in seg:
			var a = pts[k][i]
			var b = pts[k][(i + 1) % seg]
			var c = pts[k + 1][i]
			var d = pts[k + 1][(i + 1) % seg]
			var cc: Color = cols[k].lerp(cols[k + 1], 0.3) * r2.randf_range(0.92, 1.06)
			cc.a = 1.0
			st.set_color(cc)
			for v in [a, b, c, b, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func ring_mesh(radius: float, width: float) -> TorusMesh:
	var t = TorusMesh.new()
	t.inner_radius = radius - width
	t.outer_radius = radius
	t.rings = 48
	t.ring_segments = 6
	return t

# =====================================================================
func _init():
	# HOLDOOSON (2026-12-11): scene-uud odoo undsen eh. Ene builder scene-iig DARJ bichne.
	# Zaaval ajilluulah bol: godot --headless --path . -s <ene file> -- --force
	if not OS.get_cmdline_user_args().has("--force"):
		print("Builder holdooson. Editor-oor hiisen oorchlolt ustahaas sergiilj ajilluulsangui. --force nem.")
		quit()
		return
	rng.seed = 424242
	P_PLAZA = hexpos(1, -9)
	P_MOTION = hexpos(6, -12)
	P_THERMAL = hexpos(-3, -10)
	P_ELEC = hexpos(2, -16)
	P_GEO = hexpos(-6, -19)

	build_station_scene()
	var motion = build_motion_park()
	var thermal = build_thermal_center()
	var elec = build_electrical_lab()
	var geo = build_geometry_dimension()
	build_district(motion, thermal, elec, geo)
	quit()

# ---------------- Shared: experiment station ----------------
func build_station_scene():
	world = Area3D.new()
	world.name = "ExperimentStation"
	get_root().add_child(world)
	col_faces = PackedVector3Array()
	world.set_script(load("res://scripts/science/experiment_station.gd"))
	var cs = CollisionShape3D.new()
	cs.name = "Trigger"
	var cyl = CylinderShape3D.new()
	cyl.radius = 2.2
	cyl.height = 3.0
	cs.shape = cyl
	cs.position = Vector3(0, 1.5, 0)
	own(cs, world)
	mesh(world, "Ring", ring_mesh(1.1, 0.08), Vector3(0, 0.06, 0), m("glow_cyan"))
	var p = label(world, "[E]", Vector3(0, 2.6, 0), 48, Color(1, 1, 1), 0, true)
	p.name = "Prompt"
	var info = label(world, "", Vector3(0, 3.3, 0), 30, Color(0.9, 0.97, 1), 0, true)
	info.name = "Info"
	info.width = 700
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var ps = PackedScene.new()
	ps.pack(world)
	print("station: ", ResourceSaver.save(ps, SD + "Shared/experiment_station.tscn"))
	world.free()

# ---------------- A. Motion & Speed Park (gadna talbai) ----------------
func build_motion_park() -> Node3D:
	begin_scene("MotionSpeedPark")
	var pk = m("kk_proto_park")
	var lanes = grp("RampLanes", world)
	# 3 ondor ondortei naluu: 1.0 / 1.6 / 2.4 m (~14 / 22 / 31 gradus)
	var heights = [1.0, 1.6, 2.4]
	var lane_z = [-6.0, 0.0, 6.0]
	var ball_mats = ["ball_red", "ball_blue", "ball_yellow"]
	for i in 3:
		var h: float = heights[i]
		var z: float = lane_z[i]
		var lane = grp("Lane%d_%dcm" % [i + 1, int(h * 100)], lanes)
		lane.position = Vector3(0, 0, z)
		# naluu (Prototype Primitive_Slope - 4x4x4 shaantsag)
		inst(PR + "Primitive_Slope.gltf", lane, Vector3(-8, 0, 0), 0.0, Vector3(1.0, h / 4.0, 0.5), true, pk)   # ondor tal -X
		# start platform + shat
		inst(PR + "Primitive_Cube.gltf", lane, Vector3(-11, 0, 0), 0.0, Vector3(0.5, h / 4.0, 0.5), true, pk)
		# shat: ~35 gradus, -Z (platform) ruu ogsono. Collision ni tegsh naluu (shatand gatsahgvi)
		var sl = h * 1.43
		inst(PR + "Primitive_Stairs.gltf", lane, Vector3(-11, 0, 1.0 + sl / 2.0), -90.0, Vector3(sl / 4.0, h / 4.0, 0.5), false, pk)
		var stair_body = StaticBody3D.new()
		stair_body.name = "StairRampCollision"
		own(stair_body, lane)
		var wedge = ConvexPolygonShape3D.new()
		wedge.points = PackedVector3Array([Vector3(-12, 0, 1.0 + sl), Vector3(-10, 0, 1.0 + sl), Vector3(-12, 0, 1.0), Vector3(-10, 0, 1.0), Vector3(-12, h, 1.0), Vector3(-10, h, 1.0)])
		var wcs = CollisionShape3D.new()
		wcs.shape = wedge
		own(wcs, stair_body)
		# hemjilt hiih zam (12 m) + hashlaga
		inst(PR + "Primitive_Floor.gltf", lane, Vector3(0, -0.2, 0), 0.0, Vector3(3.0, 0.25, 0.32), true, m("kk_proto_electric"))
		inst(PR + "Primitive_Beam.gltf", lane, Vector3(0, 0, -0.68), 0.0, Vector3(3.0, 0.15, 0.08), false, pk)
		inst(PR + "Primitive_Beam.gltf", lane, Vector3(0, 0, 0.68), 0.0, Vector3(3.0, 0.15, 0.08), false, pk)
		# zain temdeglegee: 1 m tutamd zuraas, 2 m tutamd too
		for d in 13:
			var x = -6.0 + d
			mesh(lane, "Tick%d" % d, box(Vector3(0.05, 0.02, 1.2 if d % 2 == 0 else 0.6)), Vector3(x, 0.06, 0), m("marking_white"))
			if d % 2 == 0:
				var l = label(lane, "%d м" % d, Vector3(x, 0.07, 1.0), 40, Color(1, 1, 1), 0)
				l.rotation_degrees = Vector3(-90, 0, 0)
		# ehleh / duusah shugam
		mesh(lane, "StartLine", box(Vector3(0.18, 0.03, 1.3)), Vector3(-6, 0.07, 0), m("glow_cyan"))
		mesh(lane, "FinishLine", box(Vector3(0.18, 0.03, 1.3)), Vector3(6, 0.07, 0), m("glow_white"))
		label(lane, "%.1f м  налуу" % h, Vector3(-11, h + 1.2, 0), 52, Color(1, 1, 1), 0, true)
		# bombog (ehleh platform deer) - fizik daraagiin shatand
		var sp = SphereMesh.new()
		sp.radius = 0.22
		sp.height = 0.44
		mesh(lane, "Ball", sp, Vector3(-10.2, h + 0.22, 0), m(ball_mats[i]))
	# duusah numan haalga (Kenney racing - finish)
	var fin = inst(KR + "track-finish.glb", world, Vector3(6.5, 0, 0), 90.0, 1.05, false, m("kk_kenney_racing_cyan"))
	fin.name = "FinishArch"
	# onoonii sambar (holo)
	holo_screen(world, Vector3(1, 3.2, -10.5), 0.0, 6.0, 2.4, "ХУРД ХЭМЖИХ ТАЛБАЙ", "Зам: 12.0 м   ·   Хугацаа: --.- с\nДундаж хурд  v = s / t")
	inst(PR + "Pillar_A.gltf", world, Vector3(-2.2, 0, -10.6), 0.0, Vector3(1, 0.5, 1), true, pk)
	inst(PR + "Pillar_A.gltf", world, Vector3(4.2, 0, -10.6), 0.0, Vector3(1, 0.5, 1), true, pk)
	# ajiglaltiin talbai (observation pad) + suudal
	var obs = grp("ObservationArea", world)
	obs.position = Vector3(0, 0, 12.5)
	inst(SB + "landingpad_small.gltf", obs, Vector3(0, -0.6, 0), 0.0, Vector3(3.2, 1.3, 3.2), true, m("kk_spacebits_physics_cyan"))
	for k in 4:
		inst(FU + "chair_B.gltf", obs, Vector3(-2.4 + k * 1.6, 0.05, 0.8), 180.0, FS)
	inst(PR + "table_medium.gltf", obs, Vector3(0, 0.05, -1.0), 0.0, FS, true, pk)
	inst(SB + "lights.gltf", obs, Vector3(-4.2, 0, -1.5), 0.0, 2.4)
	inst(SB + "lights.gltf", obs, Vector3(4.2, 0, -1.5), 0.0, 2.4)
	holo_screen(obs, Vector3(0, 2.2, -2.6), 0.0, 3.2, 1.4, "Ажиглалтын цэг", "Аль налуу дээр бөмбөг хамгийн хурдан явах вэ? Таамаглалаа бич.")
	marker(obs, "Stopwatch", Vector3(0, 0.85, -1.0))
	marker(obs, "MeasuringTape", Vector3(0.6, 0.85, -1.0))
	# bagaj hadgalah baraa (Space Base garage)
	var shed = inst(SB + "basemodule_garage.gltf", world, Vector3(-15.5, 0, -9.5), 45.0, 2.6, true, m("kk_spacebits_physics_cyan"))
	shed.name = "EquipmentShed"
	inst(SB + "cargo_A.gltf", world, Vector3(-12.2, 0, -12.5), 20.0, 1.6, true)
	inst(PR + "Box_A.gltf", world, Vector3(-13.5, 0, -6.8), 10.0, FS, true)
	inst(PR + "Box_B.gltf", world, Vector3(-12.8, 0, -7.6), 50.0, FS, true)
	inst(PR + "target_stand_A.gltf", world, Vector3(9.5, 0, -8.5), -90.0, FS, true, pk)
	inst(PR + "target_stand_B.gltf", world, Vector3(9.5, 0, 8.5), -90.0, FS, true, pk)
	# tuurshiltiin tsegvvd
	station(world, "motion_speed", "Дундаж хурд", "Налууг сонго → бөмбөгийг тавь → 0 м-ээс 12 м хүртэлх хугацааг хэмж → v = s / t-г тооцоол. Налуу өөрчлөгдөхөд хурд яаж өөрчлөгдөх вэ?", Vector3(-14.5, 0, -1.0))
	station(world, "motion_compare", "Налуугийн харьцуулалт", "3 налууны үр дүнг харьцуул: өндөр нэмэгдэхэд дундаж хурд хэрхэн өөрчлөгдөж байна вэ?", Vector3(0, 0, 9.5))
	var root = save_scene(SD + "Physics/MotionSpeedPark/MotionSpeedPark.tscn")
	root.free()
	return null

# ---------------- B. Thermal Science Center (bombogor shilen) ----------------
func build_thermal_center():
	begin_scene("ThermalScienceCenter")
	var wm = m("kk_proto_thermal")
	var sides = 10
	var apo = 4.0 / (2.0 * tan(PI / sides))      # 6.155
	var rad = 4.0 / (2.0 * sin(PI / sides))      # 6.47
	var shell = grp("Shell", world)
	for i in sides:
		var a = TAU * i / sides                  # i=0 -> +Z (urd tal, oroh haalga)
		var dir = Vector3(sin(a), 0, cos(a))
		var path = PR + ("Wall_Doorway.gltf" if i == 0 else "Wall_Window_Open.gltf")
		inst(path, shell, dir * apo, rad_to_deg(a), 1.0, true, wm)
		var va = a + PI / sides
		inst(PR + "Pillar_A.gltf", shell, Vector3(sin(va), 0, cos(va)) * rad, rad_to_deg(va), 1.0, true, wm)
	# shal - 10 ontsogt disk (hanatai taarna)
	var fdisk = CylinderMesh.new()
	fdisk.top_radius = rad
	fdisk.bottom_radius = rad
	fdisk.height = 0.2
	fdisk.radial_segments = sides
	mesh(world, "Floor", fdisk, Vector3(0, -0.05, 0), m("lab_floor"), true, Vector3(0, 18, 0))
	# shilen bombogor + tsagirag
	var dome = SphereMesh.new()
	dome.radius = rad + 0.15
	dome.height = rad + 0.15
	dome.is_hemisphere = true
	dome.radial_segments = 20
	dome.rings = 6
	mesh(world, "GlassDome", dome, Vector3(0, 4.05, 0), m("glass_cyan"))
	mesh(world, "DomeRing", ring_mesh(rad + 0.25, 0.3), Vector3(0, 4.1, 0), m("glow_white"))
	mesh(world, "DomeCap", ring_mesh(1.3, 0.25), Vector3(0, 4.05 + rad - 0.35, 0), m("glow_cyan"))
	# ar talyn nemelt moduliud (Space Base) + hongil zam
	var ann = grp("Annexes", world)
	for side in [-1.0, 1.0]:
		var a2 = PI + side * 0.85
		var d2 = Vector3(sin(a2), 0, cos(a2))
		inst(SB + "basemodule_B.gltf", ann, d2 * 12.3, rad_to_deg(a2), 3.4, true, m("kk_spacebits_physics_cyan"))
		inst(SB + "tunnel_straight_A.gltf", ann, d2 * 9.5, rad_to_deg(a2) + 90.0, 3.2, true, m("kk_spacebits_physics_cyan"))
	inst(SB + "basemodule_E.gltf", ann, Vector3(0, 0, -13.2), 0.0, 3.0, true, m("kk_spacebits_physics_cyan"))
	inst(SB + "tunnel_straight_A.gltf", ann, Vector3(0, 0, -9.6), 90.0, 3.2, true, m("kk_spacebits_physics_cyan"))
	# temperaturyn zaagch baganuud (oroh hesgiin 2 tald)
	var ind = grp("TemperatureIndicators", world)
	for sx in [-1.0, 1.0]:
		var base = Vector3(sx * 3.4, 0, 8.6)
		var tube = CylinderMesh.new()
		tube.top_radius = 0.32
		tube.bottom_radius = 0.32
		tube.height = 4.2
		mesh(ind, "Tube", tube, base + Vector3(0, 2.1, 0), m("glass_cyan"))
		var fill = CylinderMesh.new()
		fill.top_radius = 0.2
		fill.bottom_radius = 0.2
		fill.height = 2.6 if sx < 0 else 1.4
		mesh(ind, "Fill", fill, base + Vector3(0, fill.height / 2 + 0.3, 0), m("glow_heat" if sx < 0 else "glow_cyan"))
		inst(PR + "Pillar_B.gltf", ind, base, 0.0, Vector3(1.3, 0.08, 1.3), true, wm)
		label(ind, "ХАЛУУН" if sx < 0 else "ХҮЙТЭН", base + Vector3(0, 4.6, 0), 40, Color(1, 0.75, 0.6) if sx < 0 else Color(0.7, 0.95, 1), 0, true)
	label(world, "ДУЛААНЫ ШИНЖЛЭХ УХААНЫ ТӨВ\nThermal Science Center", Vector3(0, 4.9, apo + 0.6), 64, Color(0.9, 0.98, 1))
	inst(SB + "lights.gltf", world, Vector3(-2.2, 0, 10.5), 0.0, 2.4)
	inst(SB + "lights.gltf", world, Vector3(2.2, 0, 10.5), 0.0, 2.4)
	# ---- dotor tal ----
	var inn = grp("Interior", world)
	var lab = m("kk_restaurant_lab")
	# ar taliin lab-iin shiree (restaurant counter -> tsagaan/tsenher)
	for k in 3:
		inst(RE + "kitchencounter_straight_A.gltf", inn, Vector3(-1.5 + k * 1.5, 0.05, -4.7), 0.0, FS, true, lab)
	# halaah station: zuuh (stove) -> burner-iin orond
	inst(RE + "stove_single.gltf", inn, Vector3(-4.1, 0.05, -1.4), 70.0, FS, true, lab)
	inst(RE + "pot_A.gltf", inn, Vector3(-4.1, 0.95, -1.4), 70.0, FS, false, lab)
	# horgoh station: horgogch (fridge)
	inst(RE + "fridge_A.gltf", inn, Vector3(4.2, 0.05, -1.2), -70.0, FS, true, lab)
	# tov shiree + shilen saw (jar -> shilen material)
	inst(FU + "table_medium_long.gltf", inn, Vector3(0, 0.05, 0.6), 0.0, FS, true)
	var jars = ["jar_A_medium", "jar_B_small", "jar_C_medium", "jar_A_small", "jar_D_small"]
	for k in jars.size():
		inst(RE + jars[k] + ".gltf", inn, Vector3(-0.8 + k * 0.4, 0.8, 0.5 + (k % 2) * 0.25), 0.0, FS * 0.8, false, m("glass_cyan"))
	inst(RE + "pot_B.gltf", inn, Vector3(0.7, 0.8, 0.9), 0.0, FS * 0.7, false, lab)
	for p in [Vector3(-1.2, 0.05, 2.0), Vector3(0.0, 0.05, 2.0), Vector3(1.2, 0.05, 2.0)]:
		inst(FU + "chair_stool.gltf", inn, p, 0.0, FS)
	inst(FU + "shelf_B_large_decorated.gltf", inn, Vector3(0, 1.75, -5.85), 0.0, FS)
	# temperaturyn delgetsvvd
	holo_screen(inn, Vector3(-4.6, 2.4, -2.8), 58.0, 2.4, 1.3, "ХАЛААХ", "T = 24.0 °C\nt = 0 с")
	holo_screen(inn, Vector3(4.6, 2.4, -2.8), -58.0, 2.4, 1.3, "ХӨРГӨХ", "T = 24.0 °C\nt = 0 с")
	holo_screen(inn, Vector3(0, 3.1, -5.6), 0.0, 3.6, 1.4, "Дулаан ба температур", "Q = c · m · ΔT\nУсыг халааж, хугацаанаас хамаарах температурын графикийг ажигла.")
	marker(inn, "Thermometer_Heating", Vector3(-4.1, 1.3, -1.4))
	marker(inn, "Thermometer_Cooling", Vector3(4.2, 1.3, -1.2))
	marker(inn, "Stopwatch", Vector3(0.4, 0.85, 0.3))
	marker(inn, "Beakers_Graduated", Vector3(-0.4, 0.85, 0.6))
	var light = OmniLight3D.new()
	light.name = "InteriorLight"
	light.light_color = Color(0.85, 0.95, 1.0)
	light.light_energy = 1.2
	light.omni_range = 9.0
	light.position = Vector3(0, 3.4, 0)
	own(light, world)
	station(inn, "thermal_heating", "Халаах туршилт", "Ус халаах савыг сонго → халаагчийг асаа → 30 с тутамд температурыг тэмдэглэ. 1 минутад температур хэдэн градусаар өссөн бэ?", Vector3(-2.6, 0.05, -1.2))
	station(inn, "thermal_cooling", "Хөргөх туршилт", "Халуун усыг хөргөх хэсэгт тавь → температурын бууралтыг ажигла. Хөргөлт яагаад эхэндээ хурдан, сүүлдээ удаан байдаг вэ?", Vector3(2.6, 0.05, -1.0))
	var root = save_scene(SD + "Physics/ThermalScienceCenter/ThermalScienceCenter.tscn")
	root.free()

# ---------------- C. Electrical Engineering Lab (geometrik) ----------------
func build_electrical_lab():
	begin_scene("ElectricalEngineeringLab")
	var wm = m("kk_proto_electric")
	var sb = m("kk_spacebits_physics_cyan")
	var shell = grp("Shell", world)
	# 12 x 8 m tegsh ontsogt tanhim
	for x in [-4.0, 0.0, 4.0]:
		inst(PR + ("Wall_Doorway.gltf" if x == 0.0 else "Wall_Window_Open.gltf"), shell, Vector3(x, 0, 4), 0.0, 1.0, true, wm)
		inst(PR + "Wall_Window_Closed.gltf", shell, Vector3(x, 0, -4), 180.0, 1.0, true, wm)
	for z in [-2.0, 2.0]:
		inst(PR + "Wall_Window_Open.gltf", shell, Vector3(-6, 0, z), -90.0, 1.0, true, wm)
		inst(PR + "Wall_Window_Open.gltf", shell, Vector3(6, 0, z), 90.0, 1.0, true, wm)
	for x in [-6.0, -2.0, 2.0, 6.0]:
		for z in [-4.0, 4.0]:
			inst(PR + "Pillar_A.gltf", shell, Vector3(x, 0, z), 0.0, Vector3(1, 1.15, 1), true, wm)
	inst(PR + "Pillar_A.gltf", shell, Vector3(-6, 0, 0), 0.0, Vector3(1, 1.15, 1), true, wm)
	inst(PR + "Pillar_A.gltf", shell, Vector3(6, 0, 0), 0.0, Vector3(1, 1.15, 1), true, wm)
	# shal
	for x in [-4, 0, 4]:
		for z in [-2, 2]:
			inst(PR + "Floor.gltf", world, Vector3(x, -0.45, z), 0.0, 1.0, true, wm)
	# deever: 2 tald hatuu, dund ni shilen tsonh (skylight)
	var roof = grp("Roof", world)
	for x in [-4.0, 4.0]:
		for z in [-2.0, 2.0]:
			inst(PR + "Floor.gltf", roof, Vector3(x, 4.0, z), 0.0, 1.0, false, wm)
	mesh(roof, "Skylight", box(Vector3(4.0, 0.12, 8.0)), Vector3(0, 4.3, 0), m("glass_cyan"))
	mesh(roof, "SkylightFrame", box(Vector3(4.2, 0.08, 0.2)), Vector3(0, 4.38, 4.0), m("glow_cyan"))
	mesh(roof, "RoofEdgeGlow", box(Vector3(12.4, 0.08, 0.12)), Vector3(0, 4.52, 4.25), m("glow_cyan"))
	# deever deer narnii zai (Space Base solarpanel)
	for x in [-5.0, -3.0, 3.0, 5.0]:
		for z in [-1.5, 1.5]:
			inst(SB + "solarpanel.gltf", roof, Vector3(x, 4.5, z), 0.0, 2.0)
	# urd talyn 2 "energiin tsamhag" (structure_tall + bolor)
	var towers = grp("EnergyPylons", world)
	for sx in [-1.0, 1.0]:
		inst(SB + "structure_tall.gltf", towers, Vector3(sx * 8.6, 0, 3.2), 0.0, Vector3(2.0, 2.6, 2.0), true, sb)
		var cr = MeshInstance3D.new()
		cr.name = "EnergyCrystal"
		cr.mesh = load("res://resources/crystal_mesh.res")
		cr.material_override = m("crystal_cyan")
		cr.position = Vector3(sx * 8.6, 5.6, 3.2)
		cr.scale = Vector3.ONE * 0.9
		cr.set_script(load("res://scripts/floating_crystal.gd"))
		own(cr, towers)
	inst(SB + "windturbine_tall.gltf", world, Vector3(9.5, 0, -6.5), -30.0, 3.0, true)
	# energiin noots (Space Base containers) - gadna talyn hadgalah heseg
	inst(SB + "containers_B.gltf", world, Vector3(-8.8, 0, -5.5), 15.0, 1.8, true)
	inst(SB + "containers_D.gltf", world, Vector3(-9.6, 0, -2.6), -20.0, 1.8, true)
	# ontsgoi oroh haalga: 2 bagana + deed dam + gereltei tuuz
	var gate = grp("Entrance", world)
	inst(PR + "Pillar_B.gltf", gate, Vector3(-2.5, 0, 5.6), 0.0, Vector3(1.2, 1.25, 1.2), true, wm)
	inst(PR + "Pillar_B.gltf", gate, Vector3(2.5, 0, 5.6), 0.0, Vector3(1.2, 1.25, 1.2), true, wm)
	inst(PR + "Primitive_Beam.gltf", gate, Vector3(0, 5.1, 5.6), 0.0, Vector3(1.45, 0.8, 0.9), false, wm)
	mesh(gate, "GateGlow", box(Vector3(5.6, 0.1, 0.1)), Vector3(0, 5.05, 6.08), m("glow_cyan"))
	label(gate, "ЦАХИЛГААН ИНЖЕНЕРЧЛЭЛИЙН ЛАБ\nElectrical Engineering Lab", Vector3(0, 6.3, 6.4), 56, Color(0.9, 0.98, 1))
	inst(SB + "lights.gltf", gate, Vector3(-3.8, 0, 7.6), 0.0, 2.4)
	inst(SB + "lights.gltf", gate, Vector3(3.8, 0, 7.6), 0.0, 2.4)
	# ---- dotor tal ----
	var inn = grp("Interior", world)
	var benches = [Vector3(-3.0, 0.05, -1.4), Vector3(3.0, 0.05, -1.4), Vector3(-3.0, 0.05, 1.6), Vector3(3.0, 0.05, 1.6)]
	for k in benches.size():
		var b: Vector3 = benches[k]
		inst(FU + "table_medium_long.gltf", inn, b, 0.0, FS, true)
		inst(FU + "chair_stool.gltf", inn, b + Vector3(-0.6, 0, 1.1), 0.0, FS)
		inst(FU + "chair_stool.gltf", inn, b + Vector3(0.6, 0, 1.1), 0.0, FS)
		inst(FU + "lamp_table.gltf", inn, b + Vector3(0.85, 0.75, -0.4), 0.0, FS)
		marker(inn, "CircuitKit_%d (battery, wires, resistor, bulb, switch, ammeter, voltmeter)" % (k + 1), b + Vector3(0, 0.8, 0))
		station(inn, "circuit_%d" % (k + 1), "Хэлхээний ширээ %d" % (k + 1), "Батарей, утас, резистор, чийдэн, унтраалгаас хэлхээ угсар. Амперметр, вольтметрээр I ба U-г хэмжээд R = U / I-г ол.", b + Vector3(0, 0, 1.9))
	inst(FU + "shelf_B_large_decorated.gltf", inn, Vector3(-5.7, 1.6, 0), 90.0, FS)
	inst(FU + "cabinet_medium.gltf", inn, Vector3(5.4, 0.05, 0), -90.0, FS, true)
	holo_screen(inn, Vector3(0, 2.4, -3.6), 0.0, 6.0, 2.2, "Омын хууль", "I = U / R\nБатарей (U) → Резистор (R) → Чийдэн → Амперметр (I)\nВольтметрийг зэрэгцээгээр холбоно")
	holo_screen(inn, Vector3(-5.6, 3.0, -2.4), 90.0, 2.0, 1.1, "U  = 4.5 В", "")
	holo_screen(inn, Vector3(5.6, 3.0, -2.4), -90.0, 2.0, 1.1, "I  = 0.30 А", "")
	var light = OmniLight3D.new()
	light.name = "InteriorLight"
	light.light_color = Color(0.8, 0.93, 1.0)
	light.light_energy = 1.0
	light.omni_range = 10.0
	light.position = Vector3(0, 3.5, 0)
	own(light, world)
	var root = save_scene(SD + "Physics/ElectricalEngineeringLab/ElectricalEngineeringLab.tscn")
	root.free()

# ---------------- D. Geometry Dimension (tusdaa hovogch aral) ----------------
func build_geometry_dimension():
	begin_scene("GeometryDimension")
	var mm = m("kk_proto_math")
	var sp = m("kk_spacebits_math_purple")
	# platform (Space Base landingpad - nil yagaan)
	inst(SB + "landingpad_large.gltf", world, Vector3(0, -0.15, 0), 22.5, Vector3(8.5, 0.4, 8.5), true, sp)
	# bagana + agaart hovoh tsagirag
	var ring = grp("PillarRing", world)
	for i in 8:
		var a = TAU * i / 8.0 + PI / 8.0
		inst(PR + "Pillar_A.gltf", ring, Vector3(sin(a), 0, cos(a)) * 9.2, rad_to_deg(a), Vector3(1.3, 1.6, 1.3), true, mm)
	mesh(ring, "HaloRing", ring_mesh(9.8, 0.35), Vector3(0, 7.0, 0), m("glow_purple"))
	mesh(ring, "HaloRing2", ring_mesh(6.0, 0.18), Vector3(0, 9.0, 0), m("glow_white"))
	# geometriin biet (5) - dugui bairshil, hovno, ergene
	var shapes = grp("FloatingShapes", world)
	var defs = []
	var bm = BoxMesh.new()
	bm.size = Vector3(1.6, 1.6, 1.6)
	defs.append(["Куб", bm, "V = a³"])
	var sm = SphereMesh.new()
	sm.radius = 0.95
	sm.height = 1.9
	defs.append(["Бөмбөрцөг", sm, "V = 4/3·π·r³"])
	var cy = CylinderMesh.new()
	cy.top_radius = 0.8
	cy.bottom_radius = 0.8
	cy.height = 1.8
	defs.append(["Цилиндр", cy, "V = π·r²·h"])
	var co = CylinderMesh.new()
	co.top_radius = 0.0
	co.bottom_radius = 0.95
	co.height = 1.9
	defs.append(["Конус", co, "V = 1/3·π·r²·h"])
	var py = CylinderMesh.new()
	py.top_radius = 0.0
	py.bottom_radius = 1.15
	py.height = 1.8
	py.radial_segments = 4
	defs.append(["Пирамид", py, "V = 1/3·S·h"])
	for i in defs.size():
		var a = TAU * i / defs.size() + PI
		var p = Vector3(sin(a), 0, cos(a)) * 5.6
		inst(PR + "Pillar_B.gltf", shapes, p, rad_to_deg(a), Vector3(1.6, 0.25, 1.6), true, mm)
		var g = MeshInstance3D.new()
		g.name = "Shape_" + str(i)
		g.mesh = defs[i][1]
		g.material_override = m("geo_shape")
		g.position = p + Vector3(0, 2.6, 0)
		g.set_script(load("res://scripts/floating_crystal.gd"))
		g.set("spin_speed", 0.25)
		g.set("bob_height", 0.25)
		own(g, shapes)
		label(shapes, defs[i][0] + "\n" + defs[i][2], p + Vector3(0, 4.3, 0), 44, Color(0.97, 0.92, 1), 0, true, Color(0.3, 0.15, 0.55))
	# tov: hemjees oorchloh tom shilen kub (V visualization)
	var center = grp("VolumeCore", world)
	var big = BoxMesh.new()
	big.size = Vector3(3, 3, 3)
	mesh(center, "GlassCube", big, Vector3(0, 2.2, 0), m("glass_purple"))
	var unit = BoxMesh.new()
	unit.size = Vector3(0.9, 0.9, 0.9)
	for x in 3:
		for z in 3:
			mesh(center, "UnitCube_%d_%d" % [x, z], unit, Vector3(-1 + x, 1.2, -1 + z), m("glow_purple"))
	label(center, "a = 3 м   ·   V = 3 × 3 × 3 = 27 м³\nДоод давхарга: 9 нэгж куб", Vector3(0, 4.4, 0), 48, Color(1, 1, 1), 0, true, Color(0.3, 0.15, 0.55))
	# 2D dvrsvvd - holo hanan deer
	var flat = grp("Shapes2D", world)
	flat.position = Vector3(-7.2, 0, -3.5)
	flat.rotation_degrees.y = 60.0
	var q = QuadMesh.new()
	q.size = Vector2(6.4, 3.0)
	mesh(flat, "Panel", q, Vector3(0, 2.2, 0), m("holo_purple"))
	var segs = [[3, "Гурвалжин\nS = ½·a·h"], [4, "Квадрат\nS = a²"], [6, "Зургаан өнцөгт"], [32, "Тойрог\nS = π·r²"]]
	for k in segs.size():
		var d = CylinderMesh.new()
		d.top_radius = 0.55
		d.bottom_radius = 0.55
		d.height = 0.06
		d.radial_segments = segs[k][0]
		mesh(flat, "Shape2D_%d" % k, d, Vector3(-2.4 + k * 1.6, 2.6, 0.05), m("glow_white"), false, Vector3(90, 0, 0))
		label(flat, segs[k][1], Vector3(-2.4 + k * 1.6, 1.5, 0.06), 30, Color(1, 1, 1), 0, false, Color(0.3, 0.15, 0.55))
	# hemjiltiin station (2)
	var st1 = Vector3(6.6, 0, -2.6)
	inst(PR + "table_medium.gltf", world, st1, -60.0, FS, true, mm)
	holo_screen(world, st1 + Vector3(0.5, 2.0, -0.8), -60.0, 2.6, 1.4, "Кубын хэмжээ", "a = 2 м\nS = 6a² = 24 м²\nV = a³ = 8 м³")
	station(world, "geo_cube", "Хэмжээ өөрчлөх", "Кубын ирмэгийг 1 → 2 → 3 м болго. Ирмэг 2 дахин ихсэхэд талбай болон эзлэхүүн хэд дахин өсөх вэ?", st1 + Vector3(-1.2, 0, 1.2), true)
	var st2 = Vector3(-1.5, 0, 7.4)
	inst(PR + "table_medium.gltf", world, st2, 170.0, FS, true, mm)
	holo_screen(world, st2 + Vector3(0, 2.0, 0.9), 170.0, 2.6, 1.4, "Цилиндр ба конус", "r = 1 м, h = 2 м\nV(цил) ≈ 6.28 м³\nV(конус) ≈ 2.09 м³")
	station(world, "geo_cone", "Цилиндр ба конус", "Ижил r, h-тай цилиндр ба конусын эзлэхүүнийг харьцуул. Хэд дахин ялгаатай вэ?", st2 + Vector3(1.6, 0, -1.0), true)
	marker(world, "DimensionSliders_UI", st1 + Vector3(0, 0.85, 0))
	# hovoh matematik temdegt
	var syms = ["π", "√", "Σ", "∞", "x²", "△"]
	for i in syms.size():
		var a = TAU * i / syms.size()
		var l = label(world, syms[i], Vector3(sin(a) * 12.5, 6.5 + (i % 2) * 1.5, cos(a) * 12.5), 160, Color(0.85, 0.7, 1), 0, true, Color(0.35, 0.15, 0.6))
		l.set_script(load("res://scripts/floating_crystal.gd"))
		l.set("spin_speed", 0.0)
	var light = OmniLight3D.new()
	light.name = "DimensionLight"
	light.light_color = Color(0.8, 0.65, 1.0)
	light.light_energy = 1.4
	light.omni_range = 16.0
	light.position = Vector3(0, 6.0, 0)
	own(light, world)
	var root = save_scene(SD + "Mathematics/GeometryDimension/GeometryDimension.tscn")
	root.free()

# ---------------- District: gazar, zam, gvvr, lab-uudyg holboh ----------------
func path_tiles(parent: Node3D, a: Vector3, b: Vector3, width := 3.0):
	# Kenney pavement (3m) tile-aar chuluun zam
	path_segs.append([a, b])
	var d = b - a
	d.y = 0
	var n = int(ceil(d.length() / 2.7))
	var rot = rad_to_deg(atan2(d.x, d.z))
	for i in n + 1:
		var p = a + d * (float(i) / max(n, 1))
		inst(KC + "pavement.glb", parent, Vector3(p.x, -0.03, p.z), rot, Vector3(width, 1.0, 3.0), true)

func near_path(p: Vector3, dist: float) -> bool:
	for s in path_segs:
		var a: Vector3 = s[0]
		var b: Vector3 = s[1]
		var ab = Vector2(b.x - a.x, b.z - a.z)
		var ap = Vector2(p.x - a.x, p.z - a.z)
		var t = clamp(ap.dot(ab) / max(ab.length_squared(), 0.001), 0.0, 1.0)
		if (ap - ab * t).length() < dist:
			return true
	return false

func is_reserved(p: Vector3) -> bool:
	for r in reserved:
		if Vector2(p.x - r[0].x, p.z - r[0].z).length() < r[1]:
			return true
	return near_path(p, 4.0)

func facing(from: Vector3, to: Vector3) -> float:
	var d = to - from
	return rad_to_deg(atan2(d.x, d.z))

func build_district(_a, _b, _c, _d):
	begin_scene("ScienceDistrict")
	# 1) hex gazar: 4 tovoos 5 hex radius-tai, gol araliin (<=6) gadna
	var centers = [Vector2i(1, -9), Vector2i(6, -12), Vector2i(-3, -10), Vector2i(2, -16)]
	var tiles := {}
	for q in range(-12, 14):
		for r in range(-24, 0):
			var c = Vector2i(q, r)
			if hexdist(c, Vector2i.ZERO) <= 6:
				continue
			if hexdist(c, Vector2i(6, -4)) <= 2:
				continue   # hurhreenii oir orchmyg choloolno
			var best = 99
			for ce in centers:
				best = min(best, hexdist(c, ce))
			if best <= 5:
				tiles[c] = best
	# geometry aral (tusdaa)
	var geo_c = Vector2i(-6, -19)
	var geo_tiles := {}
	for q in range(-10, -1):
		for r in range(-23, -15):
			var c = Vector2i(q, r)
			if hexdist(c, geo_c) <= 3:
				geo_tiles[c] = true
	var ground = grp("Ground", world)
	for c in tiles:
		if tiles[c] == 5 and rng.randf() < 0.25:
			continue
		inst(TILES + "base/hex_grass.gltf", ground, hexpos(c.x, c.y), 0.0, S, true)
	var geo_ground = grp("GeometryIsletGround", world)
	for c in geo_tiles:
		inst(TILES + "base/hex_grass.gltf", geo_ground, hexpos(c.x, c.y), 0.0, S, true)
	# 2) dood hadan hesgvvd
	var under = grp("Underside", world)
	var k = 0
	for ce in centers:
		var mi = MeshInstance3D.new()
		mi.name = "Underside%d" % k
		var msh = underside_mesh(5.2 * SQ3 * S, 13.0 * S, 31 + k)
		ResourceSaver.save(msh, "res://resources/district_underside_%d.res" % k)
		mi.mesh = load("res://resources/district_underside_%d.res" % k)
		mi.material_override = load(MAT + "island_rock.tres")
		mi.position = hexpos(ce.x, ce.y) + Vector3(0, -S + 0.05, 0)
		own(mi, under)
		k += 1
	var gm = MeshInstance3D.new()
	gm.name = "GeometryIsletUnderside"
	var gmsh = underside_mesh(3.3 * SQ3 * S, 9.0 * S, 77)
	ResourceSaver.save(gmsh, "res://resources/district_underside_geo.res")
	gm.mesh = load("res://resources/district_underside_geo.res")
	gm.material_override = load(MAT + "island_rock.tres")
	gm.position = P_GEO + Vector3(0, -S + 0.05, 0)
	own(gm, under)

	# 3) lab-uudyg bairluulah
	var labs = grp("Labs", world)
	var therm_dir = (P_PLAZA - P_THERMAL).normalized()
	var elec_dir = (P_PLAZA - P_ELEC).normalized()
	var t_rot = facing(P_THERMAL, P_PLAZA)
	var e_rot = facing(P_ELEC, P_PLAZA)
	var phys = grp("Physics", labs)
	var mp = inst(SD + "Physics/MotionSpeedPark/MotionSpeedPark.tscn", phys, P_MOTION, 0.0)
	mp.name = "MotionSpeedPark"
	var tc = inst(SD + "Physics/ThermalScienceCenter/ThermalScienceCenter.tscn", phys, P_THERMAL, t_rot)
	tc.name = "ThermalScienceCenter"
	var el = inst(SD + "Physics/ElectricalEngineeringLab/ElectricalEngineeringLab.tscn", phys, P_ELEC, e_rot)
	el.name = "ElectricalEngineeringLab"
	var mathg = grp("Mathematics", labs)
	var gd = inst(SD + "Mathematics/GeometryDimension/GeometryDimension.tscn", mathg, P_GEO, 0.0)
	gd.name = "GeometryDimension"
	reserved.append([P_PLAZA, 12.0])
	reserved.append([P_MOTION, 19.0])
	reserved.append([P_THERMAL, 16.0])
	reserved.append([P_ELEC, 14.0])
	reserved.append([P_GEO, 30.0])

	# 4) zamuud
	var paths = grp("StonePaths", world)
	var main_end = hexpos(1, -6)
	var t_ent = P_THERMAL + therm_dir * 8.5
	var e_ent = P_ELEC + elec_dir * 8.0
	var m_ent = P_MOTION + Vector3(-15.0, 0, 2.6)
	path_tiles(paths, main_end, P_PLAZA)
	path_tiles(paths, P_PLAZA, t_ent)
	path_tiles(paths, P_PLAZA, e_ent)
	path_tiles(paths, P_PLAZA, m_ent)
	path_tiles(paths, m_ent, P_MOTION + Vector3(-10.0, 0, 2.6))
	# 5) shilen gvvr: Electrical lab -> Geometry aral
	var best_d = 1e9
	var ba = Vector3.ZERO
	var bb = Vector3.ZERO
	for c in tiles:
		if hexdist(c, Vector2i(2, -16)) > 4:
			continue
		for g in geo_tiles:
			var d = hexpos(c.x, c.y).distance_to(hexpos(g.x, g.y))
			if d < best_d:
				best_d = d
				ba = hexpos(c.x, c.y)
				bb = hexpos(g.x, g.y)
	var dir = (bb - ba).normalized()
	var a_edge = ba + dir * (SQ3 * S * 0.55)
	var b_edge = bb - dir * (SQ3 * S * 0.55)
	build_glass_bridge(a_edge, b_edge)
	# lab-iig toiruulj (zvvn tald ni) gvvr ruu
	var eb = Basis(Vector3.UP, deg_to_rad(e_rot))
	var w1 = P_ELEC + eb * Vector3(-11.5, 0, 6.5)
	var w2 = P_ELEC + eb * Vector3(-12.5, 0, -7.5)
	path_tiles(paths, e_ent, w1)
	path_tiles(paths, w1, w2)
	path_tiles(paths, w2, ba + dir * 1.0)
	# waypoint-uud (test, daraa ni NPC/navigation-d)
	var wp = grp("Waypoints", world)
	var wps = {"MainPathEnd": main_end, "Plaza": P_PLAZA, "ThermalEntrance": t_ent, "ElectricalEntrance": e_ent, "MotionEntrance": m_ent, "ElecWest1": w1, "ElecWest2": w2, "BridgeStart": ba, "BridgeEnd": bb, "GeometryGate": P_GEO - dir * 12.5}
	for k2 in wps:
		var mk = Marker3D.new()
		mk.name = k2
		mk.position = wps[k2]
		own(mk, wp)
	path_tiles(paths, bb - dir * 1.0, P_GEO + dir * -11.0)
	# geometry aral-iin oroh haalga
	var gate = grp("GeometryGate", world)
	var gp = P_GEO - dir * 12.5
	var grot = rad_to_deg(atan2(dir.x, dir.z))
	inst(PR + "Primitive_Doorway.gltf", gate, gp, grot, Vector3(1.4, 1.5, 0.6), true, m("kk_proto_math"))
	mesh(gate, "GateRing", ring_mesh(2.6, 0.22), gp + Vector3(0, 7.6, 0), m("glow_purple"), false, Vector3(90, grot, 0))
	label(gate, "ГЕОМЕТРИЙН ХЭМЖЭЭС\nGeometry Dimension", gp + Vector3(0, 6.6, 0) - dir * 0.6, 60, Color(0.97, 0.9, 1), grot + 180.0, false, Color(0.35, 0.15, 0.6))
	reserved.append([gp, 4.0])

	# 6) plaza: Kenney pavement + fountain + temdeg
	var plaza = grp("SciencePlaza", world)
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			inst(KC + "pavement.glb", plaza, P_PLAZA + Vector3(x * 6, -0.03, z * 6), 0.0, Vector3(6, 1, 6), true)
	inst(KC + "pavement-fountain.glb", plaza, P_PLAZA + Vector3(0, -0.02, 0), 0.0, Vector3(6, 3.5, 6), true)
	var sign_pos = P_PLAZA + Vector3(0, 0, -8.2)
	inst(SB + "structure_tall.gltf", plaza, sign_pos, 0.0, Vector3(1.6, 2.4, 1.0), true, m("kk_spacebits_physics_cyan"))
	label(plaza, "ШИНЖЛЭХ УХААНЫ ДҮҮРЭГ\nScience District", sign_pos + Vector3(0, 6.0, 0.95), 72, Color(0.92, 0.98, 1))
	var cr = MeshInstance3D.new()
	cr.name = "PlazaCrystal"
	cr.mesh = load("res://resources/floating_gem_mesh.res")
	cr.material_override = m("crystal_cyan")
	cr.position = P_PLAZA + Vector3(0, 6.5, 0)
	cr.scale = Vector3.ONE * 0.6
	cr.set_script(load("res://scripts/floating_crystal.gd"))
	own(cr, plaza)
	for c4 in [Vector3(-8.5, 0, -8.5), Vector3(8.5, 0, -8.5), Vector3(-8.5, 0, 8.5), Vector3(8.5, 0, 8.5)]:
		inst(SB + "lights.gltf", plaza, P_PLAZA + c4, 0.0, 3.0)
	# chiglel zaasan temdeg
	var signs = [[t_ent, "Дулааны төв"], [e_ent, "Цахилгааны лаб"], [m_ent, "Хөдөлгөөн & Хурд"], [main_end, "Академи"]]
	for s in signs:
		var d2 = (s[0] - P_PLAZA)
		d2.y = 0
		var sp = P_PLAZA + d2.normalized() * 10.5 + Vector3(d2.normalized().z, 0, -d2.normalized().x) * 2.2
		inst(PR + "Pillar_B.gltf", plaza, sp, 0.0, Vector3(0.6, 0.6, 0.6), true, m("kk_proto_thermal"))
		label(plaza, "→ " + s[1], sp + Vector3(0, 3.0, 0), 50, Color(1, 1, 1), 0, true)
	# Motion park-iin modnuud (baigaliin ongo)
	# 7) mod, chuluu, tsetseg - zam, lab-aas holuur
	var nature = grp("Nature", world)
	var tree_models = ["trees_A_medium", "trees_B_medium", "tree_single_A", "tree_single_B", "trees_A_small", "trees_B_small"]
	var tree_cols = []
	for c in tiles:
		var p = hexpos(c.x, c.y)
		if is_reserved(p) or not ground_has(ground, p):
			continue
		var roll = rng.randf()
		if roll < 0.5:
			var off = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)) * S
			inst(NAT + tree_models[rng.randi() % tree_models.size()] + ".gltf", nature, p + off, rng.randf_range(0, 360), S * rng.randf_range(1.2, 1.5))
			tree_cols.append(p + off)
		elif roll < 0.62 and tiles[c] >= 4:
			var hm = ["hills_A_trees", "hill_single_B", "mountain_B_grass_trees"][rng.randi() % 3]
			inst(NAT + hm + ".gltf", nature, p, rng.randf_range(0, 360), S * 1.05, true)
		elif roll < 0.8:
			var rk = ["rock_single_A", "rock_single_B", "rock_single_D"][rng.randi() % 3]
			inst(NAT + rk + ".gltf", nature, p + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2)), rng.randf_range(0, 360), S * rng.randf_range(1.4, 2.2))
	# geometry aral deer - mod hamgiin zahad
	for g in geo_tiles:
		var p = hexpos(g.x, g.y)
		if hexdist(g, geo_c) == 3 and rng.randf() < 0.35 and not near_path(p, 5.0) and p.distance_to(gp) > 6.0:
			inst(NAT + "tree_single_B.gltf", nature, p, rng.randf_range(0, 360), S * 1.3)
			tree_cols.append(p)
	# 8) collision: gazar/zam (trimesh) + mod (cylinder)
	var body_tr = StaticBody3D.new()
	body_tr.name = "TreeColliders"
	own(body_tr, world)
	for i in tree_cols.size():
		var cs = CollisionShape3D.new()
		cs.name = "Tree%d" % i
		var cyl = CylinderShape3D.new()
		cyl.radius = 0.8
		cyl.height = 8.0
		cs.shape = cyl
		cs.position = tree_cols[i] + Vector3(0, 4, 0)
		own(cs, body_tr)
	var shape = ConcavePolygonShape3D.new()
	shape.set_faces(col_faces)
	shape.backface_collision = true
	ResourceSaver.save(shape, "res://resources/district_collision.res")
	var body = StaticBody3D.new()
	body.name = "GroundCollision"
	own(body, world)
	var cs2 = CollisionShape3D.new()
	cs2.name = "Trimesh"
	cs2.shape = load("res://resources/district_collision.res")
	own(cs2, body)
	var ps = PackedScene.new()
	ps.pack(world)
	print("district: ", ResourceSaver.save(ps, SD + "ScienceDistrict.tscn"), " tiles=", tiles.size(), " geo=", geo_tiles.size(), " faces=", col_faces.size() / 3, " bridge=", best_d)

func ground_has(_g, _p) -> bool:
	return true

func build_glass_bridge(a: Vector3, b: Vector3):
	var br = grp("GlassBridge", world)
	var d = b - a
	d.y = 0
	var L = d.length()
	var mid = (a + b) * 0.5
	br.position = Vector3(mid.x, 0, mid.z)
	br.rotation_degrees.y = rad_to_deg(atan2(d.x, d.z))
	var deck = mesh(br, "Deck", box(Vector3(3.2, 0.25, L + 2.0)), Vector3(0, -0.12, 0), m("glass_floor"))
	mesh(br, "Frame", box(Vector3(3.4, 0.12, L + 2.0)), Vector3(0, -0.32, 0), m("glow_white"))
	for sx in [-1.0, 1.0]:
		mesh(br, "Rail", box(Vector3(0.06, 1.0, L + 2.0)), Vector3(sx * 1.6, 0.5, 0), m("glass_cyan"))
		mesh(br, "RailTop", box(Vector3(0.12, 0.08, L + 2.0)), Vector3(sx * 1.6, 1.02, 0), m("glow_cyan"))
		mesh(br, "EdgeGlow", box(Vector3(0.1, 0.06, L + 2.0)), Vector3(sx * 1.55, 0.03, 0), m("glow_cyan"))
	for e in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			inst(SB + "lights.gltf", br, Vector3(sx * 2.3, 0, e * (L / 2 + 1.0)), 0.0, 2.4)
	# collision: deck + hashlaga
	var body = StaticBody3D.new()
	body.name = "BridgeCollision"
	own(body, br)
	var parts = [[Vector3(3.2, 0.25, L + 2.0), Vector3(0, -0.12, 0)], [Vector3(0.1, 1.1, L + 2.0), Vector3(-1.6, 0.55, 0)], [Vector3(0.1, 1.1, L + 2.0), Vector3(1.6, 0.55, 0)]]
	for p in parts:
		var cs = CollisionShape3D.new()
		var bs = BoxShape3D.new()
		bs.size = p[0]
		cs.shape = bs
		cs.position = p[1]
		own(cs, body)
	print("glass bridge length ", L)
