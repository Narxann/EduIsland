class_name LP
extends RefCounted
## Low-poly 3D durs uusgeh tuslah funktsuud. Texture, gadnii model ashiglahgui
## tul APK jijig, huuchin utsan deer hurdan. Daraa ni Kenney/Blender model-oor solij bolno.

static var _mats := {}


static func mat(col: Color) -> StandardMaterial3D:
	var key := col.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.9
		_mats[key] = m
	return _mats[key]


static func mesh(m: Mesh, col: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(col)
	mi.position = pos
	return mi


static func box(size: Vector3, col: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return mesh(b, col, pos)


static func cyl(top: float, bottom: float, h: float, segs: int, col: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = segs
	c.rings = 1
	return mesh(c, col, pos)


static func sphere(r: float, col: Color, pos := Vector3.ZERO, segs := 8) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = segs
	s.rings = max(3, segs / 2)
	return mesh(s, col, pos)


## Deer garah bichig (bulgiin ner, tuluv). Uurgelj kamer ruu harna.
static func label(text: String, size := 48, col := Color("#1d2733")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UI.font(900)
	l.font_size = size
	l.pixel_size = 0.016
	l.modulate = col
	l.outline_size = 18
	l.outline_modulate = Color.WHITE
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = false
	return l


## Huuhdiin dur (AI, robot bish). av = GameState.avatar(): arsni ungu, us, huvtsas, umssun zuils.
static func kid(av: Dictionary = {}) -> Node3D:
	var k := Node3D.new()
	var skin := Color(GameState.SKINS[int(av.get("skin", 2)) % GameState.SKINS.size()])
	var hair_c := Color(GameState.HAIR_COLORS[int(av.get("hair_col", 0)) % GameState.HAIR_COLORS.size()])
	var shirt := Color(av.get("shirt", "#2f6fde"))
	var wear: Dictionary = av.get("wear", {})
	var body_item: String = wear.get("body", "")
	for x in [-0.14, 0.14]:
		k.add_child(cyl(0.1, 0.1, 0.6, 6, Color("#2b3a5c"), Vector3(x, 0.3, 0)))
		k.add_child(box(Vector3(0.18, 0.1, 0.28), Color("#3a2a22"), Vector3(x, 0.05, 0.05)))
	if body_item == "lab_coat":
		k.add_child(cyl(0.3, 0.42, 0.95, 8, Color("#f7f7f2"), Vector3(0, 0.92, 0)))
		k.add_child(box(Vector3(0.16, 0.5, 0.02), shirt, Vector3(0, 1.1, 0.29)))
	elif body_item == "deel":
		k.add_child(cyl(0.3, 0.44, 1.0, 8, Color("#2f6fde").lerp(shirt, 0.3), Vector3(0, 0.9, 0)))
		k.add_child(cyl(0.33, 0.33, 0.08, 8, Color("#f2b705"), Vector3(0, 0.95, 0)))   # bus
	else:
		k.add_child(cyl(0.28, 0.36, 0.8, 8, shirt, Vector3(0, 0.98, 0)))
	for sx in [-1, 1]:
		var arm := cyl(0.08, 0.09, 0.62, 6, Color("#f7f7f2") if body_item == "lab_coat" else shirt, Vector3(0.38 * sx, 1.02, 0.02))
		arm.rotation.z = 0.18 * sx
		k.add_child(arm)
		k.add_child(sphere(0.08, skin, Vector3(0.44 * sx, 0.7, 0.04), 6))
	k.add_child(sphere(0.3, skin, Vector3(0, 1.62, 0), 10))
	# nud
	for ex in [-0.1, 0.1]:
		k.add_child(sphere(0.035, Color("#1d2733"), Vector3(ex, 1.65, 0.27), 5))
	# us (4 helber)
	match int(av.get("hair", 0)) % 4:
		1:
			var h1 := sphere(0.33, hair_c, Vector3(0, 1.7, -0.06), 10)
			h1.scale = Vector3(1, 0.75, 1)
			k.add_child(h1)
			k.add_child(box(Vector3(0.5, 0.55, 0.14), hair_c, Vector3(0, 1.45, -0.22)))
		2:
			var h2 := sphere(0.32, hair_c, Vector3(0, 1.72, -0.04), 10)
			h2.scale = Vector3(1, 0.7, 1)
			k.add_child(h2)
			k.add_child(sphere(0.14, hair_c, Vector3(0, 2.0, -0.12), 8))
		3:
			for i in 6:
				var a := i * TAU / 6.0
				k.add_child(sphere(0.13, hair_c, Vector3(cos(a) * 0.2, 1.86, sin(a) * 0.2 - 0.03), 6))
			k.add_child(sphere(0.15, hair_c, Vector3(0, 1.92, 0), 6))
		_:
			var h0 := sphere(0.32, hair_c, Vector3(0, 1.72, -0.04), 10)
			h0.scale = Vector3(1, 0.7, 1)
			k.add_child(h0)
	# malgai
	match wear.get("hat", ""):
		"cap":
			k.add_child(cyl(0.3, 0.32, 0.16, 10, Color("#d94a3a"), Vector3(0, 1.88, 0)))
			k.add_child(box(Vector3(0.36, 0.03, 0.26), Color("#d94a3a"), Vector3(0, 1.82, 0.3)))
		"mongol_hat":
			k.add_child(cyl(0.36, 0.38, 0.12, 10, Color("#3a2418"), Vector3(0, 1.84, 0)))
			k.add_child(cyl(0.05, 0.3, 0.34, 10, Color("#2f6fde"), Vector3(0, 2.05, 0)))
			k.add_child(sphere(0.06, Color("#d94a3a"), Vector3(0, 2.24, 0), 6))
		"headphones":
			var band := cyl(0.32, 0.32, 0.05, 12, Color("#2b2f36"), Vector3(0, 1.75, 0))
			band.rotation.z = PI / 2
			k.add_child(band)
			for sx in [-1, 1]:
				k.add_child(cyl(0.1, 0.1, 0.08, 8, Color("#2f6fde"), Vector3(0.32 * sx, 1.62, 0)))
	# nuuriin zuils
	match wear.get("face", ""):
		"glasses":
			k.add_child(box(Vector3(0.44, 0.08, 0.04), Color("#1d2733"), Vector3(0, 1.66, 0.29)))
		"goggles":
			k.add_child(box(Vector3(0.5, 0.14, 0.06), Color("#5df2ff"), Vector3(0, 1.66, 0.29)))
	# tsunh
	var bag_c := Color("#f2b705") if wear.get("back", "") == "backpack_gold" else Color("#d94a3a")
	k.add_child(box(Vector3(0.42, 0.45, 0.2), bag_c, Vector3(0, 1.05, -0.36)))
	# suuder
	var sh := cyl(0.4, 0.4, 0.02, 12, Color.BLACK, Vector3(0, 0.01, 0))
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.22)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = sm
	k.add_child(sh)
	return k


## Hicheel buriin barilgiin helber. kind: physics/math/chemistry/informatics
static func building(kind: String, wall: Color, roof: Color) -> Node3D:
	var b := Node3D.new()
	b.add_child(box(Vector3(2.6, 0.3, 2.6), Color("#bdb4a5"), Vector3(0, 0.15, 0)))
	b.add_child(box(Vector3(2.2, 1.8, 2.0), wall, Vector3(0, 1.2, 0)))
	match kind:
		"math":
			var p := cyl(0.0, 1.7, 1.5, 4, roof, Vector3(0, 2.85, 0))
			p.rotation.y = PI / 4
			b.add_child(p)
		"chemistry":
			b.add_child(sphere(1.15, roof, Vector3(0, 2.1, 0), 10))
			b.add_child(cyl(0.12, 0.12, 0.8, 6, Color("#d6f1ee"), Vector3(0.6, 3.1, 0)))
		"informatics":
			b.add_child(box(Vector3(2.4, 0.2, 2.2), roof, Vector3(0, 2.2, 0)))
			b.add_child(cyl(0.05, 0.08, 1.6, 4, Color("#d04a3a"), Vector3(0.7, 3.0, 0.5)))
			b.add_child(sphere(0.12, Color("#ff4a3a"), Vector3(0.7, 3.85, 0.5)))
		_:
			# fizik: dugui deevertei tseh + salhin teerem shig
			var r := cyl(0.0, 1.6, 1.1, 6, roof, Vector3(0, 2.65, 0))
			b.add_child(r)
	# haalga (+Z tald)
	b.add_child(box(Vector3(0.6, 1.0, 0.08), Color("#7a4a2a"), Vector3(0, 0.8, 1.02)))
	for x in [-0.65, 0.65]:
		b.add_child(box(Vector3(0.4, 0.4, 0.08), Color("#a9d8ee"), Vector3(x, 1.45, 1.02)))
	return b


static func tree(pos: Vector3, col := Color("#3f8c34")) -> Node3D:
	var t := Node3D.new()
	t.position = pos
	t.add_child(cyl(0.08, 0.14, 0.8, 5, Color("#74502f"), Vector3(0, 0.4, 0)))
	t.add_child(cyl(0.0, 0.6, 1.2, 6, col, Vector3(0, 1.3, 0)))
	t.add_child(cyl(0.0, 0.45, 0.9, 6, col.lightened(0.1), Vector3(0, 1.8, 0)))
	return t


## Togloomiin gol durs: tenger deer huvj bui aral (HTML prototype shig).
## f = sergesen hemjee 0..1 (0 = saaral, nursan; 1 = buren ungutei)
static func floating_island(r: float, h: float, f: float, grass := Color("#5ea443"), rock := Color("#9c7759"), fall := true) -> Node3D:
	var g := Node3D.new()
	var gray := Color("#a3a8ad")
	var k := 0.25 + 0.75 * f
	g.add_child(cyl(r, r * 1.03, 0.5, 14, gray.lerp(grass, k), Vector3(0, 0.25, 0)))
	g.add_child(cyl(r * 1.03, r * 0.95, 0.45, 14, gray.lerp(Color("#87593a"), k), Vector3(0, -0.22, 0)))
	g.add_child(cyl(r * 0.95, r * 0.55, h * 0.45, 9, gray.lerp(rock, k), Vector3(0, -0.45 - h * 0.225, 0)))
	g.add_child(cyl(r * 0.55, 0.15, h * 0.55, 7, gray.lerp(rock.darkened(0.2), k), Vector3(0, -0.45 - h * 0.45 - h * 0.275, 0)))
	# unjij bui chuluu
	for i in 4:
		var a := i * TAU / 4.0 + 0.6
		g.add_child(sphere(r * 0.12, gray.lerp(rock, k), Vector3(cos(a) * r * 0.55, -h * 0.55, sin(a) * r * 0.55), 5))
	# hurhree (ungu ni f-ees hamaarna: nursan uyed hurhree baihgui)
	if fall and f > 0.0:
		var wm := StandardMaterial3D.new()
		wm.albedo_color = Color(0.55, 0.82, 0.95, 0.75)
		wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var wf := box(Vector3(0.9, h * 1.2, 0.05), Color.WHITE, Vector3(r * 0.72, -h * 0.55, r * 0.72))
		wf.rotation.y = -PI / 4
		wf.material_override = wm
		g.add_child(wf)
	# doodoh uul
	for i in 3:
		var a := i * 2.1
		g.add_child(cloud(Vector3(cos(a) * r * 0.8, -h * 1.05, sin(a) * r * 0.8), r * 0.22))
	return g


## Aral hoorondiin guur. repaired = false bol dund hesgiin havtangui (evdersen).
static func bridge(a: Vector3, b: Vector3, repaired: bool) -> Node3D:
	var g := Node3D.new()
	var d := b - a
	var n := int(d.length() / 0.55)
	var ang := atan2(d.x, d.z)
	for i in n:
		var t := (i + 0.5) / n
		if not repaired and t > 0.22 and t < 0.78:
			continue
		var p := a.lerp(b, t)
		p.y -= sin(PI * t) * 0.35
		var pl := box(Vector3(1.1, 0.08, 0.42), Color("#9c6b3e"), p)
		pl.rotation.y = ang
		pl.set_meta("t", t)
		g.add_child(pl)
	if repaired:
		for sd in [-1, 1]:
			var side: Vector3 = Vector3(cos(ang), 0, -sin(ang)) * 0.55 * sd
			var r := box(Vector3(0.04, 0.04, d.length()), Color("#e2cfa4"), a.lerp(b, 0.5) + side + Vector3(0, 0.45, 0))
			r.rotation.y = ang
			g.add_child(r)
	for e in [a, b]:
		for sd in [-1, 1]:
			var side: Vector3 = Vector3(cos(ang), 0, -sin(ang)) * 0.55 * sd
			g.add_child(cyl(0.06, 0.08, 0.9, 6, Color("#6e4a2c"), e + side + Vector3(0, 0.35, 0)))
	return g


## Zuulun uul: 3 dugui bumbug (16 segment, tegeheer zurgaan untsugt haragdahgui)
static func cloud(pos: Vector3, s: float) -> Node3D:
	var c := Node3D.new()
	c.position = pos
	for o in [Vector3(-1.1, 0, 0), Vector3(0, 0.35, 0), Vector3(1.1, 0, 0.1)]:
		var b := sphere(s * (1.25 if o.y > 0 else 1.0), Color("#ffffff"), o * s, 16)
		b.scale = Vector3(1, 0.7, 1)
		c.add_child(b)
	return c
