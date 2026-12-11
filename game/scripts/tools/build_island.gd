extends SceneTree
# =====================================================================
# EduIsland - 1-r aral (Magic Academy Isle) uusgegch script
# Ajilluulah:  godot --headless --path . -s res://scripts/tools/build_island.gd
# Ur dun:      res://scenes/main/main_island.tscn
#              res://scenes/characters/player.tscn
#              res://resources/*.res (mesh, collision)
# Asset: KayKit Medieval Hexagon Pack + KayKit Adventurers (CC0)
# Hex tile hemjee: 2 negj orgontei, 1 negj ondortoi. Buh yumiig S dahin tomruulna.
# =====================================================================

const S := 3.0                     # delhiin masshtab (1 hex = 6 m)
const R := 6                       # araliin radius (hex-eer)
const SQ3 := 1.7320508

const TILES := "res://assets/islands/kaykit_hexagon_tiles/"
const BLD := "res://assets/buildings/kaykit_hexagon/"
const NAT := "res://assets/nature/kaykit_hexagon/nature/"
const PROPS := "res://assets/nature/kaykit_hexagon/props/"

var rng := RandomNumberGenerator.new()
var world: Node3D
var col_faces := PackedVector3Array()   # alhaj boloh gadarguud (trimesh)
var tree_cols: Array = []               # [Vector3 pos, radius, height]
var tile_kind := {}                     # Vector2i -> "grass"/"road"/"river"/...
var used := {}                          # deer ni yum tavisan tile
var flower_spots: Array = []

# ---------- tuslah funktsuud ----------
func hexpos(q: float, r: float) -> Vector3:
	return Vector3(2.0 * (q + r * 0.5), 0.0, SQ3 * r) * S

func hexdist(a: Vector2i, b: Vector2i) -> int:
	var dq = a.x - b.x
	var dr = a.y - b.y
	return int((abs(dq) + abs(dr) + abs(dq + dr)) / 2)

func inst(path: String, parent: Node, pos: Vector3, rot_deg := 0.0, scl := S, solid := false) -> Node3D:
	var n: Node3D = load(path).instantiate()
	parent.add_child(n)
	n.owner = world
	n.position = pos
	n.rotation_degrees.y = rot_deg
	n.scale = Vector3.ONE * scl
	n.name = path.get_file().get_basename()
	if solid:
		add_faces(n)
	return n

func add_faces(n: Node3D):
	# mesh-iin gadargiig collision-d nemne (delhiin koordinatad)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var xf: Transform3D = world_xf(mi)
		var f: PackedVector3Array = mi.mesh.get_faces()
		for v in f:
			col_faces.append(xf * v)

func world_xf(n: Node) -> Transform3D:
	# _init() dotor global_transform ajillahgui (tree-d orood amjaagui) tul gar argaar tootsno
	var t: Transform3D = n.transform
	var p = n.get_parent()
	while p != null and p != world:
		if p is Node3D:
			t = p.transform * t
		p = p.get_parent()
	return t

func node(name: String, parent: Node) -> Node3D:
	var n = Node3D.new()
	n.name = name
	parent.add_child(n)
	n.owner = world
	return n

# ---------- mesh generators (bolor, araliin dood hesag, tsetseg) ----------
func make_material(col: Color, emission := 0.0, rough := 0.85, vcol := false) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	if vcol:
		m.vertex_color_use_as_albedo = true
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = emission
	return m

func crystal_mesh() -> ArrayMesh:
	# 6 taltai prizm + oroi deer ni shovgor (low-poly bolor)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n = 6
	var r = 0.35
	var h = 1.6
	var tip = Vector3(0, h + 0.7, 0)
	for i in n:
		var a0 = TAU * i / n
		var a1 = TAU * (i + 1) / n
		var b0 = Vector3(cos(a0) * r, 0, sin(a0) * r)
		var b1 = Vector3(cos(a1) * r, 0, sin(a1) * r)
		var t0 = b0 + Vector3(0, h, 0)
		var t1 = b1 + Vector3(0, h, 0)
		for v in [b0, t0, t1, b0, t1, b1, t0, tip, t1]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func gem_mesh() -> ArrayMesh:
	# agaart hovoh tom bolor (sunagsan octahedron)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top = Vector3(0, 2.6, 0)
	var bot = Vector3(0, -2.0, 0)
	var n = 6
	for i in n:
		var a0 = TAU * i / n
		var a1 = TAU * (i + 1) / n
		var p0 = Vector3(cos(a0), 0, sin(a0))
		var p1 = Vector3(cos(a1), 0, sin(a1))
		for v in [p0, top, p1, p1, bot, p0]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func underside_mesh(radius: float, depth: float, seed_v: int) -> ArrayMesh:
	# hovogch araliin dood talyn hadan shovgor - flat shading, vertex color
	var r2 = RandomNumberGenerator.new()
	r2.seed = seed_v
	var seg = 18
	var rings = 7
	var pts = []   # ring bvr deh tseguud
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
	# deed tal (tile-uudiin dor baigaa tul haragdahgui, gehdee nuh bitguuleh)
	st.set_color(cols[0])
	for i in seg:
		for v in [Vector3.ZERO, pts[0][(i + 1) % seg], pts[0][i]]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func flower_mesh() -> ArrayMesh:
	# jijig 5 delbeetei tsetseg + ish (multimesh-d ashiglana)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h = 0.35
	# ish (nogoon)
	st.set_color(Color(0.30, 0.55, 0.25))
	for v in [Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0), Vector3(0, h, 0.0), Vector3(0, 0, -0.02), Vector3(0, 0, 0.02), Vector3(0, h, 0)]:
		st.add_vertex(v)
	# delbee (tsagaan -> instance color-oor budna)
	for i in 5:
		var a0 = TAU * i / 5.0
		var a1 = a0 + 0.9
		st.set_color(Color(1, 1, 1))
		var c = Vector3(0, h, 0)
		for v in [c, c + Vector3(cos(a0), 0.05, sin(a0)) * 0.14, c + Vector3(cos(a1), 0.05, sin(a1)) * 0.14]:
			st.add_vertex(v)
	# tov (shar)
	st.set_color(Color(1.0, 0.85, 0.3))
	for i in 5:
		var a0 = TAU * i / 5.0
		var a1 = TAU * (i + 1) / 5.0
		var c = Vector3(0, h + 0.04, 0)
		for v in [c, Vector3(cos(a0) * 0.045, h + 0.03, sin(a0) * 0.045), Vector3(cos(a1) * 0.045, h + 0.03, sin(a1) * 0.045)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func grass_tuft_mesh() -> ArrayMesh:
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a = TAU * i / 4.0 + 0.3
		var d = Vector3(cos(a), 0, sin(a))
		var side = Vector3(-d.z, 0, d.x) * 0.05
		var top = d * 0.12 + Vector3(0, 0.38 + 0.08 * (i % 2), 0)
		st.set_color(Color(0.35, 0.62, 0.26))
		st.add_vertex(-side)
		st.add_vertex(side)
		st.set_color(Color(0.62, 0.82, 0.38))
		st.add_vertex(top)
	st.generate_normals()
	return st.commit()

func waterfall_mesh(width: float, height: float, outward: float) -> ArrayMesh:
	# ereg deerees gadagshaa muruilj doosh unah tuuz (ribbon)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols = 6
	var rows = 24
	var grid = []
	for j in rows + 1:
		var s = float(j) / rows
		var row = []
		for i in cols + 1:
			var u = float(i) / cols
			var x = (u - 0.5) * width * (1.0 + s * 0.35)
			var z = outward * sqrt(s) + s * 1.5
			var y = -height * s * s * 0.15 - height * s * 0.85
			row.append([Vector3(x, y, z), Vector2(u, s)])
		grid.append(row)
	for j in rows:
		for i in cols:
			var a = grid[j][i]
			var b = grid[j][i + 1]
			var c = grid[j + 1][i]
			var d = grid[j + 1][i + 1]
			for p in [a, b, c, b, d, c]:
				st.set_uv(p[1])
				st.add_vertex(p[0])
	st.generate_normals()
	return st.commit()

# ---------- undsen build ----------
func _init():
	# HOLDOOSON (2026-12-11): scene-uud odoo undsen eh. Ene builder scene-iig DARJ bichne.
	# Zaaval ajilluulah bol: godot --headless --path . -s <ene file> -- --force
	if not OS.get_cmdline_user_args().has("--force"):
		print("Builder holdooson. Editor-oor hiisen oorchlolt ustahaas sergiilj ajilluulsangui. --force nem.")
		quit()
		return
	rng.seed = 20261210
	world = Node3D.new()
	world.name = "MainIsland"
	get_root().add_child(world)

	build_environment()
	var island = node("MagicAcademyIsle", world)
	build_ground(island)
	build_underside(island)
	build_academy(island)
	build_river_and_waterfall(island)
	build_forest_and_details(island)
	build_crystals(island)
	build_spawn_islet(island)
	build_flora(island)
	build_clouds()
	build_collision(island)
	# Science District (tusad builder-eer uusgesen scene)
	var sd = inst("res://scenes/science_district/ScienceDistrict.tscn", world, Vector3.ZERO, 0.0, 1.0)
	sd.name = "ScienceDistrict"
	add_player()
	add_hud()

	var ps = PackedScene.new()
	var err = ps.pack(world)
	print("pack: ", err)
	err = ResourceSaver.save(ps, "res://scenes/main/main_island.tscn")
	print("save main_island.tscn: ", err)
	quit()

func build_environment():
	var we = WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env = Environment.new()
	var sky = Sky.new()
	var sm = ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.30, 0.52, 0.88)
	sm.sky_horizon_color = Color(0.78, 0.86, 0.97)
	sm.sky_curve = 0.12
	sm.ground_bottom_color = Color(0.62, 0.74, 0.92)
	sm.ground_horizon_color = Color(0.80, 0.87, 0.97)
	sm.ground_curve = 0.05
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.1
	env.fog_enabled = true
	env.fog_light_color = Color(0.80, 0.87, 0.97)
	env.fog_density = 0.0012
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.08
	we.environment = env
	world.add_child(we)
	we.owner = world

	var sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 140.0
	sun.rotation_degrees = Vector3(-42, -38, 0)
	world.add_child(sun)
	sun.owner = world

func build_ground(island: Node3D):
	var ground = node("Ground", island)
	# 1) ali tile-uud araliin hesag ve
	var keep_edge = [Vector2i(6, 0), Vector2i(6, -4), Vector2i(6, -3), Vector2i(5, -4), Vector2i(6, -1), Vector2i(6, -2), Vector2i(5, 1)]
	for q in range(-R, R + 1):
		for r in range(-R, R + 1):
			var c = Vector2i(q, r)
			var d = hexdist(c, Vector2i.ZERO)
			if d > R:
				continue
			if d == R and not keep_edge.has(c) and c.y > -3 and rng.randf() < 0.35:   # hoid tal - Science District-tei niilne
				continue   # zahyn zarim tile-iig hasaj silhouette-g baigaliin bolgono
			tile_kind[c] = "grass"
	# 2) zam (spawn gvvr -> akademi)
	for q in range(0, R + 1):
		tile_kind[Vector2i(q, 0)] = "road"
	# 2b) Science District ruu hoid zam: (1,-1) .. (1,-6)
	for r in range(-6, 0):
		tile_kind[Vector2i(1, r)] = "road_n"
	# 3) gol: (0,2) -> (6,-4), (1,-1) chigleld; (2,0) deer zamtai ogtlolno
	for k in range(-2, 5):
		var c = Vector2i(2 + k, -k)
		tile_kind[c] = "crossing" if k == 0 else "river"
	tile_kind[Vector2i(-1, 3)] = "grass"
	for c in tile_kind:
		var p = hexpos(c.x, c.y)
		var k = tile_kind[c]
		var path = TILES + "base/hex_grass.gltf"
		var rot = 0.0
		if k == "road_n":
			path = TILES + "roads/hex_road_A.gltf"
			rot = 120.0  # (0,-1) chiglel - hoid zug ruu
		elif k == "road":
			path = TILES + "roads/hex_road_A.gltf"
			rot = 0.0   # road_A anhnaasaa X tenhlegiin daguu
		elif k == "river":
			path = TILES + "rivers/hex_river_A.gltf"
			rot = 60.0  # hex-iig zovhon 60 gradusaar ergvvlne
		elif k == "crossing":
			path = TILES + "rivers/hex_river_crossing_A.gltf"
			rot = 60.0
		inst(path, ground, p, rot, S, true)
		if k == "grass":
			flower_spots.append(c)

func build_underside(island: Node3D):
	var mesh = underside_mesh((R * SQ3 - 0.2) * S, 16.0 * S, 7)
	ResourceSaver.save(mesh, "res://resources/island_underside_mesh.res")
	var mi = MeshInstance3D.new()
	mi.name = "IslandUnderside"
	mi.mesh = load("res://resources/island_underside_mesh.res")
	mi.material_override = load("res://assets/materials/island_rock.tres")
	mi.position = Vector3(0, -1.0 * S + 0.05, 0)
	island.add_child(mi)
	mi.owner = world

func build_academy(island: Node3D):
	var ac = node("MagicAcademy", island)
	var c = Vector2i(-2, 0)
	for t in tile_kind.keys():
		if hexdist(t, c) <= 2 and tile_kind[t] == "grass":
			used[t] = true
	# tov barilga - tsenher shiltgeen (akademiin gol bair)
	var castle = inst(BLD + "blue/building_castle_blue.gltf", ac, hexpos(-2, 0), 90.0, S * 1.9, true)
	castle.name = "AcademyCastle"
	# 4 bulan deer tsamhag (tower)
	var t1 = inst(BLD + "blue/building_tower_B_blue.gltf", ac, hexpos(0, -2), 90.0, S * 1.6, true)
	var t2 = inst(BLD + "blue/building_tower_B_blue.gltf", ac, hexpos(-2, 2), 90.0, S * 1.6, true)
	var t3 = inst(BLD + "blue/building_tower_A_blue.gltf", ac, hexpos(-2, -2), 90.0, S * 1.7, true)
	var t4 = inst(BLD + "blue/building_tower_A_blue.gltf", ac, hexpos(-4, 2), 90.0, S * 1.7, true)
	t1.name = "ObservatoryTower_E"
	t2.name = "ObservatoryTower_W"
	t3.name = "MageTower_N"
	t4.name = "MageTower_S"
	# nomiin san (library) - sum barilga
	var lib = inst(BLD + "blue/building_church_blue.gltf", ac, hexpos(-1, -4), 150.0, S * 1.6, true)
	lib.name = "Library"
	used[Vector2i(-1, -4)] = true
	# hanatai hashaa - ornii ugsrah tsamhaguudiig holbono
	var walls = node("Walls", ac)
	inst(BLD + "neutral/wall_straight.gltf", walls, hexpos(-1, -1) + Vector3(0, 0, -0.4 * S), 90.0, S * 1.2, true)
	inst(BLD + "neutral/wall_straight.gltf", walls, hexpos(-2, 1) + Vector3(0, 0, 0.4 * S), 90.0, S * 1.2, true)
	# daluu (flag) - zamyn hoyor tald
	for p in [hexpos(1, 0) + Vector3(0, 0, -1.4 * S), hexpos(1, 0) + Vector3(0, 0, 1.4 * S), hexpos(3, 0) + Vector3(0, 0, -1.4 * S), hexpos(3, 0) + Vector3(0, 0, 1.4 * S)]:
		inst(PROPS + "flag_blue.gltf", ac, p, 90.0, S * 1.4)
	# jijig dagaldah barilga - ajiglaltiin tsamhag (windmill = "salhin tsag")
	var wm = inst(BLD + "blue/building_windmill_blue.gltf", ac, hexpos(-4, -1), 120.0, S * 1.3, true)
	wm.name = "WindClockTower"
	used[Vector2i(-4, -1)] = true

func build_river_and_waterfall(island: Node3D):
	var w = node("Water", island)
	# golyn ehlel - uulnaas garch baigaa bulag
	var m = inst(NAT + "mountain_C_grass_trees.gltf", w, hexpos(-1, 3), 0.0, S * 1.3, true)
	m.name = "SpringMountain"
	used[Vector2i(-1, 3)] = true
	# gvvr - zam golyg ogtoloh gazar
	var br = inst(BLD + "neutral/building_bridge_A.gltf", w, hexpos(2, 0), 60.0, S, true)
	br.name = "RiverBridge"
	# usan urgamal
	inst(NAT + "waterlily_A.gltf", w, hexpos(3, -1) + Vector3(0.4, 0, 0.3) * S, 20.0, S)
	inst(NAT + "waterlily_B.gltf", w, hexpos(5, -3) + Vector3(-0.3, 0, 0.2) * S, 80.0, S)
	inst(NAT + "waterplant_A.gltf", w, hexpos(4, -2) + Vector3(0.5, 0, -0.2) * S, 0.0, S)
	# hurhree - (6,-4) tile-iin gadna zahaas (1,-1) chigleld
	var edge_dir = (hexpos(1, -1) - hexpos(0, 0)).normalized()
	var lip = hexpos(6, -4) + edge_dir * (SQ3 * 0.5 * S) + Vector3(0, -0.12 * S, 0)
	var wf_mesh = waterfall_mesh(1.3 * S, 55.0, 4.0)
	ResourceSaver.save(wf_mesh, "res://resources/waterfall_mesh.res")
	var wf = MeshInstance3D.new()
	wf.name = "Waterfall"
	wf.mesh = load("res://resources/waterfall_mesh.res")
	wf.material_override = load("res://assets/materials/waterfall.tres")
	wf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.add_child(wf)
	wf.owner = world
	wf.position = lip
	wf.basis = Basis.looking_at(-edge_dir, Vector3.UP)   # +Z = edge_dir
	# hurhreenii dood heseg - uulnad uusna
	var mist_pos = lip + edge_dir * 7.0 + Vector3(0, -50, 0)
	var cl = inst(NAT + "cloud_big.gltf", w, mist_pos, 30.0, S * 3.2)
	cl.name = "WaterfallMistCloud"
	var p = GPUParticles3D.new()
	p.name = "WaterfallMist"
	p.amount = 24
	p.lifetime = 3.0
	p.position = lip + edge_dir * 5.5 + Vector3(0, -40, 0)
	var pm = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 3.0
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.5
	pm.gravity = Vector3(0, 0.3, 0)
	pm.scale_min = 2.0
	pm.scale_max = 4.0
	var curve = CurveTexture.new()
	var cv = Curve.new()
	cv.add_point(Vector2(0, 0.2))
	cv.add_point(Vector2(0.5, 1.0))
	cv.add_point(Vector2(1, 0.0))
	curve.curve = cv
	pm.alpha_curve = curve
	p.process_material = pm
	var qm = QuadMesh.new()
	qm.size = Vector2(1.5, 1.5)
	var mm = StandardMaterial3D.new()
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mm.vertex_color_use_as_albedo = true
	mm.albedo_color = Color(1, 1, 1, 0.55)
	var gt = GradientTexture2D.new()
	var g = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	mm.albedo_texture = gt
	qm.material = mm
	p.draw_pass_1 = qm
	w.add_child(p)
	p.owner = world
	# ereg deer jijig chuluu - hurhree ehleh gazar
	inst(NAT + "rock_single_C.gltf", w, hexpos(6, -4) + Vector3(-0.55, 0, -0.55) * S, 40.0, S * 2.0)
	inst(NAT + "rock_single_E.gltf", w, hexpos(6, -4) + Vector3(0.75, 0, 0.3) * S, 10.0, S * 2.2)

func build_forest_and_details(island: Node3D):
	var forest = node("Forest", island)
	var rocks = node("Rocks", island)
	var hills = node("Hills", island)
	var tree_models = ["trees_A_large", "trees_A_medium", "trees_B_large", "trees_B_medium"]
	var single = ["tree_single_A", "tree_single_B"]
	for c in tile_kind.keys():
		if tile_kind[c] != "grass" or used.has(c):
			continue
		var d = hexdist(c, Vector2i.ZERO)
		var p = hexpos(c.x, c.y)
		var near_road = abs(c.y) <= 1 and c.x >= 0
		# ou mod: urd zvg (r>=2, q<=1) bolon baruun hoino talyn bulan
		var is_forest = (c.y >= 2 and c.x <= 1) or (c.x <= -3 and c.y <= -1 and c.x + c.y <= -5)
		if is_forest and not near_road:
			var mdl = tree_models[rng.randi() % tree_models.size()]
			inst(NAT + mdl + ".gltf", forest, p, rng.randf_range(0, 360), S * 1.35)
			tree_cols.append([p, 0.9 * S, 3.5 * S])
			used[c] = true
			continue
		# zahyn tile-uud deer tolgod/uul (silhouette)
		if d >= R - 1 and not near_road and rng.randf() < 0.32 and c.x < 3 and c.y > -4:
			var hm = ["hills_A_trees", "hills_B_trees", "hill_single_A", "hills_C", "mountain_A_grass_trees", "mountain_B_grass"][rng.randi() % 6]
			inst(NAT + hm + ".gltf", hills, p, rng.randf_range(0, 360), S * 1.1, true)
			used[c] = true
			continue
		# busad tile-d haayaa gants mod
		if not near_road and rng.randf() < 0.3:
			var off = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)) * S
			inst(NAT + single[rng.randi() % 2] + ".gltf", forest, p + off, rng.randf_range(0, 360), S * rng.randf_range(1.3, 1.7))
			tree_cols.append([p + off, 0.25 * S, 3.0 * S])
		# chuluu
		if rng.randf() < 0.35:
			var off2 = Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6)) * S
			var rk = ["rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D", "rock_single_E"][rng.randi() % 5]
			inst(NAT + rk + ".gltf", rocks, p + off2, rng.randf_range(0, 360), S * rng.randf_range(1.5, 2.5))
	# zamyn hajuu dahi jijig props (ajil hiij baigaa tosgon shig)
	var props = node("Props", island)
	inst(PROPS + "barrel.gltf", props, hexpos(2, 1) + Vector3(-0.5, 0, -0.3) * S, 0.0, S * 1.2)
	inst(PROPS + "crate_A_small.gltf", props, hexpos(2, 1) + Vector3(-0.2, 0, -0.5) * S, 25.0, S * 1.2)
	inst(PROPS + "sack.gltf", props, hexpos(3, -2) + Vector3(0.3, 0, 0.4) * S, 60.0, S * 1.2)
	inst(PROPS + "bucket_water.gltf", props, hexpos(3, -2) + Vector3(0.6, 0, 0.2) * S, 0.0, S * 1.2)

func crystal_cluster(parent: Node3D, pos: Vector3, mat: Material, size := 1.0, count := 4):
	var cl = node("CrystalCluster", parent)
	cl.position = pos
	var mesh = load("res://resources/crystal_mesh.res")
	for i in count:
		var mi = MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		var s = size * (1.4 if i == 0 else rng.randf_range(0.55, 0.95))
		mi.scale = Vector3(s, s, s)
		var a = TAU * i / count + rng.randf() * 0.5
		var off = Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * size * 0.55
		mi.position = off + Vector3(0, -0.1, 0)
		mi.rotation = Vector3(rng.randf_range(-0.35, 0.35) if i > 0 else 0.0, rng.randf() * TAU, rng.randf_range(-0.35, 0.35) if i > 0 else 0.0)
		cl.add_child(mi)
		mi.owner = world
	return cl

func build_crystals(island: Node3D):
	var cr = node("Crystals", island)
	ResourceSaver.save(crystal_mesh(), "res://resources/crystal_mesh.res")
	ResourceSaver.save(gem_mesh(), "res://resources/floating_gem_mesh.res")
	var purple = load("res://assets/materials/crystal_purple.tres")
	var cyan = load("res://assets/materials/crystal_cyan.tres")
	# akademiin vvdnii hoyor tald - tom bolor bagana
	crystal_cluster(cr, hexpos(0, -1) + Vector3(0.6, 0, 0.5) * S, purple, 1.6, 5)
	crystal_cluster(cr, hexpos(0, 1) + Vector3(0.3, 0, -0.2) * S, purple, 1.6, 5)
	# golyn ehlel, hurhreenii ereg, oin dund
	crystal_cluster(cr, hexpos(5, 1) + Vector3(-0.2, 0, 0) * S, cyan, 1.1, 4)
	crystal_cluster(cr, hexpos(5, -4) + Vector3(0.0, 0, 0.0) * S, cyan, 1.2, 4)
	crystal_cluster(cr, hexpos(-2, 4) + Vector3(0.4, 0, 0.2) * S, purple, 1.0, 3)
	crystal_cluster(cr, hexpos(-5, 1) + Vector3(0, 0, 0) * S, cyan, 1.0, 4)
	# shiltgeenii deer hovoh tom bolor - akademiin belgedel
	var gem = MeshInstance3D.new()
	gem.name = "AcademyFloatingCrystal"
	gem.mesh = load("res://resources/floating_gem_mesh.res")
	gem.material_override = load("res://assets/materials/crystal_gem.tres")
	gem.position = hexpos(-2, 0) + Vector3(0, 33, 0)
	gem.scale = Vector3.ONE * 1.6
	gem.set_script(load("res://scripts/floating_crystal.gd"))
	cr.add_child(gem)
	gem.owner = world
	var light = OmniLight3D.new()
	light.name = "CrystalGlow"
	light.light_color = Color(0.7, 0.55, 1.0)
	light.light_energy = 2.0
	light.omni_range = 22.0
	light.position = hexpos(-2, 0) + Vector3(0, 30, 0)
	cr.add_child(light)
	light.owner = world
	# jijig hovdog bolor - akademiin ergen toirond
	for i in 3:
		var a = TAU * i / 3.0 + 0.4
		var g2 = MeshInstance3D.new()
		g2.name = "OrbitCrystal%d" % i
		g2.mesh = gem.mesh
		g2.material_override = load("res://assets/materials/crystal_cyan.tres")
		g2.position = hexpos(-2, 0) + Vector3(cos(a) * 14, 18 + i * 2.5, sin(a) * 14)
		g2.scale = Vector3.ONE * 0.45
		g2.set_script(load("res://scripts/floating_crystal.gd"))
		cr.add_child(g2)
		g2.owner = world

func build_spawn_islet(island: Node3D):
	# jijig "ehleh" aral + gvvr - toglogch endees ehelne
	var islet = node("SpawnIslet", world)
	var center = Vector2i(10, 0)
	for q in range(9, 12):
		for r in range(-1, 2):
			var c = Vector2i(q, r)
			if hexdist(c, center) <= 1:
				var path = TILES + ("roads/hex_road_A.gltf" if r == 0 and q == 9 else "base/hex_grass.gltf")
				inst(path, islet, hexpos(q, r), 0.0, S, true)
	var mi = MeshInstance3D.new()
	mi.name = "IsletUnderside"
	var m2 = underside_mesh(2.6 * S, 7.0 * S, 99)
	ResourceSaver.save(m2, "res://resources/islet_underside_mesh.res")
	mi.mesh = load("res://resources/islet_underside_mesh.res")
	mi.material_override = load("res://assets/materials/island_rock.tres")
	mi.position = hexpos(10, 0) + Vector3(0, -S + 0.05, 0)
	islet.add_child(mi)
	mi.owner = world
	crystal_cluster(islet, hexpos(10, -1) + Vector3(0.2, 0, 0) * S, load("res://assets/materials/crystal_cyan.tres"), 1.0, 4)
	inst(NAT + "tree_single_B.gltf", islet, hexpos(11, 0), 30.0, S * 1.6)
	tree_cols.append([hexpos(11, 0), 0.25 * S, 3.0 * S])
	inst(NAT + "tree_single_A.gltf", islet, hexpos(10, 1) + Vector3(0.3, 0, 0) * S, 80.0, S * 1.4)
	tree_cols.append([hexpos(10, 1) + Vector3(0.3, 0, 0) * S, 0.25 * S, 3.0 * S])
	inst(PROPS + "flag_blue.gltf", islet, hexpos(9, 0) + Vector3(0.2, 0, -1.2) * S, 90.0, S * 1.4)
	# gvvr: ve araliin zahaas (x=13) islet (x=17) hvrtel - 2 heseg
	var bridge = node("SkyBridge", islet)
	# bridge_A 2 negj urttai, 60 gradus ergvvlehed X tenhlegiin daguu bolno
	for i in 2:
		var x = (14.0 + i * 2.0) * S
		inst(BLD + "neutral/building_bridge_A.gltf", bridge, Vector3(x, 0, 0), 60.0, S, true)
	for c in [Vector2i(9, -1), Vector2i(10, 1), Vector2i(11, -1), Vector2i(10, -1)]:
		flower_spots.append(c)

func build_flora(island: Node3D):
	# tsetseg, ovs - MultiMesh (neg draw call, laptop deer hongon)
	ResourceSaver.save(flower_mesh(), "res://resources/flower_mesh.res")
	ResourceSaver.save(grass_tuft_mesh(), "res://resources/grass_tuft_mesh.res")
	var flower_cols = [Color(1.0, 0.55, 0.7), Color(1.0, 0.95, 0.55), Color(0.75, 0.6, 1.0), Color(1, 1, 1), Color(0.55, 0.8, 1.0)]
	var fl_pts = []
	var gr_pts = []
	for c in flower_spots:
		if used.has(c) and not (c.x >= 9):
			# mod tavisan tile deer ch gesen ovs nemne
			pass
		var p = hexpos(c.x, c.y)
		var n_f = 0 if used.has(c) else rng.randi_range(6, 14)
		for i in n_f:
			fl_pts.append(p + Vector3(rng.randf_range(-0.85, 0.85), 0.01, rng.randf_range(-0.85, 0.85)) * S)
		for i in rng.randi_range(10, 18):
			gr_pts.append(p + Vector3(rng.randf_range(-0.9, 0.9), 0.0, rng.randf_range(-0.9, 0.9)) * S)
	var flora = node("Flora", island)
	var mmf = MultiMesh.new()
	mmf.transform_format = MultiMesh.TRANSFORM_3D
	mmf.use_colors = true
	mmf.mesh = load("res://resources/flower_mesh.res")
	mmf.instance_count = fl_pts.size()
	for i in fl_pts.size():
		var s = rng.randf_range(1.6, 2.6)
		var b = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		mmf.set_instance_transform(i, Transform3D(b, fl_pts[i]))
		mmf.set_instance_color(i, flower_cols[rng.randi() % flower_cols.size()])
	var fi = MultiMeshInstance3D.new()
	fi.name = "Flowers"
	fi.multimesh = mmf
	fi.material_override = load("res://assets/materials/flora.tres")
	fi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flora.add_child(fi)
	fi.owner = world
	var mmg = MultiMesh.new()
	mmg.transform_format = MultiMesh.TRANSFORM_3D
	mmg.use_colors = true
	mmg.mesh = load("res://resources/grass_tuft_mesh.res")
	mmg.instance_count = gr_pts.size()
	for i in gr_pts.size():
		var s = rng.randf_range(1.8, 3.0)
		var b = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
		mmg.set_instance_transform(i, Transform3D(b, gr_pts[i]))
		mmg.set_instance_color(i, Color(1, 1, 1) * rng.randf_range(0.85, 1.1))
	var gi = MultiMeshInstance3D.new()
	gi.name = "GrassTufts"
	gi.multimesh = mmg
	gi.material_override = load("res://assets/materials/flora.tres")
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flora.add_child(gi)
	gi.owner = world
	print("flowers: ", fl_pts.size(), " grass: ", gr_pts.size())

func build_clouds():
	var clouds = node("Clouds", world)
	var script = load("res://scripts/cloud_drift.gd")
	var mat = load("res://assets/materials/cloud.tres")
	# 1) araliin oir orchim hovoh uulnuud
	for i in 14:
		var a = TAU * i / 14.0 + rng.randf_range(-0.15, 0.15)
		var dist = rng.randf_range(200, 260)
		var y = rng.randf_range(-30, 25)
		var big = rng.randf() < 0.6
		var c = inst(NAT + ("cloud_big.gltf" if big else "cloud_small.gltf"), clouds, Vector3(cos(a) * dist, y, sin(a) * dist), rng.randf_range(0, 360), S * rng.randf_range(2.5, 4.5))
		c.set_script(script)
		set_mat(c, mat)
	# 2) dood "uulnii dalai" - aral uulan deer hovj baigaa meteer
	for i in 26:
		var a = rng.randf() * TAU
		var dist = rng.randf_range(10, 170)
		var c = inst(NAT + "cloud_big.gltf", clouds, Vector3(cos(a) * dist, rng.randf_range(-78, -64), sin(a) * dist), rng.randf_range(0, 360), S * rng.randf_range(5.0, 8.0))
		c.set_script(script)
		set_mat(c, mat)

func set_mat(n: Node, mat: Material):
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func build_collision(island: Node3D):
	var body = StaticBody3D.new()
	body.name = "IslandCollision"
	island.add_child(body)
	body.owner = world
	var shape = ConcavePolygonShape3D.new()
	shape.set_faces(col_faces)
	shape.backface_collision = true
	ResourceSaver.save(shape, "res://resources/island_collision.res")
	var cs = CollisionShape3D.new()
	cs.name = "Terrain"
	cs.shape = load("res://resources/island_collision.res")
	body.add_child(cs)
	cs.owner = world
	# modnii collision - cylinder
	for i in tree_cols.size():
		var t = tree_cols[i]
		var cy = CylinderShape3D.new()
		cy.radius = t[1]
		cy.height = t[2]
		var c2 = CollisionShape3D.new()
		c2.name = "Tree%d" % i
		c2.shape = cy
		c2.position = t[0] + Vector3(0, t[2] * 0.5, 0)
		body.add_child(c2)
		c2.owner = world
	print("collision faces: ", col_faces.size() / 3)

func add_player():
	# player.tscn-g tusad ni hadgalaad main scene-d instance hiine
	var pr = CharacterBody3D.new()
	pr.name = "Player"
	pr.set_script(load("res://scripts/player.gd"))
	var col = CollisionShape3D.new()
	col.name = "Collision"
	var cap = CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0, 0.9, 0)
	pr.add_child(col)
	col.owner = pr
	var model: Node3D = load("res://assets/characters/kaykit_adventurers/Mage.glb").instantiate()
	model.name = "Model"
	model.scale = Vector3.ONE * 0.75
	pr.add_child(model)
	model.owner = pr
	var pivot = Node3D.new()
	pivot.name = "CamPivot"
	pivot.position = Vector3(0, 1.6, 0)
	pr.add_child(pivot)
	pivot.owner = pr
	var arm = SpringArm3D.new()
	arm.name = "SpringArm3D"
	arm.spring_length = 7.0
	arm.margin = 0.3
	arm.rotation_degrees = Vector3(-14, 0, 0)
	var sph = SphereShape3D.new()
	sph.radius = 0.3
	arm.shape = sph
	pivot.add_child(arm)
	arm.owner = pr
	var cam = Camera3D.new()
	cam.name = "Camera3D"
	cam.fov = 65.0
	cam.far = 900.0
	cam.current = true
	arm.add_child(cam)
	cam.owner = pr
	var ps = PackedScene.new()
	ps.pack(pr)
	ResourceSaver.save(ps, "res://scenes/characters/player.tscn")
	pr.free()
	var p: Node3D = load("res://scenes/characters/player.tscn").instantiate()
	world.add_child(p)
	p.owner = world
	p.position = hexpos(10, 0) + Vector3(0.5 * S, 0.2, 0)
	# akademi ruu (-X) harsan baidlaar ehelne
	p.start_yaw_deg = 90.0

func add_hud():
	# jijig HUD: araliin ner + udirdlagiin zaavar
	var layer = CanvasLayer.new()
	layer.name = "HUD"
	world.add_child(layer)
	layer.owner = world
	var title = Label.new()
	title.name = "Title"
	title.text = "EduIsland · Ид шидийн академийн арал"
	title.position = Vector2(24, 18)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1, 1, 1))
	title.add_theme_color_override("font_outline_color", Color(0.18, 0.2, 0.45))
	title.add_theme_constant_override("outline_size", 8)
	layer.add_child(title)
	title.owner = world
	var help = Label.new()
	help.name = "Controls"
	help.text = "WASD - явах   Shift - гүйх   Space - үсрэх   Хулгана - камер   Esc - хулгана чөлөөлөх"
	help.position = Vector2(24, 60)
	help.add_theme_font_size_override("font_size", 16)
	help.add_theme_color_override("font_color", Color(1, 1, 1, 0.95))
	help.add_theme_color_override("font_outline_color", Color(0.18, 0.2, 0.45))
	help.add_theme_constant_override("outline_size", 6)
	layer.add_child(help)
	help.owner = world
