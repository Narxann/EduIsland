class_name MathIsland
extends RefCounted
## Matematikiin aral (runtime-d bvteene, B-iin scene failiig oorchlohgvi).
## - Shinjleh uhaanii bvsiin urd irmegees modon guur -> chuluun tavtsan (ledge)
## - Ledge-ees aral hvrtel hevtee 4 m, doosh 3 m zai: "Pifagoriin guur" (station 9) - zuv banz (5 m) tavihad aral ruu orno
## - Huuchin GeometryDimension bvsiig aral deer zoono, "Kubiin hemjee" (station 10) ajillah bolno
## Uzeh: content/world3d/stations.json (math_bridge, geo_cube), content/math/ch3_r2, ch3_r3

const GEO_SCENE := "res://scenes/science_district/Mathematics/GeometryDimension/GeometryDimension.tscn"
const STATION_SCENE := "res://scenes/science_district/Shared/experiment_station.tscn"
const STATION_SCRIPT := "res://scripts/science/experiment_station.gd"
const HEX := "res://assets/islands/kaykit_hexagon_tiles/base/hex_grass.gltf"
const HEX_B := "res://assets/islands/kaykit_hexagon_tiles/base/hex_grass_bottom.gltf"

const S := 4.0                          # hex tile-iin hemjee (1 tile = 8 m orgon)
const TOP := -3.0                       # araliin deed gadarguu
const CENTER := Vector3(-93, TOP, -153.5)
const EDGE_Z := -115.5                  # shinjleh uhaanii bvsiin urd irmeg
const LEDGE := Vector3(-93, 0, -129)    # tavtsangiin tov (9 x 6 m)
const A := Vector3(-93, 0, -132)        # banz ehleh tseg (ledge-iin irmeg)
const B := Vector3(-93, TOP, -136)      # banz buuh tseg (aral deer): hevtee 4, doosh 3
const PLANKS := [4.0, 5.0, 7.0]
const BOOK_BRIDGE := "Математик VIII (2019), VI бүлэг. Пифагорын теорем, х.101-104"
const BOOK_CUBE := "Математик VIII (2019), VIII бүлэг. Биетийн гадаргуугийн талбай, эзлэхүүн, х.160-164"

var screen: Node
var scene: Node3D
var root: Node3D
var geo: Node3D
var _planks: Array = []        # [Node3D, ...] PLANKS-iin daraallaar
var _plank_home: Array = []    # Transform3D
var _bridge_body: StaticBody3D
var _busy := false
# kub
var _cube_root: Node3D
var _cube_unit := 1.0
var _cube_origin := Vector3.ZERO
var _cube_built := 0
var _cube_board: Label3D
var _cube_rows: Array = []


static func build(sc: Node3D, scr: Node) -> MathIsland:
	var m := MathIsland.new()
	m.scene = sc
	m.screen = scr
	m._build()
	return m


func contains(p: Vector3) -> bool:
	return Vector2(p.x - CENTER.x, p.z - CENTER.z).length() < 22.0 or (absf(p.x - LEDGE.x) < 5.0 and p.z < EDGE_Z + 1.0 and p.z > -133.0)


func _build() -> void:
	root = Node3D.new()
	root.name = "MathIsland"
	scene.add_child(root)
	_island()
	_walkway()
	_ledge()
	_move_geometry()
	_bridge_station()
	_cube_setup()
	if GameState.done_stations.has("math_bridge"):
		_place_plank(1, true)


# ---------- aral ----------

func _hex_pos(q: int, r: int) -> Vector3:
	return Vector3(S * (2.0 * q + r), 0, S * 1.732 * r)


func _island() -> void:
	var top: PackedScene = load(HEX)
	var bot: PackedScene = load(HEX_B)
	var body := StaticBody3D.new()
	body.name = "IslandCollision"
	root.add_child(body)
	var tint := StandardMaterial3D.new()
	tint.albedo_color = Color("#b7a8f0")   # matematikiin aral: yagaan-hoh
	for q in range(-2, 3):
		for r in range(-2, 3):
			var ring := maxi(absi(q), maxi(absi(r), absi(q + r)))
			if ring > 2:
				continue
			var p := CENTER + _hex_pos(q, r)
			var t: Node3D = top.instantiate()
			t.scale = Vector3.ONE * S
			t.position = p
			root.add_child(t)
			# dood davhar: dotogsh jijigerne (hovoh aral shig)
			for lv in [1, 2, 3]:
				if ring > 3 - lv:
					continue
				var bt: Node3D = bot.instantiate()
				var k: float = S * (1.0 - 0.12 * lv)
				bt.scale = Vector3(k, S, k)
				bt.position = Vector3(p.x, TOP - S * lv, p.z)
				root.add_child(bt)
			# zurgaan ontsogt collision
			var cs := CollisionShape3D.new()
			var sh := ConvexPolygonShape3D.new()
			var pts := PackedVector3Array()
			for k2 in 6:
				var ang := deg_to_rad(60.0 * k2 + 30.0)
				var c := Vector3(cos(ang), 0, sin(ang)) * (1.1547 * S)
				pts.append(c)
				pts.append(c - Vector3(0, 1.0, 0))
			sh.points = pts
			cs.shape = sh
			cs.position = p
			body.add_child(cs)


func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		mi.add_child(sb)
	return mi


func _label(text: String, pos: Vector3, size: int, col := Color("#fff6dc"), billboard := true) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = col
	l.outline_size = 16
	l.outline_modulate = Color(0.12, 0.08, 0.2, 0.95)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED if billboard else BaseMaterial3D.BILLBOARD_DISABLED
	l.position = pos
	root.add_child(l)
	return l


func _walkway() -> void:
	var z0 := EDGE_Z + 1.5
	var z1 := LEDGE.z + 3.0
	var wl := z0 - z1
	var mid := Vector3(LEDGE.x, -0.15, (z0 + z1) / 2.0)
	_box(root, Vector3(2.6, 0.3, wl), mid, Color("#8a5a35"))
	# modon banznii zuraas (haragdah baidal)
	for i in int(wl / 0.9):
		_box(root, Vector3(2.62, 0.04, 0.06), Vector3(LEDGE.x, 0.01, z0 - 0.45 - i * 0.9), Color("#5e3b22"), false)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.12, 0.9, wl), Vector3(LEDGE.x + sx * 1.3, 0.45, mid.z), Color("#6b4428"))
	_label("Математикийн арал", Vector3(LEDGE.x, 3.2, z0 - 0.5), 90, Color("#e9e0ff"))


func _ledge() -> void:
	_box(root, Vector3(9, 1.5, 6), LEDGE + Vector3(0, -0.75, 0), Color("#8f8aa3"))
	var bt: Node3D = load(HEX_B).instantiate()
	bt.scale = Vector3(2.4, 3.0, 2.4)
	bt.position = LEDGE + Vector3(0, -1.5, 0)
	root.add_child(bt)
	# hashaa (ledge-iin hajuud - unahgui)
	for sx in [-1.0, 1.0]:
		_box(root, Vector3(0.12, 0.9, 6), LEDGE + Vector3(sx * 4.45, 0.45, 0), Color("#6b4428"))
	# gurvaljnii zaavar (gereltei shugam): hevtee 4 m, bosoo 3 m, gipotenuz ?
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("#ffd84d")
	var C := Vector3(A.x, 0, B.z)
	_line(A + Vector3(0.9, 0.03, 0), C + Vector3(0.9, 0.03, 0), glow)
	_line(C + Vector3(0.9, 0.03, 0), B + Vector3(0.9, 0.03, 0), glow)
	_label("4 м", (A + C) / 2 + Vector3(1.6, 0.6, 0), 70, Color("#ffd84d"))
	_label("3 м", (C + B) / 2 + Vector3(1.7, 0, 0), 70, Color("#ffd84d"))
	_label("? м", (A + B) / 2 + Vector3(-1.7, 0.3, 0), 70, Color("#9fe6ff"))
	# banznuud (ledge deer, x tenhlegeer hevteh)
	for i in PLANKS.size():
		var L: float = PLANKS[i]
		var pl := Node3D.new()
		pl.name = "Plank_%d" % int(L)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.4, 0.16, L)
		mi.mesh = bm
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color("#c48a52"), Color("#b77c45"), Color("#a86f3c")][i]
		mi.material_override = m
		pl.add_child(mi)
		var lab := Label3D.new()
		lab.text = "%d м" % int(L)
		lab.font_size = 40
		lab.pixel_size = 0.008
		lab.outline_size = 14
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.position = Vector3(0, 0.6, 0)
		pl.add_child(lab)
		root.add_child(pl)
		var home := Transform3D(Basis(Vector3.UP, PI / 2), LEDGE + Vector3(0, 0.1, 1.9 - i * 1.6))
		pl.transform = home
		_planks.append(pl)
		_plank_home.append(home)


func _line(a: Vector3, b: Vector3, mat: Material) -> void:
	var d := b - a
	var n := int(d.length() / 0.5)
	for i in n:
		if i % 2 == 1:
			continue
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.08, 0.08, 0.4)
		mi.mesh = bm
		mi.material_override = mat
		root.add_child(mi)
		var p := a + d * ((i + 0.5) / n)
		mi.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT), p)


# ---------- huuchin GeometryDimension-iig zooh ----------

func _move_geometry() -> void:
	var old := scene.find_child("GeometryDimension", true, false)
	if old:
		old.get_parent().remove_child(old)
		old.free()
	geo = load(GEO_SCENE).instantiate()
	geo.name = "GeometryDimension"
	root.add_child(geo)
	geo.position = CENTER + Vector3(0, 0, -2.5)
	# review: tomyoonuud hoorondoo davhtsaj bsan -> nerijg ni l uldeene, tomyoog kart deer haruulna
	for l in geo.find_children("*", "Label3D", true, false):
		var t := str(l.text)
		if t.contains("="):
			if t.contains("\n"):
				l.text = t.split("\n")[0]
			else:
				l.visible = false


# ---------- station 9: Pifagoriin guur ----------

func _bridge_station() -> void:
	var st: Node = load(STATION_SCENE).instantiate()
	if st.get_script() == null:
		st.set_script(load(STATION_SCRIPT))
	st.name = "Station_math_bridge"
	st.set("station_id", "math_bridge")
	root.add_child(st)
	(st as Node3D).position = LEDGE + Vector3(0, 0, 0.6)


func open_bridge() -> void:
	var info := StationInfo.get_info("math_bridge")
	var b: VBoxContainer = screen.card_clear()
	b.add_child(UI.label("СТАНЦ %d · МАТЕМАТИКИЙН АРАЛ" % int(info.get("number", 9)), 18, UI.QUIET, 900))
	b.add_child(UI.label(str(info.get("title", "")), 32, UI.INK, 900))
	b.add_child(UI.label(str(info.get("hook", "")), 25, UI.INK, 800))
	if GameState.done_stations.has("math_bridge"):
		b.add_child(UI.label("Гүүр засагдсан. 3² + 4² = 5² гэдгийг санаарай!", 23, UI.GREEN, 800))
	else:
		b.add_child(UI.label("Шар шугамыг хар: хэвтээ 4 м, доошоо 3 м. Банз нь тэгш өнцөгт гурвалжны гипотенуз болно.", 22, UI.BLUE2, 800))
		var ses := ExperimentSession.new(screen, "math", 3, 2, BOOK_BRIDGE)
		var hints := ["Хэвтээ зай, доошлох зай, банз гурав тэгш өнцөгт гурвалжин үүсгэнэ.", "Банз бол гипотенуз: c² = a² + b²", "4² + 3² = 16 + 9 = ?", "√25 = ?"]
		var why := ["4 м нь зөвхөн хэвтээ зай. Банз доошоо 3 м бас явах ёстой тул илүү урт байна.", null, "4 + 3 = 7 гэж нэмчихлээ. Налуу банз шулуун тул c² = a² + b²-ээр бодно."]
		ses.ask(b, "math-w3d-bridge", "Ямар урт банз тавих вэ?", ["4 м", "5 м", "7 м"], 1, hints,
			"c² = 4² + 3² = 25, c = 5 м. (Сурах бичиг х.101)", func(res):
				GameState.mark_station_done("math_bridge")
				GameState.complete_room("math", 3, 2, 3 if ses.wrong == 0 else 2)
				AudioManager.play("success")
				screen.toast("Гүүр засагдлаа! Арал руу ороорой.", 3.0)
				screen.update_objective()
		, why, func(i: int): _try_plank(i))
	var close := UI.ghost("Хаах", 22)
	close.pressed.connect(screen.card_close)
	b.add_child(close)


func _plank_pose(L: float) -> Transform3D:
	var d := (B - A).normalized()
	var bs := Basis.looking_at(d, Vector3.UP)
	# deed tal ni A tseg deer bailgana (zuzaan 0.16)
	return Transform3D(bs, A + d * (L / 2.0) - bs.y * 0.08)


func _try_plank(i: int) -> void:
	if _busy or i < 0 or i >= _planks.size():
		return
	_place_plank(i, false)


func _place_plank(i: int, instant: bool) -> void:
	var pl: Node3D = _planks[i]
	var L: float = PLANKS[i]
	var pose := _plank_pose(L)
	if instant:
		pl.transform = pose
		_add_bridge_collision(pose, L)
		return
	_busy = true
	var tw := pl.create_tween()
	tw.tween_property(pl, "transform", Transform3D(_plank_home[i].basis, _plank_home[i].origin + Vector3(0, 1.5, 0)), 0.35)
	tw.tween_property(pl, "transform", pose, 0.6).set_trans(Tween.TRANS_SINE)
	if is_equal_approx(L, 5.0):
		tw.tween_callback(func():
			_add_bridge_collision(pose, L)
			AudioManager.play("success", -4.0)
			_busy = false)
	elif L < 5.0:
		# bogino: dood vzvvr agaart unjina -> unana
		tw.tween_interval(0.7)
		tw.tween_property(pl, "transform", Transform3D(pose.basis.rotated(pose.basis.x, 0.9), pose.origin + Vector3(0, -9, -2)), 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): AudioManager.play("wrong", -6.0))
		tw.tween_property(pl, "transform", _plank_home[i], 0.01)
		tw.tween_callback(func(): _busy = false)
	else:
		# urt: araliin gazar ruu shigdej, ilvv gardag -> chichrej butsna
		tw.tween_interval(0.5)
		for k in 3:
			tw.tween_property(pl, "transform", Transform3D(pose.basis, pose.origin + Vector3(0.12, 0, 0)), 0.06)
			tw.tween_property(pl, "transform", Transform3D(pose.basis, pose.origin - Vector3(0.12, 0, 0)), 0.06)
		tw.tween_callback(func(): AudioManager.play("wrong", -6.0))
		tw.tween_interval(0.6)
		tw.tween_property(pl, "transform", _plank_home[i], 0.6)
		tw.tween_callback(func(): _busy = false)


func _add_bridge_collision(pose: Transform3D, L: float) -> void:
	if _bridge_body:
		return
	_bridge_body = StaticBody3D.new()
	_bridge_body.name = "PythagorasBridge"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.4, 0.16, L)
	cs.shape = bs
	_bridge_body.add_child(cs)
	root.add_child(_bridge_body)
	_bridge_body.transform = pose
	# hajuu hashaa (unahgui)
	for sx in [-1.0, 1.0]:
		var rail := StaticBody3D.new()
		var rc := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(0.1, 1.0, L)
		rc.shape = rb
		rail.add_child(rc)
		root.add_child(rail)
		rail.transform = Transform3D(pose.basis, pose.origin + pose.basis.x * (0.75 * sx) + pose.basis.y * 0.5)


# ---------- station 10: Kubiin hemjee ----------

func _cube_setup() -> void:
	var core := geo.find_child("VolumeCore", true, false) as Node3D
	if core == null:
		return
	var glass := core.find_child("GlassCube", false, false) as MeshInstance3D
	for c in core.get_children():
		if c is MeshInstance3D and str(c.name).begins_with("UnitCube"):
			c.visible = false
		if c is Label3D:
			c.visible = false
	_cube_root = Node3D.new()
	_cube_root.name = "CubeBuild"
	core.add_child(_cube_root)
	if glass:
		var ab := glass.get_aabb()
		_cube_unit = ab.size.y * glass.scale.y / 3.0
		_cube_origin = glass.position + ab.position * glass.scale
	_cube_board = Label3D.new()
	_cube_board.font_size = 46
	_cube_board.pixel_size = 0.006
	_cube_board.visibility_range_begin = 4.0
	_cube_board.outline_size = 12
	_cube_board.outline_modulate = Color(0.12, 0.08, 0.2, 0.95)
	_cube_board.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_cube_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_cube_board.position = _cube_origin + Vector3(_cube_unit * 1.5, _cube_unit * 3 + 1.6, _cube_unit * 1.5)
	core.add_child(_cube_board)
	_update_board()


func _update_board() -> void:
	if _cube_board == null:
		return
	var t := "Ирмэг a · Гадаргуу 6·a² · Эзлэхүүн a³"
	for a in _cube_rows:
		t += "\n   %d    ·    %d    ·    %d" % [a, 6 * a * a, a * a * a]
	if _cube_rows.is_empty():
		t += "\nКубаа барьж эхлээрэй"
	_cube_board.text = t


func build_cube(a: int) -> void:
	if _cube_root == null:
		return
	for c in _cube_root.get_children():
		c.queue_free()
	var cols := [Color("#7b6cf6"), Color("#9a8cff"), Color("#f2c94c")]
	var u := _cube_unit
	var n := 0
	for y in a:
		for x in a:
			for z in a:
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3.ONE * u * 0.92
				mi.mesh = bm
				var m := StandardMaterial3D.new()
				m.albedo_color = cols[y % 3]
				mi.material_override = m
				mi.position = _cube_origin + Vector3((x + 0.5) * u, (y + 0.5) * u, (z + 0.5) * u)
				mi.scale = Vector3.ONE * 0.01
				_cube_root.add_child(mi)
				var tw := mi.create_tween()
				tw.tween_interval(n * 0.04)
				tw.tween_property(mi, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				n += 1
	AudioManager.play("beep", -6.0)
	_cube_built = maxi(_cube_built, a)
	if not _cube_rows.has(a):
		_cube_rows.append(a)
		_cube_rows.sort()
	_update_board()


func open_cube() -> void:
	var info := StationInfo.get_info("geo_cube")
	var b: VBoxContainer = screen.card_clear()
	b.add_child(UI.label("СТАНЦ %d · ГЕОМЕТРИЙН ХЭМЖЭЭС" % int(info.get("number", 10)), 18, UI.QUIET, 900))
	b.add_child(UI.label(str(info.get("title", "")), 32, UI.INK, 900))
	b.add_child(UI.label(str(info.get("hook", "")), 25, UI.INK, 800))
	if _cube_built < 3:
		b.add_child(UI.label("Нэгж кубуудаар ирмэг нь 1, 2, 3 байх кубыг дараалан барь. Самбар дээр гадаргуу, эзлэхүүн нэмэгдэнэ.", 22, UI.BLUE2, 800))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		for a in [1, 2, 3]:
			var bt := UI.ghost("Ирмэг %d%s" % [a, " ✓" if _cube_rows.has(a) else ""], 24)
			bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bt.custom_minimum_size.y = 72
			bt.disabled = a > _cube_built + 1
			bt.pressed.connect(func():
				build_cube(a)
				open_cube())
			row.add_child(bt)
		b.add_child(row)
	elif GameState.done_stations.has("geo_cube"):
		b.add_child(UI.label("Дууссан! Ирмэг 2 дахин → эзлэхүүн 2 × 2 × 2 = 8 дахин.", 23, UI.GREEN, 800))
	else:
		b.add_child(UI.label("Самбарыг хар: a = 1 → 1, a = 2 → 8, a = 3 → 27 нэгж куб.", 22, UI.BLUE2, 800))
		var ses := ExperimentSession.new(screen, "math", 3, 3, BOOK_CUBE)
		ses.ask(b, "math-w3d-cube-1", "Ирмэг 4 бол хэдэн нэгж куб хэрэгтэй вэ?", ["16", "64", "96"], 1,
			["Самбарын «Эзлэхүүн» баганыг хар.", "a³ = a × a × a", "4 × 4 × 4 = ?"],
			"V = 4³ = 64 нэгж куб.", func(_r):
				_cube_q2(b, ses)
		, ["16 бол нэг давхрын кубын тоо (4 × 4). Ийм давхар 4 бий.", null, "96 бол гадаргуугийн талбай (6 × 4 × 4). Эзлэхүүн = a³."])
	var close := UI.ghost("Хаах", 22)
	close.pressed.connect(screen.card_close)
	b.add_child(close)


func _cube_q2(b: VBoxContainer, ses: ExperimentSession) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	b.add_child(box)
	b.move_child(box, b.get_child_count() - 2)
	ses.ask(box, "math-w3d-cube-2", "Ирмэгийг 2 дахин ихэсгэвэл эзлэхүүн хэд дахин ихсэх вэ?", ["2 дахин", "4 дахин", "8 дахин"], 2,
		["Самбар: a = 1 → 1, a = 2 → ?", "Урт, өргөн, өндөр гурвуулаа 2 дахин ихсэнэ.", "2 × 2 × 2 = ?"],
		"(2a)³ = 8·a³ тул 8 дахин. (Сурах бичиг х.160)", func(_r):
			GameState.mark_station_done("geo_cube")
			GameState.complete_room("math", 3, 3, 3 if ses.wrong == 0 else 2)
			AudioManager.play("success")
			screen.update_objective()
	, ["Урт, өргөн, өндөр гурвуулаа 2 дахин ихсэнэ: 2 × 2 × 2.", "4 дахин бол нэг талын талбай (a²). Эзлэхүүнд гурван хэмжээс бий.", null])
