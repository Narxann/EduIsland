extends MiniGame
## Nalu havtgai ba hodolgoon: JINHENE FIZIK (RigidBody3D bumbug, StaticBody3D nalu havtgai).
## Suragch untsugiig (slider) solij "Эхлэх" darna -> bumbug onhrono -> barianii shugam (Area3D)
## deer hurehed sekundomer zogsono. 3 uur untsugaar hemjsenii daraa dugnelt asuult.
##
## game_data:
##   length: 1.8          hemjih zam (m) - ehleh shugamaas bariand hurtel
##   angle_min/max/step   slider-iin hyazgaar (gradus)
##   need: 3              heden uur untsugaar hemjih
##   question: {text, options, answer, explanation}
##
## Tenhleg: nalu havtgai X tenhleg durguu, Z tenhlegiig toiruulan rotation.z = +untsug.
## Tegeheer +X tal ni deeshee urgugdunu (ehleh tseg), -X tal ni doodoh (baria).

const RAMP_LEN := 2.0     # havtangiin urt (m)
const THICK := 0.06
const BALL_R := 0.07
const BOTTOM := Vector3(-0.95, 0.0, 0.0)   # havtangiin dood irmeg (shiree deer)

var gd := {}
var path_len := 1.8
var angle := 20.0
var need := 3

var _vp: SubViewport
var _cam: Camera3D
var _world: Node3D
var ramp_body: StaticBody3D
var ball: RigidBody3D
var finish_zone: Area3D
var start_marker: Marker3D
var _protractor: Label3D
var _watch: Label3D

var running := false
var elapsed := 0.0
var results := {}      # untsug (int) -> hugatsaa (float)
var _asked := false

var _slider: HSlider
var _angle_lbl: Label
var _time_lbl: Label
var _start_btn: Button
var _reset_btn: Button
var _table: GridContainer
var _goal: Label
var _ctl: PanelContainer


func _setup() -> void:
	dark = true


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	path_len = float(gd.get("length", 1.8))
	need = int(gd.get("need", 3))
	angle = float(gd.get("angle_start", 20))

	var task := UI.glass(28)
	var tv := UI.vbox(6)
	task.add_child(tv)
	tv.add_child(UI.label(str(gd.get("task", "")), 24, Color.WHITE, 800))
	_goal = UI.label("", 24, Color("#7fb8ff"), 900)
	tv.add_child(_goal)
	body.add_child(task)

	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cont.custom_minimum_size = Vector2(0, 340)
	body.add_child(cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.physics_object_picking = false
	cont.add_child(_vp)
	_build_scene()

	# untsug + hugatsaa
	_ctl = UI.glass(28)
	var ctl := _ctl
	var cv := UI.vbox(10)
	ctl.add_child(cv)
	var top := UI.hbox(12)
	_angle_lbl = UI.label("", 28, Color.WHITE, 900, false)
	_angle_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_angle_lbl)
	_time_lbl = UI.label("t = 0.00 с", 28, Color("#8fd0ff"), 900, false)
	top.add_child(_time_lbl)
	cv.add_child(top)
	_slider = HSlider.new()
	_slider.min_value = float(gd.get("angle_min", 10))
	_slider.max_value = float(gd.get("angle_max", 40))
	_slider.step = float(gd.get("angle_step", 5))
	_slider.value = angle
	_slider.custom_minimum_size = Vector2(0, 64)
	_style_slider(_slider)
	_slider.value_changed.connect(_on_angle)
	cv.add_child(_slider)
	var row := UI.hbox(12)
	_start_btn = UI.primary("Эхлэх")
	_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_btn.custom_minimum_size.y = 88
	_start_btn.pressed.connect(start_run)
	row.add_child(_start_btn)
	_reset_btn = UI.glass_button("Дахин", 30)
	_reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_btn.pressed.connect(reset_run)
	row.add_child(_reset_btn)
	cv.add_child(row)
	body.add_child(ctl)

	# hemjiltiin husnegt (tray dotor)
	_table = GridContainer.new()
	_table.columns = 3
	_table.add_theme_constant_override("h_separation", 28)
	for c_ in ["Өнцөг", "Хугацаа (t)", "Хурд (v = s/t)"]:
		_table.add_child(UI.label(c_, 22, UI.ON_GLASS_SUB, 900, false))
	tray_box.add_child(_table)
	tray_box.move_child(_table, 1)
	journal_cols = ["Өнцөг", "Хугацаа (t)", "Хурд (v = s/t)"]

	_on_angle(angle)
	_update_goal()


# ---------- 3D tsex ----------

func _build_scene() -> void:
	_world = Node3D.new()
	_vp.add_child(_world)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141c29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#b3c3db")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_hdr_threshold = 1.0
	we.environment = env
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	_world.add_child(sun)
	var spot := OmniLight3D.new()
	spot.position = Vector3(0.3, 2.2, 1.2)
	spot.light_color = Color("#dfeaff")
	spot.light_energy = 0.8
	spot.omni_range = 5.0
	_world.add_child(spot)

	_cam = Camera3D.new()
	_cam.keep_aspect = Camera3D.KEEP_WIDTH
	_cam.fov = 52
	_world.add_child(_cam)
	_cam.look_at_from_position(Vector3(0.1, 1.55, 3.9), Vector3(0.1, 0.4, 0.0))

	# shiree (StaticBody3D): baraan chuluu, tsenher LED irmeg
	var bench := StaticBody3D.new()
	bench.name = "Bench"
	var bcol := CollisionShape3D.new()
	var bshape := BoxShape3D.new()
	bshape.size = Vector3(6.0, 0.3, 2.4)
	bcol.shape = bshape
	bcol.position = Vector3(0, -0.15, 0)
	bench.add_child(bcol)
	bench.add_child(LP.box(Vector3(6.0, 0.3, 2.4), Color("#4f5762"), Vector3(0, -0.15, 0)))
	var edge := LP.box(Vector3(6.0, 0.05, 0.06), Color.WHITE, Vector3(0, -0.05, 1.21))
	edge.material_override = SCN.glow_mat(Color("#3d8bff"), 3.0)
	bench.add_child(edge)
	bench.physics_material_override = _pmat(0.6, 0.1)
	_world.add_child(bench)
	_world.add_child(LP.box(Vector3(6.0, 2.6, 0.1), Color("#1f2835"), Vector3(0, 1.2, -1.2)))
	var wl := LP.box(Vector3(6.0, 0.04, 0.04), Color.WHITE, Vector3(0, 0.25, -1.14))
	wl.material_override = SCN.glow_mat(Color("#3d8bff"), 2.2)
	_world.add_child(wl)

	# nalu havtgai (StaticBody3D): mod havtan + shar metr + ehleh/baria shugam
	ramp_body = StaticBody3D.new()
	ramp_body.name = "RampBody"
	var rcol := CollisionShape3D.new()
	var rshape := BoxShape3D.new()
	rshape.size = Vector3(RAMP_LEN, THICK, 0.36)
	rcol.shape = rshape
	ramp_body.add_child(rcol)
	ramp_body.add_child(LP.box(Vector3(RAMP_LEN, THICK, 0.36), Color("#b98a52"), Vector3.ZERO))
	# huree (2 tald mod irmeg) - bumbug unahgui
	for sz in [-1, 1]:
		var rail := CollisionShape3D.new()
		var rs := BoxShape3D.new()
		rs.size = Vector3(RAMP_LEN, 0.08, 0.03)
		rail.shape = rs
		rail.position = Vector3(0, 0.05, 0.195 * sz)
		ramp_body.add_child(rail)
		ramp_body.add_child(LP.box(Vector3(RAMP_LEN, 0.08, 0.03), Color("#8a6a42"), Vector3(0, 0.05, 0.195 * sz)))
	var tape := LP.box(Vector3(path_len, 0.005, 0.05), Color("#f2c230"), Vector3(0, THICK / 2 + 0.003, 0.13))
	ramp_body.add_child(tape)
	for i in 10:
		var tk := LP.box(Vector3(0.008, 0.006, 0.05), Color("#1d2733"), Vector3(-path_len / 2 + i * path_len / 9.0, THICK / 2 + 0.006, 0.13))
		ramp_body.add_child(tk)
	var sline := LP.box(Vector3(0.025, 0.006, 0.34), Color("#2ecc71"), Vector3(RAMP_LEN / 2 - 0.1, THICK / 2 + 0.004, 0))
	ramp_body.add_child(sline)
	var fline := LP.box(Vector3(0.025, 0.006, 0.34), Color("#e74c3c"), Vector3(-RAMP_LEN / 2 + 0.1, THICK / 2 + 0.004, 0))
	ramp_body.add_child(fline)
	ramp_body.physics_material_override = _pmat(0.9, 0.0)
	_world.add_child(ramp_body)

	# ehleh tseg (Marker3D) - havtangiin child: untsug solihod hamt ergene
	start_marker = Marker3D.new()
	start_marker.name = "StartMarker"
	start_marker.position = Vector3(RAMP_LEN / 2 - 0.1, THICK / 2 + BALL_R + 0.004, 0)
	ramp_body.add_child(start_marker)

	# baria (Area3D) - dood irmeg deer
	finish_zone = Area3D.new()
	finish_zone.name = "FinishZone"
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(0.04, 0.4, 0.5)
	fcol.shape = fshape
	finish_zone.add_child(fcol)
	finish_zone.position = Vector3(-RAMP_LEN / 2 + 0.1, 0.2, 0)
	ramp_body.add_child(finish_zone)
	finish_zone.body_entered.connect(_on_finish)

	# turshiltiin bumbug (RigidBody3D)
	ball = RigidBody3D.new()
	ball.name = "TestObject"
	ball.mass = 0.2
	ball.continuous_cd = true
	ball.physics_material_override = _pmat(0.9, 0.05)
	var bc := CollisionShape3D.new()
	var bs := SphereShape3D.new()
	bs.radius = BALL_R
	bc.shape = bs
	ball.add_child(bc)
	var bm := LP.sphere(BALL_R, Color("#c9ced6"), Vector3.ZERO, 16)
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color("#c9ced6")
	mm.metallic = 0.85
	mm.roughness = 0.25
	bm.material_override = mm
	ball.add_child(bm)
	ball.add_child(LP.box(Vector3(0.02, 0.02, BALL_R * 2.02), Color("#2f6fde"), Vector3.ZERO))   # ergelt haragdah zuraas
	_world.add_child(ball)

	# tulguur, untsug hemjigch, sekundomer, termometr (hamaaraguu bagaj)
	_protractor = LP.label("20°", 30, Color("#ffffff"))
	_protractor.outline_modulate = Color(0.05, 0.08, 0.14, 0.9)
	_protractor.position = BOTTOM + Vector3(0.45, 0.12, 0.3)
	_world.add_child(_protractor)
	var pr := LP.cyl(0.28, 0.28, 0.01, 16, Color("#dfe6ee"), BOTTOM + Vector3(0.02, 0.006, 0.32))
	_world.add_child(pr)
	var watch := Node3D.new()
	watch.position = Vector3(1.55, 0.0, 0.55)
	watch.add_child(LP.cyl(0.16, 0.16, 0.06, 18, Color("#22262c"), Vector3(0, 0.03, 0)))
	watch.add_child(LP.cyl(0.13, 0.13, 0.01, 18, Color("#cfe3c8"), Vector3(0, 0.065, 0)))
	_world.add_child(watch)
	_watch = LP.label("0.00", 30, Color("#9ff0c0"))
	_watch.outline_modulate = Color(0.05, 0.08, 0.14, 0.9)
	_watch.position = Vector3(1.55, 0.32, 0.55)
	_world.add_child(_watch)
	var th := LP.cyl(0.02, 0.02, 0.5, 8, Color("#eef3f7"), Vector3(-1.9, 0.02, 0.6))
	th.rotation.z = PI / 2
	_world.add_child(th)
	_world.add_child(LP.sphere(0.035, Color("#d94a3a"), Vector3(-1.63, 0.03, 0.6), 8))
	var lbl := LP.label("s = %.1f м" % path_len, 26, Color("#ffe27a"))
	lbl.outline_modulate = Color(0.05, 0.08, 0.14, 0.9)
	lbl.position = Vector3(0.05, 0.95, 0.35)
	_world.add_child(lbl)
	for l in _world.find_children("*", "Label3D", true, false):
		(l as Label3D).pixel_size = 0.0035
	_place_ramp()


func _pmat(friction: float, bounce: float) -> PhysicsMaterial:
	var m := PhysicsMaterial.new()
	m.friction = friction
	m.bounce = bounce
	m.rough = true
	return m


## Untsugaar havtangiin bairlal: dood irmeg BOTTOM deer togtono, deed tal ni +X tald urgugdunu
func _place_ramp() -> void:
	var th := deg_to_rad(angle)
	var dir := Vector3(cos(th), sin(th), 0)         # dooroos deesh
	var n := Vector3(-sin(th), cos(th), 0)          # gadargiin normal
	ramp_body.rotation = Vector3(0, 0, th)
	ramp_body.position = BOTTOM + dir * (RAMP_LEN / 2.0) - n * (THICK / 2.0) + Vector3(0, 0.02, 0)
	# deed uzuuriin tulguur
	var sup: Node3D = _world.get_node_or_null("Support")
	if sup:
		sup.queue_free()
	var top := BOTTOM + dir * RAMP_LEN
	var s := LP.box(Vector3(0.1, maxf(0.05, top.y), 0.3), Color("#6b5236"), Vector3(top.x - 0.06, top.y / 2.0, 0))
	s.name = "Support"
	_world.add_child(s)
	if _protractor:
		_protractor.text = "%d°" % int(angle)
	reset_run()


# ---------- tovchnuud ----------

func _on_angle(v: float) -> void:
	angle = v
	_angle_lbl.text = "Өнцөг %d°" % int(v)
	if ramp_body:
		_place_ramp()


## "Эхлэх": bumbugiig ehleh tseg deer tavij, hurd/ergeltiig tegleed sullana
func start_run() -> void:
	if running:
		return
	if results.has(int(angle)):
		mistake("%d° өнцгөөр аль хэдийн хэмжсэн. Өөр өнцөг сонгоод харьцуулаарай." % int(angle))
		return
	_put_ball()
	ball.freeze = false
	ball.sleeping = false
	elapsed = 0.0
	running = true
	_slider.editable = false
	_start_btn.disabled = true


## "Дахин": anhnii tuluv
func reset_run() -> void:
	running = false
	elapsed = 0.0
	_put_ball()
	if _time_lbl:
		_time_lbl.text = "t = 0.00 с"
	if _watch:
		_watch.text = "0.00"
	if _slider:
		_slider.editable = true
	if _start_btn:
		_start_btn.disabled = false


func _put_ball() -> void:
	if ball == null or start_marker == null:
		return
	ball.freeze = true
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	# Marker3D-iin global bairlal (havtan ergesen ch zuv)
	var t := Transform3D(Basis(), start_marker.global_position if start_marker.is_inside_tree() else Vector3.ZERO)
	ball.global_transform = t


func _physics_process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	_time_lbl.text = "t = %.2f с" % elapsed
	_watch.text = "%.2f" % elapsed
	# Area3D alzsan tohioldold: bumbug barianii shugamiig davsan uu (nuutsalt)
	var fx := finish_zone.global_position.x
	if ball.global_position.x <= fx:
		_on_finish(ball)
	elif ball.global_position.y < -1.0 or elapsed > 15.0:
		running = false
		main.toast("Бөмбөг замаасаа гарчихлаа. \"Дахин\" дараад дахин оролдоорой.")
		_start_btn.disabled = false
		_slider.editable = true


func _on_finish(b: Node) -> void:
	if not running or b != ball:
		return
	running = false
	var t := snappedf(elapsed, 0.01)
	results[int(angle)] = t
	_add_row(int(angle), t)
	_start_btn.disabled = false
	_slider.editable = true
	feedback.visible = true
	feedback.add_theme_color_override("font_color", Color("#8fd0ff"))
	feedback.text = "%d°: t = %.2f с, v = %.2f м/с" % [int(angle), t, path_len / t]
	_update_goal()
	if results.size() >= need and not _asked:
		_asked = true
		step_done("%d өөр өнцгөөр хэмжлээ." % need)
		_ctl.visible = false   # turshilt duussan: delgets deer zai garguulna
		var q: Dictionary = gd.get("question", {})
		if q.is_empty():
			add_finish_button()
		else:
			ask_question(str(q.get("text", "")), q.get("options", []), int(q.get("answer", 0)), str(q.get("explanation", "")), _after_q1)


func _after_q1() -> void:
	var q2: Dictionary = gd.get("question2", {})
	if q2.is_empty():
		add_finish_button()
	else:
		ask_question(str(q2.get("text", "")), q2.get("options", []), int(q2.get("answer", 0)), str(q2.get("explanation", "")), add_finish_button)


func _add_row(a: int, t: float) -> void:
	var cells := ["%d°" % a, "%.2f с" % t, "%.2f м/с" % (path_len / t)]
	for c_ in cells:
		_table.add_child(UI.label(c_, 26, Color.WHITE, 900, false))
	record(cells)


func _update_goal() -> void:
	_goal.text = "Хэмжилт %d/%d: өнцгөө солиод \"Эхлэх\" дар" % [mini(results.size(), need), need] if results.size() < need else "Хэмжилт бүрэн. Дүгнэлтээ хий."


func _style_slider(s: HSlider) -> void:
	var track := UI.box_style(Color(1, 1, 1, 0.18), 8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := UI.box_style(UI.BLUE, 8)
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var img := Image.create(44, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 44:
		for x in 44:
			var d := Vector2(x - 21.5, y - 21.5).length()
			if d < 20:
				img.set_pixel(x, y, Color.WHITE if d < 15 else UI.BLUE)
	var tex := ImageTexture.create_from_image(img)
	s.add_theme_icon_override("grabber", tex)
	s.add_theme_icon_override("grabber_highlight", tex)


func step_hints() -> Array:
	return gd.get("hints", ["Өнцгийг 10°, 20°, 30° гэх мэт ялгаатай сонгоод хугацааг харьцуул.", "Өнцөг ихсэхэд бөмбөг хурдан эсвэл удаан явж байна уу? Хүснэгтээ хар."])
