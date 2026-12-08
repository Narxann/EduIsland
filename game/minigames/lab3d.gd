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


func _setup() -> void:
	dark = true


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	steps = gd.get("steps", [])
	var task := UI.glass(28)
	var tv := UI.vbox(6)
	task.add_child(tv)
	tv.add_child(UI.label(str(gd.get("task", "")), 26, Color.WHITE, 800))
	_goal = UI.label("", 26, Color("#7fb8ff"), 900)
	tv.add_child(_goal)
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
		journal_cols = cols
	_show_goal()


# ---------- 3D shiree ----------

func _build_lab() -> void:
	var w := Node3D.new()
	_vp.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("#141c29")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#c3d0e3")
	env.environment.ambient_light_energy = 0.45
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment.glow_enabled = true
	env.environment.glow_hdr_threshold = 1.0
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-60, 25, 0)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	w.add_child(sun)
	_cam = Camera3D.new()
	# utas bosoo tul shireeg orgonoor ni bagtaana (KEEP_WIDTH), deereesh harna
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.fov = 58
	w.add_child(_cam)
	_cam.look_at_from_position(Vector3(0, 8.6, 6.2), Vector3(0, 0.0, 0.4))
	if str(gd.get("scene", "")) == "outdoor":
		_outdoor_set(w, env.environment, sun)
	else:
		_lab_table(w)
	_place_objects(w)


## Gadaa (v3): uulnii energ, nogoon zuleg, ard ni zurmal Hangai. Bagajuud ijil.
func _outdoor_set(w: Node3D, env: Environment, sun: DirectionalLight3D) -> void:
	env.background_color = Color("#4b99e7")
	env.ambient_light_color = Color("#d8d0bf")
	env.ambient_light_energy = 0.45
	env.glow_enabled = false
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color("#ffe9c7")
	sun.light_energy = 0.75
	env.tonemap_exposure = 0.8
	_cam.look_at_from_position(Vector3(0, 6.4, 7.4), Vector3(0, 0.6, 0.0))
	# zuleg (shireenii orond), tegsh bish: hoyor ungu
	w.add_child(LP.box(Vector3(30, 0.3, 20), Color("#4f6529"), Vector3(0, -0.15, -4)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40:
		var p := Vector3(rng.randf_range(-9, 9), 0.0, rng.randf_range(-6, 3))
		w.add_child(LP.box(Vector3(rng.randf_range(0.4, 1.2), 0.02, rng.randf_range(0.4, 1.0)), Color("#465b24") if i % 2 else Color("#5a7030"), p))
	# ard ni panorama zurag (hol uul)
	var tex: Texture2D = load("res://assets/maps/khangai_backdrop.webp")
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(34, 19)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material_override = m
	q.position = Vector3(0, 5.2, -11)
	w.add_child(q)
	# jijig chuluud, mod
	for i in 6:
		var rp := Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-6, -2.8))
		w.add_child(KIT.tint(KIT.make("hex/rock_single_" + "ABCDE"[i % 5], rp, rng.randf_range(0.8, 1.4), rng.randf() * 360), Color(0.85, 0.83, 0.8)))
	for i in 7:
		w.add_child(LP.larch(Vector3(-9.0 + i * 3.0 + rng.randf(), 0, -7.0 - rng.randf() * 2.0), rng.randf_range(3.5, 5.0), i))


func _lab_table(w: Node3D) -> void:
	# shiree (laboratoriin tsagaan-tsenher, zurag 3 shig)
	# baraan chuluun shiree, tsenher LED irmeg (concept zurag 4)
	w.add_child(LP.box(Vector3(10, 0.3, 4.4), Color("#555d68"), Vector3(0, -0.15, 0)))
	var edge := LP.box(Vector3(10, 0.06, 0.08), Color.WHITE, Vector3(0, -0.05, 2.22))
	edge.material_override = SCN.glow_mat(Color("#3d8bff"), 3.0)
	w.add_child(edge)
	w.add_child(LP.box(Vector3(10, 0.25, 0.25), Color("#2b313a"), Vector3(0, -0.2, 2.2)))
	w.add_child(LP.box(Vector3(22, 8.0, 0.2), Color("#222b38"), Vector3(0, 1.6, -2.4)))
	w.add_child(LP.box(Vector3(22, 0.2, 14), Color("#2a323e"), Vector3(0, -1.2, 2.0)))   # laboratoriin shal (shireenii doord)
	var wl := LP.box(Vector3(10, 0.05, 0.05), Color.WHITE, Vector3(0, 0.4, -2.28))
	wl.material_override = SCN.glow_mat(Color("#3d8bff"), 2.5)
	w.add_child(wl)


func _place_objects(w: Node3D) -> void:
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


## Bagajiin san. Shine turul nemeh bol end neg "match" mor nemne.
func _make(o: Dictionary) -> Node3D:
	var n := Node3D.new()
	var kind: String = o.get("kind", "box")
	match kind:
		"beaker":
			n.add_child(LP.cyl(0.42, 0.38, 1.0, 14, Color(0.8, 0.92, 1.0), Vector3(0, 0.5, 0)))
			var water := LP.cyl(0.38, 0.35, 0.6, 14, Color("#4fb6e2"), Vector3(0, 0.32, 0))
			water.name = "liquid"
			n.add_child(water)
		"burner":
			n.add_child(LP.cyl(0.35, 0.45, 0.3, 10, Color("#2b2f36"), Vector3(0, 0.15, 0)))
			n.add_child(LP.cyl(0.12, 0.12, 0.6, 8, Color("#9aa0a6"), Vector3(0, 0.6, 0)))
			var fl := LP.cyl(0.0, 0.18, 0.5, 8, Color("#ff8a2a"), Vector3(0, 1.15, 0))
			fl.name = "glow"
			fl.visible = false
			n.add_child(fl)
		"stand":
			n.add_child(LP.box(Vector3(1.2, 0.08, 0.8), Color("#2b2f36"), Vector3(0, 0.04, 0)))
			n.add_child(LP.cyl(0.05, 0.05, 2.4, 6, Color("#9aa0a6"), Vector3(-0.45, 1.2, -0.25)))
			n.add_child(LP.cyl(0.5, 0.5, 0.05, 14, Color("#9aa0a6"), Vector3(0, 1.45, 0)))
		"thermometer":
			var t := LP.cyl(0.06, 0.06, 1.4, 8, Color("#f4f1ea"), Vector3(0, 0.7, 0))
			n.add_child(t)
			n.add_child(LP.sphere(0.11, Color("#d8352a"), Vector3(0, 0.06, 0), 8))
		"stopwatch":
			n.add_child(LP.cyl(0.35, 0.35, 0.15, 16, Color("#2b2f36"), Vector3(0, 0.08, 0)))
			n.add_child(LP.cyl(0.28, 0.28, 0.02, 16, Color("#f4f1e6"), Vector3(0, 0.17, 0)))
			n.add_child(LP.box(Vector3(0.1, 0.12, 0.1), Color("#d94a3a"), Vector3(0, 0.12, -0.4)))
		"ruler", "tape":
			n.add_child(LP.box(Vector3(1.8, 0.04, 0.3), Color("#f2c94c") if kind == "ruler" else Color("#e0644a"), Vector3(0, 0.02, 0)))
			for i in 10:
				n.add_child(LP.box(Vector3(0.02, 0.05, 0.12), Color("#1d2733"), Vector3(-0.8 + i * 0.178, 0.04, -0.08)))
		"ramp":
			var r := LP.box(Vector3(3.6, 0.12, 0.7), Color("#b07d4f"), Vector3(0, 0.6, 0))
			r.rotation.z = -0.3
			n.add_child(r)
			n.add_child(LP.box(Vector3(0.2, 1.15, 0.7), Color("#7a5234"), Vector3(-1.75, 0.58, 0)))
		"ball":
			n.add_child(LP.sphere(0.22, Color("#d94a3a"), Vector3(0, 0.22, 0), 12))
		"rock":
			var rk := LP.sphere(0.24, Color("#8f8a80"), Vector3(0, 0.2, 0), 6)
			rk.scale = Vector3(1.1, 0.85, 1.0)
			n.add_child(rk)
		"chute":
			# modon suvag: ramp-tai ijil hemjee (alhamuudiin zam ijil), hajuu havtan + hul
			var wood := Color("#9a6b3f")
			var ch := Node3D.new()
			ch.position = Vector3(0, 0.6, 0)
			ch.rotation.z = -0.3
			ch.add_child(LP.box(Vector3(3.6, 0.08, 0.6), wood))
			for sz in [-1, 1]:
				ch.add_child(LP.box(Vector3(3.6, 0.22, 0.06), wood.darkened(0.15), Vector3(0, 0.1, 0.3 * sz)))
			n.add_child(ch)
			for lx in [-1.6, -0.6]:
				var hgt: float = 0.6 - lx * 0.3
				n.add_child(LP.box(Vector3(0.1, hgt, 0.1), wood.darkened(0.3), Vector3(lx, hgt / 2.0, 0.3)))
				n.add_child(LP.box(Vector3(0.1, hgt, 0.1), wood.darkened(0.3), Vector3(lx, hgt / 2.0, -0.3)))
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
		_apply(st, id)
	else:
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
		_goal.text = "Алхам %d/%d: %s" % [si + 1, steps.size(), steps[si].get("goal", "")]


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
	record(cells)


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
