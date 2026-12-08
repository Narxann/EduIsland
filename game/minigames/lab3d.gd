extends MiniGame
## "lab3d" - 3D laboratoriin shiree (Steam To Teach shig, gehdee utsand hyalbar).
## Buh zuil uruunii JSON-ii game_data-d bichigdene:
##   objects: shiree deerh bagaj   {"id", "kind", "pos": [x, z], "label", ...}
##   steps:   alhamuud             {"target" | "targets", "action", "goal", "say", "wrong": {...}, "after": [...]}
##   table:   hemjiltiin husnegt   {"cols": [...]}
##   question: tugsguliin asuult   {"text", "options", "answer", "explanation"}
## Suragch ali bagajiig darahaa UURUU bodno (zuv bagaj gereltehgui).
## 3 aldsanii daraa zuv bagaj altan tsagirgaar gereltene (zuvlumjiin durem).

const PICK_PX := 95.0   # delgets deer darsan tsegees bagaj hurtel hamgiin ih zai

var gd := {}
var objs := {}          # id -> Node3D
var odef := {}          # id -> JSON todorhoilolt
var steps: Array = []
var si := 0             # odoogiin alham
var used: Array = []    # olon bagajtai alham deer ali hediin darsan
var counts := {}        # "tap": "count" bagajiin tooluur
var rows: Array = []    # hemjiltiin mor

var _vp: SubViewport
var _cam: Camera3D
var _cont: SubViewportContainer
var _goal: Label
var _table: GridContainer
var _rings := {}
var _hand_r: Node3D       # baruun gar (kamert holbootoi, Roblox shig haragdana)
var _hand_l: Node3D
var _hand_rest := Vector3.ZERO
var _steps_lbl: Label
var _busy := false


func _setup() -> void:
	dark = true


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	steps = gd.get("steps", [])
	# zaavar: deer ni alhamiin tseguud, dund ni odoo yu hiih (tom), door ni yerunhii daalgavar (jijig)
	var task := UI.glass(28)
	var tv := UI.vbox(6)
	task.add_child(tv)
	_steps_lbl = UI.label("", 22, Color("#ffd75a"), 900)
	tv.add_child(_steps_lbl)
	_goal = UI.label("", 30, Color.WHITE, 900)
	tv.add_child(_goal)
	tv.add_child(UI.label(str(gd.get("task", "")), 21, UI.ON_GLASS_SUB, 700))
	body.add_child(task)

	_cont = SubViewportContainer.new()
	_cont.stretch = true
	_cont.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cont.custom_minimum_size = Vector2(0, 420)
	_cont.mouse_filter = Control.MOUSE_FILTER_STOP
	_cont.gui_input.connect(_on_input)
	body.add_child(_cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_cont.add_child(_vp)
	_build_lab()

	# hemjiltiin husnegt
	var cols: Array = gd.get("table", {}).get("cols", [])
	if not cols.is_empty():
		_table = GridContainer.new()
		_table.columns = cols.size()
		_table.add_theme_constant_override("h_separation", 24)
		for c_ in cols:
			_table.add_child(UI.label(str(c_), 22, UI.ON_GLASS_SUB, 900, false))
		tray_box.add_child(_table)
		tray_box.move_child(_table, 1)
	_show_goal()


# ---------- 3D shiree ----------

func _build_lab() -> void:
	var w := Node3D.new()
	_vp.add_child(w)
	_bench_env(w)
	for o in gd.get("objects", []):
		var n := _make(o)
		var p: Array = o.get("pos", [0, 0])
		# [x, z] esvel [x, z, y] (jishee ni jingiin tavag deer)
		n.position = Vector3(float(p[0]), float(p[2]) if p.size() > 2 else 0.0, float(p[1]))
		w.add_child(n)
		objs[o["id"]] = n
		odef[o["id"]] = o
		if o.has("label"):
			var l := LP.label(str(o["label"]), 30)
			l.pixel_size = 0.009
			l.position = Vector3(0, float(o.get("label_y", 1.6)), 0)
			n.add_child(l)
		var rd := LP.label(str(o.get("readout", "")), 34, Color("#8fd0ff"))
		rd.outline_modulate = Color(0.05, 0.08, 0.14, 0.9)
		rd.name = "readout"
		rd.pixel_size = 0.009
		rd.position = Vector3(0, float(o.get("label_y", 1.6)) + 0.45, 0)
		n.add_child(rd)
		# zuvlumjiin altan tsagirag
		var ring := LP.cyl(0.75, 0.75, 0.04, 20, Color("#f2b705"), Vector3(0, 0.03, 0))
		ring.visible = false
		n.add_child(ring)
		_rings[o["id"]] = ring
	_update_balance()
	_build_hands()


## Lab-iin bodit orchin: lab_world-iin stil-tei ijil (Hodolgoon = surguuliin lab, Dulaan = modon urlan,
## Tsahilgaan = tsahilgaanii zasvar). Kamer = suragchiin nud (shireenii urd zogsoj bui)
func _bench_env(w: Node3D) -> void:
	var style: String = {"physics_1": "school", "physics_2": "cabin", "physics_3": "workshop"}.get("%s_%d" % [subject, c], "school")
	if str(gd.get("scene", "")) == "outdoor":
		style = "school"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	var e := env.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("#d7dde2") if style != "cabin" else Color("#3a2a20")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("#e8e6e0") if style != "cabin" else Color("#ffd9b0")
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.95
	e.glow_enabled = true
	e.glow_hdr_threshold = 1.2
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_color = Color("#fff4e2") if style != "cabin" else Color("#ffc890")
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	w.add_child(sun)
	_cam = Camera3D.new()
	# utas bosoo: shireeg orgonoor ni bagtaana. Suragch shireenii urd zogsoj harj bui ondur
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.fov = 70
	w.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 4.2, 5.6), Vector3(0, 0.2, -0.1))
	# shiree + ard hana (stil-ees hamaarna)
	match style:
		"cabin":
			w.add_child(PH.box(Vector3(10, 0.3, 4.6), "wood_table_001", Vector3(0, -0.15, 0), 1.6, Color(1.25, 1.1, 0.95)))
			w.add_child(PH.box(Vector3(24, 10, 0.3), "wood_cabinet_worn_long", Vector3(0, 3.0, -2.6), 2.2, Color(0.9, 0.82, 0.72)))
			w.add_child(PH.box(Vector3(24, 0.2, 16), "wood_cabinet_worn_long", Vector3(0, -1.6, 2.0), 2.5, Color(0.6, 0.52, 0.46)))
		"workshop":
			w.add_child(_solid3(Vector3(10, 0.3, 4.6), Color("#2d4b3c"), Vector3(0, -0.15, 0), 0.9))
			w.add_child(_solid3(Vector3(10, 0.06, 0.1), Color("#f2b705"), Vector3(0, -0.02, 2.28), 0.6))
			w.add_child(PH.box(Vector3(24, 10, 0.3), "white_plaster_02", Vector3(0, 3.0, -2.6), 3.0, Color(0.75, 0.76, 0.78)))
			w.add_child(_solid3(Vector3(24, 0.2, 16), Color("#4f555a"), Vector3(0, -1.6, 2.0), 0.7))
		_:
			w.add_child(_solid3(Vector3(10, 0.3, 4.6), Color("#1c1e21"), Vector3(0, -0.15, 0), 0.3))
			w.add_child(PH.box(Vector3(24, 10, 0.3), "white_plaster_02", Vector3(0, 3.0, -2.6), 3.0, Color(0.95, 0.94, 0.9)))
			w.add_child(_solid3(Vector3(24, 2.2, 0.05), Color("#7d8f86"), Vector3(0, -0.1, -2.42), 0.6))
			w.add_child(_solid3(Vector3(24, 0.2, 16), Color("#9aa1a6"), Vector3(0, -1.6, 2.0), 0.6))
	# shireenii doorh shuugee (urd tal)
	w.add_child(_solid3(Vector3(10, 1.4, 0.1), Color("#d9dcdf") if style == "school" else (Color("#5d666f") if style == "workshop" else Color("#6b4a32")), Vector3(0, -0.95, 2.3), 0.7))


func _solid3(size: Vector3, col: Color, pos: Vector3, rough := 0.6, metal := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	mi.material_override = m
	return mi


func _glass() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.albedo_color = Color(0.86, 0.94, 1.0, 0.28)
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.roughness = 0.04
	g.metallic_specular = 1.0
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	return g


func _metal(col: Color, rough := 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.9
	m.roughness = rough
	return m


# ---------- gar (Roblox shig: kamer deer, delgetsiin doodoh bulangd) ----------

## Hun-ii gar: hantaaz (shamshaa) + alga + huruu. Avatar-iin arisnii ungu
func _make_hand(right: bool) -> Node3D:
	var h := Node3D.new()
	var sx := 1.0 if right else -1.0
	var av: Dictionary = GameState.avatar()
	var skin := Color(GameState.SKINS[int(av.get("skin", 2)) % GameState.SKINS.size()])
	var sleeve := Color(str(av.get("shirt", "#2f5fae")))
	var arm := LP.cyl(0.11, 0.13, 0.9, 10, sleeve, Vector3(0, 0, 0.45))
	arm.rotation.x = PI / 2
	h.add_child(arm)
	h.add_child(LP.cyl(0.13, 0.13, 0.08, 10, sleeve.darkened(0.25), Vector3(0, 0, 0.02)))
	var palm := LP.box(Vector3(0.2, 0.07, 0.22), skin, Vector3(0, 0, -0.12))
	h.add_child(palm)
	for k in 4:
		var f := LP.box(Vector3(0.04, 0.045, 0.13), skin, Vector3(-0.075 + k * 0.05, -0.005, -0.28))
		f.rotation.x = -0.25
		h.add_child(f)
	var th := LP.box(Vector3(0.045, 0.045, 0.12), skin, Vector3(-0.12 * sx, 0.0, -0.1))
	th.rotation.y = 0.6 * sx
	h.add_child(th)
	for m in h.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h


func _build_hands() -> void:
	_hand_r = _make_hand(true)
	_hand_l = _make_hand(false)
	_cam.add_child(_hand_r)
	_cam.add_child(_hand_l)
	_hand_rest = Vector3(0.5, -0.42, -1.05)
	_hand_r.position = _hand_rest
	_hand_r.rotation = Vector3(-0.35, 0.25, 0.1)
	_hand_l.position = Vector3(-0.55, -0.46, -1.1)
	_hand_l.rotation = Vector3(-0.35, -0.25, -0.1)
	# amisgal: aajmaar deesh doosh
	var tw := create_tween().set_loops()
	tw.tween_property(_hand_l, "position:y", -0.43, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_hand_l, "position:y", -0.46, 1.4).set_trans(Tween.TRANS_SINE)


## Gar bagaj ruu sunagdaad butsna (zuv bol bagajiig "barina", buruu bol tolgoi segsrene)
func _reach(id: String, ok: bool) -> void:
	if _hand_r == null or not objs.has(id) or _busy:
		return
	_busy = true
	var target: Vector3 = objs[id].global_position + Vector3(0.25, 0.55, 0.35)
	var local := _cam.to_local(target)
	var tw := create_tween()
	tw.tween_property(_hand_r, "position", local, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if ok:
		tw.tween_property(_hand_r, "rotation:x", -0.9, 0.08)
		tw.tween_property(_hand_r, "rotation:x", -0.35, 0.1)
	else:
		tw.tween_property(_hand_r, "rotation:z", 0.5, 0.06)
		tw.tween_property(_hand_r, "rotation:z", -0.3, 0.06)
		tw.tween_property(_hand_r, "rotation:z", 0.1, 0.06)
	tw.tween_property(_hand_r, "position", _hand_rest, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func(): _busy = false)


## Bagajiin san. Shine turul nemeh bol end neg "match" mor nemne.
func _make(o: Dictionary) -> Node3D:
	var n := Node3D.new()
	var kind: String = o.get("kind", "box")
	match kind:
		"beaker":
			# shil kolb: tunglag hana, us, hemjiltiin zuraas
			var gl := LP.cyl(0.42, 0.38, 1.0, 24, Color.WHITE, Vector3(0, 0.5, 0))
			gl.material_override = _glass()
			n.add_child(gl)
			var rim := LP.cyl(0.44, 0.44, 0.04, 24, Color.WHITE, Vector3(0, 1.0, 0))
			rim.material_override = _glass()
			n.add_child(rim)
			var water := LP.cyl(0.37, 0.35, 0.6, 24, Color("#6fb6e6"), Vector3(0, 0.32, 0))
			var wm := StandardMaterial3D.new()
			wm.albedo_color = Color(0.45, 0.72, 0.92, 0.75)
			wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			wm.roughness = 0.05
			water.material_override = wm
			water.name = "liquid"
			n.add_child(water)
			for k in 4:
				n.add_child(LP.box(Vector3(0.12, 0.012, 0.01), Color("#ffffff"), Vector3(0.0, 0.25 + k * 0.18, 0.4)))
		"burner":
			# bodit spirtiin den (Poly Haven), baihgui bol engiin hairtsag
			var bm := PH.make("bunsen_burner", Vector3.ZERO, 5.0)
			if bm.get_child_count() > 0:
				n.add_child(bm)
			else:
				n.add_child(LP.cyl(0.35, 0.45, 0.3, 10, Color("#2b2f36"), Vector3(0, 0.15, 0)))
				n.add_child(LP.cyl(0.12, 0.12, 0.6, 8, Color("#9aa0a6"), Vector3(0, 0.6, 0)))
			var fl := LP.cyl(0.0, 0.14, 0.45, 10, Color("#5aa8ff"), Vector3(0, 1.08, 0))
			fl.material_override = SCN.glow_mat(Color("#4f9bff"), 3.0)
			fl.name = "glow"
			fl.visible = false
			n.add_child(fl)
		"stand":
			n.add_child(LP.box(Vector3(1.2, 0.08, 0.8), Color("#2b2f36"), Vector3(0, 0.04, 0)))
			n.add_child(LP.cyl(0.05, 0.05, 2.4, 6, Color("#9aa0a6"), Vector3(-0.45, 1.2, -0.25)))
			n.add_child(LP.cyl(0.5, 0.5, 0.05, 14, Color("#9aa0a6"), Vector3(0, 1.45, 0)))
		"thermometer":
			# shil thermometr: tunglag hooloi, dotor ni ulaan spirt, huvaari
			var t := LP.cyl(0.07, 0.07, 1.4, 12, Color.WHITE, Vector3(0, 0.75, 0))
			t.material_override = _glass()
			n.add_child(t)
			n.add_child(LP.cyl(0.025, 0.025, 0.7, 8, Color("#d8352a"), Vector3(0, 0.45, 0)))
			n.add_child(LP.sphere(0.11, Color("#d8352a"), Vector3(0, 0.1, 0), 10))
			for k in 7:
				n.add_child(LP.box(Vector3(0.06, 0.01, 0.01), Color("#2b2f36"), Vector3(0.07, 0.3 + k * 0.15, 0.05)))
		"stopwatch":
			# tumur ireg, tsagaan nuur, zuu, tovch
			var body_ := LP.cyl(0.36, 0.36, 0.14, 28, Color.WHITE, Vector3(0, 0.08, 0))
			body_.material_override = _metal(Color("#c9ccd1"), 0.25)
			n.add_child(body_)
			n.add_child(LP.cyl(0.3, 0.3, 0.02, 28, Color("#f7f5ee"), Vector3(0, 0.16, 0)))
			for k in 12:
				var a := k * TAU / 12
				n.add_child(LP.box(Vector3(0.02, 0.01, 0.05), Color("#2b2f36"), Vector3(sin(a) * 0.25, 0.175, cos(a) * 0.25)))
			var hand_ := LP.box(Vector3(0.015, 0.012, 0.22), Color("#d94a3a"), Vector3(0, 0.18, -0.08))
			n.add_child(hand_)
			var btn := LP.cyl(0.05, 0.05, 0.12, 10, Color.WHITE, Vector3(0, 0.08, -0.42))
			btn.rotation.x = PI / 2
			btn.material_override = _metal(Color("#9aa0a6"), 0.3)
			n.add_child(btn)
		"ruler", "tape":
			n.add_child(LP.box(Vector3(1.8, 0.04, 0.3), Color("#f2c94c") if kind == "ruler" else Color("#e0644a"), Vector3(0, 0.02, 0)))
			for i in 10:
				n.add_child(LP.box(Vector3(0.02, 0.05, 0.12), Color("#1d2733"), Vector3(-0.8 + i * 0.178, 0.04, -0.08)))
		"ramp":
			var r := PH.box(Vector3(3.6, 0.12, 0.7), "wood_table_001", Vector3(0, 0.6, 0), 1.2, Color(1.2, 1.1, 1.0))
			r.rotation.z = -0.3
			n.add_child(r)
			n.add_child(PH.box(Vector3(0.2, 1.15, 0.7), "wood_table_001", Vector3(-1.75, 0.58, 0), 1.0))
			# hajuugiin tumur zam
			for sz in [-0.33, 0.33]:
				var rl := LP.box(Vector3(3.6, 0.06, 0.04), Color.WHITE, Vector3(0, 0.7, sz))
				rl.rotation.z = -0.3
				rl.material_override = _metal(Color("#b8bcc1"))
				n.add_child(rl)
		"ball":
			# tumur bumbug (gyalalzana)
			var bl := LP.sphere(0.22, Color.WHITE, Vector3(0, 0.22, 0), 20)
			bl.material_override = _metal(Color("#d6d9de"), 0.15)
			n.add_child(bl)
		"battery":
			n.add_child(LP.box(Vector3(0.8, 0.5, 0.45), Color("#2b2f36"), Vector3(0, 0.25, 0)))
			n.add_child(LP.box(Vector3(0.82, 0.16, 0.47), Color("#f2b705"), Vector3(0, 0.3, 0)))
		"bulb":
			n.add_child(LP.cyl(0.18, 0.22, 0.25, 10, Color("#9aa0a6"), Vector3(0, 0.12, 0)))
			n.add_child(LP.sphere(0.3, Color("#fff6c8"), Vector3(0, 0.55, 0), 12))
			var g := LP.sphere(0.42, Color(1, 0.85, 0.3), Vector3(0, 0.55, 0), 12)
			g.name = "glow"
			g.visible = false
			n.add_child(g)
		"switch":
			n.add_child(LP.box(Vector3(0.7, 0.12, 0.45), Color("#3a3f4a"), Vector3(0, 0.06, 0)))
			var lev := LP.box(Vector3(0.55, 0.06, 0.08), Color("#c9a24a"), Vector3(0, 0.3, 0))
			lev.rotation.z = 0.6
			lev.name = "lever"
			n.add_child(lev)
		"ammeter", "voltmeter":
			n.add_child(LP.box(Vector3(0.7, 0.6, 0.3), Color("#f4f1e6"), Vector3(0, 0.3, 0)))
			var lb := LP.label("A" if kind == "ammeter" else "V", 40)
			lb.pixel_size = 0.008
			lb.position = Vector3(0, 0.32, 0.17)
			n.add_child(lb)
		"wire":
			var wr := LP.box(Vector3(float(o.get("len", 2.0)), 0.05, 0.05), Color("#d94a3a"), Vector3(0, 0.05, 0))
			n.add_child(wr)
		"balance":
			n.add_child(LP.box(Vector3(0.5, 0.1, 0.5), Color("#2b2f36"), Vector3(0, 0.05, 0)))
			n.add_child(LP.cyl(0.06, 0.08, 1.4, 6, Color("#2b2f36"), Vector3(0, 0.75, 0)))
			var beam := Node3D.new()
			beam.name = "beam"
			beam.position = Vector3(0, 1.45, 0)
			beam.add_child(LP.box(Vector3(3.6, 0.08, 0.12), Color("#c9a24a")))
			for sx in [-1, 1]:
				beam.add_child(LP.cyl(0.65, 0.6, 0.06, 16, Color("#9aa0a6"), Vector3(1.75 * sx, -0.35, 0)))
			n.add_child(beam)
		"weight":
			n.add_child(LP.cyl(0.16, 0.18, 0.28, 10, Color("#6c7280"), Vector3(0, 0.14, 0)))
			n.add_child(LP.cyl(0.05, 0.05, 0.1, 6, Color("#6c7280"), Vector3(0, 0.33, 0)))
		"xbox":
			n.add_child(LP.box(Vector3(0.42, 0.42, 0.42), Color("#7b52c7"), Vector3(0, 0.21, 0)))
			var xl := LP.label("x", 44, Color.WHITE)
			xl.outline_size = 0
			xl.pixel_size = 0.008
			xl.position = Vector3(0, 0.25, 0.22)
			xl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
			n.add_child(xl)
		"bottle":
			var col := Color(o.get("color", "#f2a93b"))
			n.add_child(LP.cyl(0.28, 0.3, 0.9, 12, col, Vector3(0, 0.45, 0)))
			n.add_child(LP.cyl(0.12, 0.14, 0.3, 8, col.darkened(0.2), Vector3(0, 1.05, 0)))
		"jug":
			n.add_child(LP.cyl(0.55, 0.5, 1.2, 16, Color(0.85, 0.94, 1.0), Vector3(0, 0.6, 0)))
			var lq := LP.cyl(0.5, 0.46, 0.05, 16, Color("#f2a93b"), Vector3(0, 0.05, 0))
			lq.name = "liquid"
			n.add_child(lq)
		"triangle":
			var mi := MeshInstance3D.new()
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var bw: float = o.get("base", 2.4)
			var ht: float = o.get("height", 1.5)
			for v in [Vector3(-bw / 2, 0.03, ht / 2), Vector3(bw / 2, 0.03, ht / 2), Vector3(-bw / 2 + bw * 0.3, 0.03, -ht / 2)]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
			mi.mesh = st.commit()
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("#4f86c6")
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			mi.material_override = m
			n.add_child(mi)
		_:
			n.add_child(LP.box(Vector3(0.6, 0.6, 0.6), Color(o.get("color", "#9aa0a6")), Vector3(0, 0.3, 0)))
	return n


# ---------- darah ----------

func _on_input(ev: InputEvent) -> void:
	var pressed: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed)
	if not pressed:
		return
	var id := _pick(ev.position)
	if id != "":
		tap(id)


## Delgetsiin tseg -> hamgiin oir bagaj (fizik hereggui, zuvhun proektsoor)
func _pick(p: Vector2) -> String:
	var best := ""
	var bd := PICK_PX
	for id in objs:
		var n: Node3D = objs[id]
		if not n.visible:
			continue
		var sp := _cam.unproject_position(n.global_position + Vector3(0, 0.4, 0))
		var d := sp.distance_to(p)
		if d < bd:
			bd = d
			best = id
	return best


## Bagaj deer darsan (testend shuud duudaj bolno)
func tap(id: String) -> void:
	if not objs.has(id):
		return
	# tooluur bagaj (jishee ni shuusiin lonh): huuhed hed udaa hiihee uuruu shiidne
	if odef[id].get("tap", "") == "count":
		counts[id] = int(counts.get(id, 0)) + 1
		_set_readout(id, "× %d" % counts[id])
		_bump(objs[id])
		return
	if si >= steps.size():
		return
	var st: Dictionary = steps[si]
	var ok_ids: Array = st.get("targets", [st.get("target", "")])
	if ok_ids.has(id) and not used.has(id):
		_reach(id, true)
		_apply(st, id)
	else:
		_reach(id, false)
		var wr: Dictionary = st.get("wrong", {})
		mistake(str(wr.get(id, st.get("wrong_default", gd.get("wrong_default", "Энэ алхамд өөр багаж хэрэгтэй. Зорилгоо дахин уншаад бод.")))))
		_bump(objs[id])
		_show_rings()


func _apply(st: Dictionary, id: String) -> void:
	var n: Node3D = objs[id]
	var act: String = st.get("action", "")
	match act:
		"move":
			var to: Vector3
			if st.has("to_obj"):
				to = objs[st["to_obj"]].position + _v3(st.get("offset", [0, 0]))
			else:
				to = _v3(st.get("to", [0, 0]))
			var tw := create_tween()
			tw.tween_property(n, "position", (n.position + to) / 2 + Vector3(0, 0.8, 0), 0.25)
			tw.tween_property(n, "position", to + Vector3(0, float(st.get("y", 0)), 0), 0.25)
		"on", "off":
			var g := n.get_node_or_null("glow")
			if g:
				g.visible = act == "on"
			var lev := n.get_node_or_null("lever")
			if lev:
				lev.rotation.z = 0.0 if act == "on" else 0.6
		"roll":
			var path: Array = st.get("path", [])
			var tw2 := create_tween()
			for pt in path:
				tw2.tween_property(n, "position", Vector3(float(pt[0]), float(pt[1]), float(pt[2])), float(st.get("dur", 0.6)))
		"fill":
			var lq := n.get_node_or_null("liquid")
			if lq:
				create_tween().tween_property(lq, "scale", Vector3(1, float(st.get("level", 2.0)), 1), 0.5)
		"remove":
			_hide(n)
			var partner: String = st.get("partners", {}).get(id, "")
			if partner != "" and objs.has(partner):
				_hide(objs[partner])
		"check_counts":
			var expect: Dictionary = st.get("expect", {})
			var ok := true
			for k in expect:
				if int(counts.get(k, 0)) != int(expect[k]):
					ok = false
			if not ok:
				var now := ", ".join(expect.keys().map(func(k): return "%s: %d" % [odef[k].get("label", k), int(counts.get(k, 0))]))
				mistake(str(st.get("fail", "Харьцаа таарахгүй байна.")) + " (Одоо: %s)" % now)
				for k in expect:
					counts[k] = 0
					_set_readout(k, "")
				_show_rings()
				return
			var lq2 := n.get_node_or_null("liquid")
			if lq2:
				create_tween().tween_property(lq2, "scale", Vector3(1, 18, 1), 0.6)
		_:
			_bump(n)
	for other in st.get("also_on", []):
		var og: Node = objs[other].get_node_or_null("glow") if objs.has(other) else null
		if og:
			og.visible = true
	if st.has("readout"):
		_set_readout(id, str(st["readout"]))
	for a in st.get("after", []):
		_set_readout(str(a["obj"]), str(a.get("text", "")))
	if st.has("record"):
		_add_row(st["record"])
	_update_balance()
	# olon bagajtai alham: buh bagajiig darsan bol duusna
	used.append(id)
	if used.size() < int(st.get("count", 1)):
		return
	used = []
	step_done(str(st.get("say", "")))
	si += 1
	_hide_rings()
	if si < steps.size():
		begin_step()
		_show_goal()
	else:
		_goal.text = "Туршилт дууслаа!"
		var q: Dictionary = gd.get("question", {})
		if q.is_empty():
			add_finish_button()
		else:
			ask_question(str(q["text"]), q["options"], int(q["answer"]), str(q.get("explanation", "")), add_finish_button)


# ---------- tuslah ----------

func _show_goal() -> void:
	if si < steps.size():
		var dots := ""
		for k in steps.size():
			dots += ("●" if k < si else ("◉" if k == si else "○")) + " "
		_steps_lbl.text = "%s  Алхам %d / %d" % [dots, si + 1, steps.size()]
		_goal.text = str(steps[si].get("goal", ""))
	else:
		_steps_lbl.text = "Туршилт дууслаа ✓"
		_goal.text = "Хэмжилтээ ашиглаад асуултад хариул"


func step_hints() -> Array:
	if si < steps.size():
		return steps[si].get("hints", gd.get("hints", []))
	return []


func step_difficulty() -> int:
	return int(steps[si].get("difficulty", gd.get("difficulty", 1))) if si < steps.size() else 1


func _show_rings() -> void:
	if wrong < HINT_AFTER or si >= steps.size():
		return
	var st: Dictionary = steps[si]
	for id in st.get("targets", [st.get("target", "")]):
		if _rings.has(id) and not used.has(id):
			_rings[id].visible = true


func _hide_rings() -> void:
	for id in _rings:
		_rings[id].visible = false


func _set_readout(id: String, text: String) -> void:
	if objs.has(id):
		var rd: Label3D = objs[id].get_node("readout")
		rd.text = text


func _add_row(cells: Array) -> void:
	if _table == null:
		return
	for c_ in cells:
		_table.add_child(UI.label(str(c_), 26, Color.WHITE, 900, false))
	rows.append(cells)


func _bump(n: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(1.12, 1.12, 1.12), 0.08)
	tw.tween_property(n, "scale", Vector3.ONE, 0.12)


func _hide(n: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(n, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
	tw.tween_callback(func(): n.visible = false)
	n.set_meta("gone", true)


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), 0, float(a[1]))


## Jin: zuun/baruun talin haragdaj bui jingiin niilber -> damnuurgiin haziilt
func _update_balance() -> void:
	for id in objs:
		if odef[id].get("kind", "") != "balance":
			continue
		var l := 0.0
		var r := 0.0
		for j in objs:
			var o: Dictionary = odef[j]
			if not o.has("side") or objs[j].get_meta("gone", false):
				continue
			var m := float(o.get("mass", 1))
			if o["side"] == "L":
				l += m
			else:
				r += m
		var beam: Node3D = objs[id].get_node("beam")
		create_tween().tween_property(beam, "rotation:z", clampf((l - r) * 0.06, -0.35, 0.35), 0.4)
