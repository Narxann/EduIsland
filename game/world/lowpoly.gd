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


## Huuhdiin dur (AI, robot bish). shirt = profile-iin ungu.
static func kid(shirt: Color) -> Node3D:
	var k := Node3D.new()
	var skin := Color("#c98d62")
	for x in [-0.14, 0.14]:
		k.add_child(cyl(0.1, 0.1, 0.6, 6, Color("#2b3a5c"), Vector3(x, 0.3, 0)))
	k.add_child(cyl(0.28, 0.36, 0.8, 8, shirt, Vector3(0, 0.98, 0)))
	k.add_child(sphere(0.3, skin, Vector3(0, 1.62, 0), 10))
	var hair := sphere(0.32, Color("#1f1a17"), Vector3(0, 1.72, -0.04), 10)
	hair.scale = Vector3(1, 0.7, 1)
	k.add_child(hair)
	k.add_child(box(Vector3(0.42, 0.45, 0.2), Color("#d94a3a"), Vector3(0, 1.05, -0.34)))   # tsunh
	# suuder (engiin haraan dugui)
	var sh := cyl(0.4, 0.4, 0.02, 12, Color(0, 0, 0, 0.25), Vector3(0, 0.01, 0))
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
