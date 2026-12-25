extends Control
## HUB: 3D yertonts (B-iin Akademiin aral + Science District) - aplikatsiin gol delgets.
## main.show_screen("world3d", {"spawn": "science"} | {"goto": "motion_speed"} | {"panel": "lessons"})
##   - SubViewport dotor scenes/main/main_island.tscn (B-g oorchlohgui)
##   - Zuun deed: Gazriin zurag / Hicheeluud / Minii dur  (navigatsi)
##   - Deed dund: "Daraagiin zorilgo" + chiglel zaasan sum, gazar deer altan gereliin bagana
##   - InteractionManager: kameriin harj baigaa (1st/mor) esvel hamgiin oir Interactable
##   - Busad delgets ruu yavaad butsaj irehed omnoh bairlal deeree garna

const WORLD_SCENE := "res://scenes/main/main_island.tscn"
const SPAWNS := {
	"academy": Vector3(12, 0.3, 0),
	"science": Vector3(-21, 0.3, -40),
	"motion": Vector3(-19, 0.3, -50),
}
## Gazriin zurag deerh gazruud: [ner, bairlal, radius]
const PLACES := [
	["Академи", Vector3(-12, 0, 0), 28.0],
	["Эхлэх арал", Vector3(60, 0, 0), 10.0],
	["Шинжлэх ухааны талбай", Vector3(-21, 0, -46.8), 11.0],
	["Хөдөлгөөн & Хурд", Vector3(0, 0, -62.4), 17.0],
	["Дулааны төв", Vector3(-48, 0, -52), 13.0],
	["Цахилгааны лаб", Vector3(-36, 0, -83.1), 13.0],
]

static var last_pos := Vector3.ZERO
static var last_yaw := 0.0

var main: Node
var args := {}

var vp: SubViewport
var scene: Node3D
var player: CharacterBody3D
var joy: VJoystick
var act_btn: Button
var cam_btn: Button
var card: PanelContainer
var card_box: VBoxContainer
var current: Interactable = null
var motion: MotionExperiment
var circuits: Array = []
var map: WorldMapV2
var objective: Dictionary = {}     # {"id", "title", "pos"}
var _obj_label: Label
var _obj_dist: Label
var _obj_arrow: Control
var _go_btn: Button
var _right_col: Control
var bench_mode := false   # ширээний горим (цахилгааны лаб): alhah HUD nuugdana


## Shireenii gorimd ertontsiin HUD (joystick, vildliin tovch, zorilgo, rail) nuugdana
func set_world_hud(on: bool) -> void:
	bench_mode = not on
	for n in [joy, _right_col, _chip, _hand_chip]:
		if n:
			n.visible = on
	if main and main.rail:
		main.rail.visible = on
var _beacon: Node3D
var _cross: Control
var _nav_col: Control
var _chip: Control
var _zone := ""
var academy: AcademyZone
var math_isle: MathIsland
var _drag_idx := -1


func _ready() -> void:
	add_to_group("world3d_screen")
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cont.mouse_filter = Control.MOUSE_FILTER_STOP
	cont.gui_input.connect(_on_view_input)
	add_child(cont)
	vp = SubViewport.new()
	vp.own_world_3d = true
	cont.add_child(vp)

	scene = load(WORLD_SCENE).instantiate()
	vp.add_child(scene)
	var hud := scene.get_node_or_null("HUD")
	if hud:
		hud.visible = false   # B-iin HUD-iin orond A-iin top bar
	player = scene.get_node("Player")
	# matematikiin aral: _place_player-ees omno (goto/travel shine station-iig oloh)
	math_isle = MathIsland.build(scene, self)
	_place_player()

	for st in scene.find_children("Station_*", "", true, false):
		if st.has_signal("station_used"):
			st.station_used.connect(open_station)
	_apply_character()
	_thin_trees()
	_clear_bench_lamps()
	_find_signs()
	# map-iin chimeglel (layer 20) togloomyn kamert haragdahgvi
	player.camera.cull_mask &= ~(1 << (IsoMap.MAP_LAYER - 1))
	_build_controls()
	# demo review: kamer dvriin ar talaas doogvur bsan tul shidteenii malgai delgetsiin 40%-iig halhalj bsan.
	# Jaahan deeshees (≈16°) harna -> zam, station tod haragdana
	player.spring.rotation.x = deg_to_rad(-15.0)
	player._tp_length = 8.0
	player.spring.spring_length = 8.0
	# naluu (layer 2, zovhon bombogt) dotor kamer orj delgets bvten shar bolj bsan
	player.spring.collision_mask |= 2
	_build_nav()
	_build_card()
	_remove_fake_readings()
	motion = MotionExperiment.attach(scene, self)
	circuits = CircuitBench.attach_all(scene, self)
	_beacon = _make_beacon()
	scene.add_child(_beacon)
	update_objective()
	if args.get("panel", "") == "lessons":
		open_lessons()
	elif args.get("open_map", false):
		open_map.call_deferred()
	elif args.has("goto_title"):
		toast("Зорилго: " + str(args["goto_title"]), 3.0)
	# optimizer-iig hamgiin suuld: tuurshiltiin ongo, node-uud batch-d orohgui baih
	# huuchin Akademiin barilga/mod-iig optimizer batch hiihees omno hasna
	academy = AcademyZone.prepare(scene, self)
	await get_tree().process_frame
	WorldOptimizer.apply(scene)
	# shine Gothic Akademi (optimizer-iin daraa: bake hiigdsen MultiMesh-iig oorchlohgvi)
	academy.attach()
	# hongon gorim (utas): suuder, glow, hol gerel untraana (Akademiin daraa: tvvnii gerluud ch orno)
	Graphics.apply_world(scene)
	_fix_goto_spawn()
	_show_restore()
	if main and not args.get("open_map", false):
		if IntroStory.should_show():
			# anh udaa: ehleed nomiin sanchiin tanilsuulga, daraa ni tovchnuudyn zaavar
			var intro := IntroStory.new()
			intro.finished.connect(func(): if is_inside_tree() and CoachTour.should_show(): _start_tour())
			main.add_child(intro)
			tree_exiting.connect(func(): if is_instance_valid(intro): intro.queue_free())
		elif CoachTour.should_show():
			_start_tour()


## Utas/tablet eseh (web demo-g komp'yuteroos toglodog -> WASD gej helne)
static func is_touch() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func move_hint() -> String:
	if is_touch():
		return "Зүүн доод дугуйг чирж явна. Дэлгэцийг чирвэл камер эргэнэ."
	return "W A S D (эсвэл сум) товчоор алхана, Shift - гүйх. Дэлгэцийг хулганаар чирвэл камер эргэнэ."


## Anhnii udaagiin zaavar: zorilgo -> zuun tses -> vildliin tovch
func _start_tour() -> void:
	var t := CoachTour.new()
	t.name = "CoachTour"
	t.steps = [
		[_chip, "Дараагийн эрэл", "Дээд талд хаашаа явахыг харуулна. Алтан сум ба гэрлийн багана замыг заана. «Очих» дарвал шууд хүрнэ."],
		[main.rail, "Зүүн цэс", "Газрын зураг, Даалгаврын тэмдэглэл, Дүр, Цүнх энд байна. Дарж үзээрэй."],
		[joy, "Хөдлөх", move_hint()],
		[null, "Станц нээх", "Станцад ойртоход баруун доод талд «Станц нээх» товч гарна (E). Амжилт!"],
	]
	main.add_child(t)
	# delgets soligdohod zaavar ch hamt alga bolno (daraa dahin garna, tour_done=false bol)
	tree_exiting.connect(func(): if is_instance_valid(t): t.queue_free())


func _place_player() -> void:
	var sp: String = args.get("spawn", "")
	var target := Vector3.ZERO
	var yaw := 20.0
	if SPAWNS.has(sp):
		target = SPAWNS[sp]
	elif args.has("goto"):
		for st in scene.find_children("Station_" + str(args["goto"]), "", true, false):
			target = _spot_near(st)
	elif last_pos != Vector3.ZERO:
		target = last_pos
		yaw = last_yaw
	if target != Vector3.ZERO:
		player.global_position = target
		player.cam_pivot.rotation.y = deg_to_rad(yaw)
	if args.has("goto"):
		var found := scene.find_children("Station_" + str(args["goto"]), "", true, false)
		if not found.is_empty():
			_goto_st = found[0]


## _ready dotor physics bvten belen bish tul goto-giin bairlaliig 2 physics frame-iin daraa dahin zasna
var _goto_st: Node3D = null


func _fix_goto_spawn() -> void:
	if _goto_st == null or not is_instance_valid(_goto_st):
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	_put_at(safe_spot(_goto_st), _goto_st.global_position)
	_goto_st = null


## Dasgal duusgaad 3D ruu butsahad: tuhain bvs ruu avaachaad altan och + "sergelee" (demo review #4)
## Umnu ni dasgal 3D ertontsoos tusdaa "shalgalt" shig sanagddag bsan.
const RESTORE_ST := {"physics": {1: "motion_speed", 2: "thermal_heating", 3: "circuit_1"}, "math": {1: "math_bridge", 2: "math_bridge", 3: "math_bridge"}}
const RESTORE_NAME := {"physics": {1: "Хөдөлгөөн & Хурд", 2: "Дулааны төв", 3: "Цахилгааны лаб"}, "math": {1: "Математикийн арал", 2: "Математикийн арал", 3: "Математикийн арал"}}


func _show_restore() -> void:
	var lr: Dictionary = GameState.last_restore
	if lr.is_empty() or args.has("goto"):
		return
	GameState.last_restore = {}
	var subj := str(lr.get("subject", ""))
	var ch := int(lr.get("c", 1))
	var sid := str(RESTORE_ST.get(subj, {}).get(ch, ""))
	var nodes := scene.find_children("Station_" + sid, "", true, false)
	if nodes.is_empty():
		return
	var st: Node3D = nodes[0]
	await get_tree().physics_frame
	await get_tree().physics_frame
	_put_at(safe_spot(st), st.global_position)
	var fx := _sparkle()
	scene.add_child(fx)
	fx.global_position = st.global_position + Vector3(0, 1.0, 0)
	fx.emitting = true
	get_tree().create_timer(4.0).timeout.connect(fx.queue_free)
	AudioManager.play("success", -4.0)
	var nm := str(RESTORE_NAME.get(subj, {}).get(ch, "Арал"))
	if lr.get("chapter_done", false):
		toast("Бүлэг бүтэн дууслаа! %s бүрэн сэргэлээ." % nm, 4.5)
	else:
		toast("Даалгавар дууслаа! %s-д гэрэл нэмэгдэж, нэг хэсэг сэргэлээ." % nm, 4.5)


## Altan och (CPUParticles3D: huuchin utsan deer GPU particle shaardahgvi)
func _sparkle() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 60
	p.one_shot = true
	p.explosiveness = 0.7
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 70
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -3.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.18
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.8, 0.2)
	m.material = mat
	p.mesh = m
	return p


## Toglogchiig tavih + kameriig harah tseg ruu ergvvlne
func _put_at(pos: Vector3, look := Vector3.INF) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	if look != Vector3.INF:
		var d := look - pos
		if Vector2(d.x, d.z).length() > 0.1:
			var yaw := atan2(-d.x, -d.z)
			player.cam_pivot.rotation.y = yaw
			player.model.rotation.y = yaw + PI


## Station-ii hajuud AYULGUI zogsooh gazar.
## Omno ni (2.5, 0, 2.5) eswel 2.2 m-iin tseg songodog bsan -> naluu, shat dotor garch gatsdag bsan (demo review).
## Odoo: station-ii ergen toirond 3 toirog x 12 tseg, deerees ni raycast hiij
##   - gazar tegsh (normal.y > 0.9), station-tai ijil ondortei
##   - kapsul bagtana (hana, shat, naluu bhgui)
##   - busad station-aas hol
## Ali ch tohirohgvi bol huuchin _spot_near.
func safe_spot(st: Node3D) -> Vector3:
	var space := player.get_world_3d().direct_space_state
	var base := st.global_position
	var others := []
	for n in scene.find_children("Station_*", "", true, false):
		if n != st and n is Node3D:
			others.append((n as Node3D).global_position)
	var cam_ball := SphereShape3D.new()
	cam_ball.radius = 0.45
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.8
	var best := Vector3.INF
	var best_score := -1e9
	for ring: float in [1.8, 2.4, 3.0]:
		for k in 12:
			var a := TAU * k / 12.0
			var p := base + Vector3(cos(a) * ring, 0, sin(a) * ring)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 6, 0), p + Vector3(0, -3, 0), player.collision_mask, [player.get_rid()])
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.9:
				continue
			var hp: Vector3 = hit["position"]
			if absf(hp.y - base.y) > 0.6:
				continue
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = cap
			sq.transform = Transform3D(Basis(), hp + Vector3(0, 1.05, 0))
			sq.collision_mask = player.collision_mask
			sq.exclude = [player.get_rid()]
			if not space.intersect_shape(sq, 1).is_empty():
				continue
			var gap := 1e9
			for o in others:
				gap = minf(gap, hp.distance_to(o))
			# kamer ar talaar (station-aas holdoh zug) chololtei baih: hana baival kamer dvr ruu shahagdaj
			# dvr haragdahgvi bolj bsan (demo review)
			var away := (hp - base)
			away.y = 0
			away = away.normalized()
			# SpringArm shig bombogoor (sphere) shalgana - nimgen ray ni naluugiin ireeg algasaad bsan
			var head := hp + Vector3(0, 1.6, 0)
			var mv := away * 7.5 + Vector3(0, 2.0, 0)
			var cq := PhysicsShapeQueryParameters3D.new()
			cq.shape = cam_ball
			cq.transform = Transform3D(Basis(), head)
			cq.motion = mv
			cq.collision_mask = player.spring.collision_mask
			cq.exclude = [player.get_rid()]
			var frac := space.cast_motion(cq)
			var clear := mv.length() * (frac[0] if frac.size() > 0 else 1.0)
			# oir baival sain (tovch garna), busad station-aas hol, kamer chololtei baival sain
			var score := minf(gap, 6.0) - ring * 0.8 + minf(clear, 7.0) * 1.5
			if score > best_score:
				best_score = score
				best = hp + Vector3(0, 0.15, 0)
	if best == Vector3.INF:
		return _spot_near(st)
	return best


## Station-ii hajuud zogsooh gazar. Umnu ni (2.5, 0, 2.5) togtmol bsan tul tsahilgaanii lab-d
## hajuu station (7) iluu oir bolood "Станц 7" tovch garch, zorilgo "Станц 5"-tai zoruu bsan.
## 8 chigleliig shalgaj, busad station-aas hamgiin hol baih tsegiig songono.
func _spot_near(st: Node3D) -> Vector3:
	var others := []
	for n in scene.find_children("Station_*", "", true, false):
		if n != st and n is Node3D:
			others.append((n as Node3D).global_position)
	var best := st.global_position + Vector3(2.5, 0.3, 2.5)
	var best_gap := -1.0
	for k in 8:
		var a := TAU * k / 8.0
		var p := st.global_position + Vector3(cos(a) * 2.2, 0.3, sin(a) * 2.2)
		var gap := 1e9
		for o in others:
			gap = minf(gap, p.distance_to(o))
		if gap > best_gap:
			best_gap = gap
			best = p
	return best


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## B-iin labuudiin delgets deerh TOGTMOL (huuramch) utguudiig arilgana - tuurshilt hiigdeegvi bol "—"
func _remove_fake_readings() -> void:
	# "U = — В" gej bichihed huuhed "U hasah B" gej unshij bsan -> energiin ugeer
	var fixes := {"T = 24.0 °C\nt = 0 с": "Температур\nхэмжээгүй байна", "U  = 4.5 В": "Хүчдэл (U)\nхэмжээгүй", "I  = 0.30 А": "Гүйдэл (I)\nхэмжээгүй"}
	for l in scene.find_children("*", "Label3D", true, false):
		if fixes.has(l.text):
			l.text = fixes[l.text]
		# hanan deerh sambariin bichig araas ni harahad toliin tusgal shig urvuu haragdaj bsan
		if l.billboard == BaseMaterial3D.BILLBOARD_DISABLED:
			l.double_sided = false
			# demo review: tsagaan bichig tsaivar tsonh/hanan deer unshigdahgvi bsan -> baraan hvree
			if l.outline_size < 8:
				l.outline_size = 10
				l.outline_modulate = Color(0.04, 0.09, 0.18, 0.95)
		# hoyor helter sambar: angli mor hasna (busad bvh ug mongol)
		if l.text.contains("\nScience District"):
			l.text = l.text.replace("\nScience District", "")


# ---------- udirdlaga ----------

func _build_controls() -> void:
	joy = VJoystick.new()
	joy.anchor_top = 1.0
	joy.anchor_bottom = 1.0
	joy.offset_left = 108
	joy.offset_top = -236
	add_child(joy)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 1.0
	right.anchor_bottom = 1.0
	right.offset_left = -300
	right.offset_top = -300
	right.offset_right = -22
	right.offset_bottom = -20
	right.alignment = BoxContainer.ALIGNMENT_END
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(right)

	act_btn = UIB.button("", "Primary", "gi/magnifying-glass")
	act_btn.name = "ActBtn"
	act_btn.custom_minimum_size = Vector2(250, 64)
	act_btn.visible = false
	act_btn.pressed.connect(do_interact)
	right.add_child(act_btn)
	_right_col = right
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(row)
	cam_btn = _icon_btn("lucide/camera", "Камер: 3-р этгээд (C)")
	cam_btn.pressed.connect(func(): player.cycle_camera())
	row.add_child(cam_btn)
	var jump := _icon_btn("lucide/arrow-up", "Үсрэх (Space)")
	jump.button_down.connect(func(): player.ext_jump = true)
	row.add_child(jump)
	player.camera_mode_changed.connect(_on_cam_mode)

	# 1st person / mor: tov tseg (yu ruu harj baigaag haruulna)
	_cross = Control.new()
	_cross.set_anchors_preset(Control.PRESET_CENTER)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.visible = false
	_cross.draw.connect(func():
		_cross.draw_circle(Vector2.ZERO, 7, Color(1, 1, 1, 0.9))
		_cross.draw_arc(Vector2.ZERO, 7, 0, TAU, 20, Color(0.1, 0.2, 0.4), 2.0))
	add_child(_cross)


func _icon_btn(ic: String, tip: String) -> Button:
	var g := Button.new()
	g.theme_type_variation = "Ghost"
	g.custom_minimum_size = Vector2(64, 64)
	g.tooltip_text = tip
	var i := UIB.icon(ic, 26, UIStyle.IVORY)
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	i.position -= Vector2(13, 13)
	g.add_child(i)
	UIB.press_anim(g)
	return g


func _on_cam_mode(m: int) -> void:
	cam_btn.tooltip_text = ["Камер: 3-р этгээд", "Камер: мөрөн дээрээс", "Камер: 1-р этгээд"][m] + " (C)"
	_cross.visible = m != 0
	# 1st person = tuurshiltiin horim: HUD-iig tsooruulj delgetsiig cholooloh
	_nav_col.visible = m != 2
	_chip.visible = m != 2
	# rail-iig 1-r etgeedt ch haruulna (alga bolood bsan gej sanal irsen)


## Mod heterhii olon gesen sanal: 10-aas 4-iig n hasna (collision-toi n hamt, nuuval vl haragdah hana bolno).
## Togtmol songolt (ner-iin hash) -> vrgeljid ijil mod vldene.
func _thin_trees() -> void:
	for t in scene.find_children("*tree*", "Node3D", true, false):
		if t.get_parent() == null or not (t.get_parent().name in ["Nature", "Trees", "Forest"]):
			continue
		if abs(hash(str(t.name) + str(t.position))) % 10 < 4:
			t.queue_free()


## Tsahilgaanii labiin shiree bvr deer tom shireenii chiiden (dekor) bsan,
## hvvhdiin hiisen helhee, chiidenguudiig halhalj "tuvug" haragduulj bsan -> hasna.
## (Scene failiig oorchlohgvi, ajillah vyed l hasna.)
func _clear_bench_lamps() -> void:
	var lab := scene.find_child("ElectricalEngineeringLab", true, false)
	if lab == null:
		return
	for n in lab.find_children("lamp_table*", "Node3D", true, false):
		n.queue_free()


## Zam zaagch tembdeg ("→ Цахилгааны лаб") billboard tul sum ni urgelj baruun zaadag bsan.
## Kameriin haragdlaas hamaaruulj sumiig 8 chiglelees songono.
var _signs: Array = []   # [Label3D, Node3D zorilgo, ner]
var _sign_tick := 0
var _hand_chip: PanelContainer
var _hand_label: Label


## "Gart yu barisan ni haragdahgvi" -> dood dund "Гарт: Чийдэн 10 Ом" shoshgo + tavih zaavar
func _update_hand_chip() -> void:
	var c: Node = player.carried
	if _hand_chip == null:
		_hand_chip = UIB.panel("GlassThin")
		_hand_chip.name = "HandChip"
		_hand_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var h := UIB.hbox(10)
		h.add_child(UIB.icon("gi/knapsack", 26, UIStyle.GOLD))
		_hand_label = UIB.label("", "Title")
		h.add_child(_hand_label)
		_hand_chip.add_child(h)
		UIB.place(self, _hand_chip, Control.PRESET_CENTER_BOTTOM, Vector2(0, -110))
	_hand_chip.visible = c != null
	if c:
		# node-iin ner (ExperimentBall g.m.) huuhedd haragdahgvi
		_hand_label.text = "Гарт: %s · %s" % [str(c.get_meta("label", "эд зүйл")), str(c.get_meta("hint", "үүр рүү очоод E-ээр тавина"))]
const ARROWS := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]


func _find_signs() -> void:
	var targets := {
		"Дулааны төв": scene.find_child("ThermalScienceCenter", true, false),
		"Цахилгааны лаб": scene.find_child("ElectricalEngineeringLab", true, false),
		"Хөдөлгөөн & Хурд": scene.find_child("MotionSpeedPark", true, false),
		"Академи": scene.find_child("MagicAcademyIsle", true, false),
	}
	for l in scene.find_children("*", "Label3D", true, false):
		var txt := str((l as Label3D).text)
		if txt.begins_with("→ "):
			var nm := txt.substr(2)
			if targets.get(nm) != null:
				_signs.append([l, targets[nm], nm])


func _update_signs() -> void:
	if _signs.is_empty() or player == null:
		return
	var cam: Camera3D = player.camera
	var right: Vector3 = cam.global_transform.basis.x
	var fwd: Vector3 = -cam.global_transform.basis.z
	fwd.y = 0
	right.y = 0
	for sg in _signs:
		var lbl: Label3D = sg[0]
		var tgt: Node3D = sg[1]
		if not is_instance_valid(lbl) or not is_instance_valid(tgt):
			continue
		var d: Vector3 = tgt.global_position - lbl.global_position
		var a := atan2(d.dot(right.normalized()), d.dot(fwd.normalized()))
		var idx := int(round(a / (PI / 4.0))) % 8
		lbl.text = ARROWS[(idx + 8) % 8] + " " + str(sg[2])


## Songoson dvr (Mage = vndsen) + goyol ongo. Logic (hodolgoon, animatsi) hevereeree.
func _apply_character() -> void:
	var id := GameState.active_char()
	if id != "Mage" and player.has_method("set_character"):
		player.set_character(id)
	CharPreview.apply_tints(player.model, CharPreview.tint_of(GameState.equipped("hat")), CharPreview.tint_of(GameState.equipped("cape")))


## Zuun rail main-d (bvh delgetsend neg). End: deed dund jijig "daraagiin erel".
func _build_nav() -> void:
	_nav_col = Control.new()   # huuchin nav (rail ruu shiljsen) - hooson
	add_child(_nav_col)
	var chip := UIB.panel("GlassThin")
	chip.name = "Objective"
	var sb := (chip.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 18
	chip.add_theme_stylebox_override("panel", sb)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIB.place(self, chip, Control.PRESET_CENTER_TOP, Vector2(0, 84))
	_chip = chip
	var h := UIB.hbox(10)
	chip.add_child(h)
	_obj_arrow = Control.new()
	_obj_arrow.custom_minimum_size = Vector2(32, 32)
	_obj_arrow.draw.connect(func():
		var c := _obj_arrow.size / 2
		var pts := PackedVector2Array([c + Vector2(0, -13), c + Vector2(9, 10), c + Vector2(0, 5), c + Vector2(-9, 10)])
		_obj_arrow.draw_colored_polygon(pts, UIStyle.GOLD))
	_obj_arrow.pivot_offset = Vector2(16, 16)
	_obj_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_obj_arrow)
	var v := UIB.vbox(-2)
	v.add_child(UIB.label("ДАРААГИЙН ЭРЭЛ", "Overline"))
	_obj_label = UIB.label("", "Title")
	v.add_child(_obj_label)
	h.add_child(v)
	_obj_dist = UIB.label("", "Caption")
	_obj_dist.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_obj_dist)
	# demo review: ehnii station 98 m zaitai, alhaj hvrehed hetsvv -> neg tovchoor shuud ochno
	_go_btn = UIB.button("Очих", "Primary", "lucide/chevron-right")
	_go_btn.name = "GoObjective"
	_go_btn.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_go_btn.custom_minimum_size = Vector2(0, 44)
	_go_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_go_btn.tooltip_text = "Зорилго руу шууд очих"
	_go_btn.pressed.connect(go_objective)
	h.add_child(_go_btn)


func _build_card() -> void:
	# v2: baruun talyn journal tsaas (asuult, hemjilt, hint) - aguulga UI tuslahaar (tsaasan ongo)
	card = PanelContainer.new()
	card.name = "Card"
	card.add_theme_stylebox_override("panel", UIStyle.paper(UIStyle.R))
	card.visible = false
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(460, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	card_box = UI.vbox(10)
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(card_box)
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	card.offset_left = -500
	card.offset_right = -20
	card.offset_top = 84
	card.offset_bottom = -110


## ---------- v3 QUEST KARTA (bvh 3D station, 2026-12-25) ----------
## Omno ni tsaasan deer zovhon tekst (4 alham, "A vvr, M vvr...") bsan -> huuhed ali alham deer yavaagaa medehgvi.
## Odoo: bvsiin ongot tolgoi + alham bvr AVTOMAT ✔ + odoogiin alham tod + hemjilt tom + nomiin sanchiin zuvluguu.
const AREA_COL := {
	"Motion & Speed Park": Color("#e08a2e"), "Thermal Science Center": Color("#e0553a"),
	"Electrical Lab": Color("#3a86e0"), "Pythagoras Bridge": Color("#9b7be0"), "Geometry Dimension": Color("#9b7be0"),
}


func quest_card(id: String, done: Array = [], measure := "", tip := "") -> VBoxContainer:
	var b := card_clear()
	var info := StationInfo.get_info(id)
	var area := str(info.get("area", ""))
	var amn: Array = WorldMapV2.AREA.get(area, [area, "gi/compass"])
	var col: Color = AREA_COL.get(area, Color("#3fb68b"))
	var steps: Array = info.get("steps", [])
	var n_done := 0
	for d in done:
		if d:
			n_done += 1
	# tolgoi: baraan, bvsiin ongotei zuun hvree
	var hp := PanelContainer.new()
	var hs := UI.box_style(Color("#14263a"), 22, col, 0)
	hs.border_width_left = 7
	hs.set_content_margin_all(14)
	hp.add_theme_stylebox_override("panel", hs)
	var hh := UI.hbox(12)
	hp.add_child(hh)
	var circ := PanelContainer.new()
	var cs := UI.box_style(Color(col, 0.25), 99, col, 2)
	cs.set_corner_radius_all(999)
	cs.set_content_margin_all(7)
	circ.add_theme_stylebox_override("panel", cs)
	circ.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	circ.add_child(UIB.icon(str(amn[1]), 30, col.lightened(0.35)))
	hh.add_child(circ)
	var tv := UI.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(UI.label("%s · СТАНЦ %d" % [str(amn[0]).to_upper(), int(info.get("number", 0))], 16, col.lightened(0.4), 900))
	tv.add_child(UI.label(str(info.get("title", "")), 28, Color.WHITE, 900))
	hh.add_child(tv)
	if not steps.is_empty():
		var pill := UI.label("%d/%d" % [mini(n_done, steps.size()), steps.size()], 22, Color("#14263a"), 900, false)
		var pp := PanelContainer.new()
		var ps := UI.box_style(col.lightened(0.25) if n_done < steps.size() else Color("#6fe39b"), 99)
		ps.set_content_margin_all(6)
		ps.content_margin_left = 12
		ps.content_margin_right = 12
		pp.add_theme_stylebox_override("panel", ps)
		pp.add_child(pill)
		pp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hh.add_child(pp)
	b.add_child(hp)
	if info.has("hook"):
		b.add_child(UI.label(str(info["hook"]), 22, UI.INK, 800))
	# alhamuud: ✔ hiisen (bvdeg), ▶ odoogiin (shar dewsgertei, tod), ○ daraagiin
	var cur := -1
	for i in steps.size():
		if not (i < done.size() and done[i]):
			cur = i
			break
	for i in steps.size():
		var is_done: bool = i < done.size() and done[i]
		var row := PanelContainer.new()
		var rs := UI.box_style(Color("#fff3cf") if i == cur else Color(0, 0, 0, 0), 14, Color("#e9b949") if i == cur else Color(0, 0, 0, 0), 2 if i == cur else 0)
		rs.set_content_margin_all(8)
		row.add_theme_stylebox_override("panel", rs)
		var rh := UI.hbox(10)
		row.add_child(rh)
		var ic := UIB.icon("lucide/check" if is_done else ("lucide/chevron-right" if i == cur else "lucide/minus"), 24,
			Color("#2f9d6f") if is_done else (Color("#c58a00") if i == cur else Color("#9aa3ad")))
		ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		rh.add_child(ic)
		var lb := UI.label(str(steps[i]), 21, UI.QUIET if is_done else UI.INK, 900 if i == cur else 700)
		lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rh.add_child(lb)
		b.add_child(row)
	if measure != "":
		var mp := PanelContainer.new()
		var ms := UI.box_style(Color("#e3f0fb"), 16, Color("#5aa9e6"), 2)
		ms.set_content_margin_all(12)
		mp.add_theme_stylebox_override("panel", ms)
		var mh := UI.hbox(10)
		mp.add_child(mh)
		mh.add_child(UIB.icon("gi/pencil-ruler", 28, Color("#2b6cb0")))
		var ml := UI.label(measure, 25, Color("#1d3f66"), 900)
		ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mh.add_child(ml)
		b.add_child(mp)
	if tip != "":
		b.add_child(sanch_bubble(tip))
	return b


## Nomiin sanchiin jijig "yaria" (zuvluguu): huuhded daraagiin alhamyg engiin vgeer helne
func sanch_bubble(text: String, tone := "info") -> Control:
	var cols := {"info": Color("#3fb68b"), "warn": Color("#e9b949"), "ok": Color("#2f9d6f")}
	var col: Color = cols.get(tone, cols["info"])
	var p := PanelContainer.new()
	var st := UI.box_style(Color("#f1faf4") if tone != "warn" else Color("#fff6dc"), 18, col, 2)
	st.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", st)
	var h := UI.hbox(10)
	p.add_child(h)
	var face := PanelContainer.new()
	var fs := UI.box_style(Color("#2f6b45"), 99, Color("#8fd6a8"), 2)
	fs.set_corner_radius_all(999)
	fs.set_content_margin_all(5)
	face.add_theme_stylebox_override("panel", fs)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face.add_child(UIB.icon("gi/cowled", 24, Color("#e9f7ee")))
	h.add_child(face)
	var l := UI.label(text, 21, UI.INK, 800)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return p


## Asuult kartiin dood tald nuugdaad bsan -> garch irehed door ni gvilgene
func card_scroll_bottom(target: Control = null) -> void:
	var sc := card.get_child(0) as ScrollContainer
	await get_tree().process_frame
	await get_tree().process_frame
	if sc == null:
		return
	if target and is_instance_valid(target):
		sc.scroll_vertical = int(maxf(target.position.y - 8.0, 0.0))   # asuultyn tolgoi deed tald
	else:
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


## Kartiig tseverleed shine aguulga oruulah (tuurshiltuud ashiglana)
func card_clear() -> VBoxContainer:
	set_meta("card_owner", null)   # circuit_bench ooroo dahin tavina
	for ch in card_box.get_children():
		ch.queue_free()
	if not card.visible:
		AudioManager.play("open", -12.0)
	card.visible = true
	return card_box


func card_close() -> void:
	card.visible = false
	player.controls_locked = false
	AudioManager.play("close", -12.0)


func toast(msg: String, sec := 2.6) -> void:
	if main:
		main.toast(msg, sec)


## Station-ii yerunhii karta (dugaar, zorilgo, alham)
func open_station(id: String) -> void:
	if math_isle and id == "math_bridge":
		math_isle.open_bridge()
		return
	if math_isle and id == "geo_cube":
		math_isle.open_cube()
		return
	var info := StationInfo.get_info(id)
	var done := GameState.done_stations.has(id)
	var b := quest_card(id, [done, done, done, done].slice(0, info.get("steps", []).size()), "",
		"Зорилго: " + str(info.get("objective", "")))
	if info.get("status", "") != "ready":
		_soon_box(b, info)
	var close := UI.ghost("Хаах", 26)
	close.pressed.connect(card_close)
	b.add_child(close)


## Belen bish station: huuhdiig hooson orhihgui, ijil sedviin dasgal ruu chigluulne
func _soon_box(b: VBoxContainer, info: Dictionary) -> void:
	b.add_child(UI.label("Энэ станцын том 3D туршилт бэлтгэгдэж байна. Харин лаб дасгалыг нь одоо хийж болно!", 24, Color("#8a5a00"), 800))
	var pr: Dictionary = info.get("practice", {})
	if pr.is_empty():
		return
	var subj := str(pr["subject"])
	var c := int(pr["c"])
	var r := int(pr["r"])
	var rm := ContentLoader.get_room(subj, c, r)
	var ttl := "%d.%d %s" % [c, r, rm.get("title", "")]
	if GameState.room_unlocked(subj, c, r):
		b.add_child(UI.label("Одоохондоо ижил сэдвийн дасгалыг хийгээрэй:", 22, UI.INK, 700))
		var go := UI.primary("Дасгал хийх: " + ttl)
		go.pressed.connect(func():
			card_close()
			if main:
				main.show_screen("room", {"subject": subj, "c": c, "r": r}))
		b.add_child(go)
	else:
		b.add_child(UI.label("Ижил сэдвийн дасгал «%s» өмнөх бүлгээ дуусгавал нээгдэнэ." % ttl, 22, UI.INK, 700))


## Hicheeluud -> journal delgets
func open_lessons() -> void:
	if main:
		main.show_screen("journal", {"subject": GameState.last_subject})


# ---------- zorilgo, gazriin zurag ----------

## Daraagiin hiigeegvi "ready" station -> zorilgo
func update_objective() -> void:
	var best := {}
	var stations := StationInfo.all()
	var ids := stations.keys()
	ids.sort_custom(func(a, b): return int(stations[a].get("number", 99)) < int(stations[b].get("number", 99)))
	for id in ids:
		var info: Dictionary = stations[id]
		if info.get("status", "") != "ready" or GameState.done_stations.has(id):
			continue
		var nodes := scene.find_children("Station_" + id, "", true, false)
		if nodes.is_empty():
			continue
		best = {"id": id, "title": "Станц %d · %s" % [info["number"], info["title"]], "pos": nodes[0].global_position}
		break
	if args.has("goto"):
		var nodes := scene.find_children("Station_" + str(args["goto"]), "", true, false)
		if not nodes.is_empty():
			var info := StationInfo.get_info(args["goto"])
			best = {"id": args["goto"], "title": "Станц %d · %s" % [info.get("number", 0), info.get("title", "")], "pos": nodes[0].global_position}
			args["goto_title"] = best["title"]
		args.erase("goto")
	set_objective(best)


func set_objective(o: Dictionary) -> void:
	objective = o
	if _beacon:
		_beacon.visible = not o.is_empty()
		if not o.is_empty():
			_beacon.global_position = o["pos"]


func _make_beacon() -> Node3D:
	# altan gereliin bagana: zorilgo hol baisan ch haragdana (A-iin "altan pin" sanaa)
	var b := Node3D.new()
	b.name = "ObjectiveBeacon"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.35
	cyl.bottom_radius = 0.6
	cyl.height = 26.0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.82, 0.25, 0.28)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = m
	mi.position.y = 13.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(mi)
	return b


func open_map() -> void:
	if map == null:
		map = WorldMapV2.new()
		map.screen = self
		add_child(map)
	map.open()
	AudioManager.play("open", -10.0)


## Gazriin zurgaas: shuud ochih (fade + teleport)
func travel_to(pos: Vector3, look := Vector3.INF) -> void:
	AudioManager.play("teleport", -8.0)
	var fade := ColorRect.new()
	fade.color = Color(1, 1, 1, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.25)
	tw.tween_callback(func(): _put_at(pos + Vector3(0, 0.5, 0), look))
	tw.tween_property(fade, "color:a", 0.0, 0.35)
	tw.tween_callback(fade.queue_free)


## Station ruu shuud ochih (gazriin zurag, deed talyn "Очих" tovch)
func travel_to_station(st: Node3D) -> void:
	travel_to(safe_spot(st) - Vector3(0, 0.5, 0), st.global_position)


## Deed talyn "Дараагийн эрэл" -> "Очих": odoogiin zorilgo ruu shuud
func go_objective() -> void:
	if objective.is_empty():
		return
	var nodes := scene.find_children("Station_" + str(objective.get("id", "")), "", true, false)
	if nodes.is_empty():
		travel_to(objective["pos"])
	else:
		travel_to_station(nodes[0])


func zone_name(p: Vector3) -> String:
	if math_isle and math_isle.contains(p):
		return "Математикийн арал"
	if academy and academy.in_area(p):
		var w: String = academy.museum.where(p) if academy.museum else ""
		return "Академи · Музей" if w == "museum" else ("Академи · Номын сан" if w == "library" else "Академи")
	var best := "Академийн арал"
	var bd := 1e9
	for pl in PLACES:
		var d := Vector2(p.x - pl[1].x, p.z - pl[1].z).length()
		if d < pl[2] and d < bd:
			bd = d
			best = pl[0]
	if best == "Академийн арал" and p.z < -30:
		best = "Шинжлэх ухааны дүүрэг"
	return best


# ---------- InteractionManager + HUD shinechleh ----------

func _process(_delta: float) -> void:
	player.ext_move = joy.value if joy and not player.controls_locked else Vector2.ZERO
	if bench_mode:
		return
	# butsaj irehed end garna (gazar deer baigaa uyiin bairlal)
	if player.is_on_floor():
		last_pos = player.global_position + Vector3(0, 0.3, 0)
		last_yaw = rad_to_deg(player.cam_pivot.rotation.y)
	if academy:
		academy.sync(player.global_position)
	_pick_interactable()
	_sign_tick += 1
	if _sign_tick % 6 == 0:
		_update_signs()
	_update_hand_chip()
	# bus nutag (top bar)
	var z := zone_name(player.global_position)
	if z != _zone:
		_zone = z
		_zone_hint(z)
		if main:
			main.set_top("EduIsland", z, Callable())
	# zorilgo: zai + chiglel (kameriin hargaltai haritsangui)
	if objective.is_empty():
		_obj_label.text = "Бүх бэлэн станцыг дуусгалаа!"
		_obj_dist.text = "Тэмдэглэлээс үргэлжлүүл"
		_obj_arrow.visible = false
		_go_btn.visible = false
	else:
		var d: Vector3 = objective["pos"] - player.global_position
		_obj_label.text = objective["title"]
		_obj_dist.text = "%d м" % int(Vector2(d.x, d.z).length())
		_obj_arrow.visible = true
		_go_btn.visible = Vector2(d.x, d.z).length() > 6.0
		var cam_fwd: Vector3 = -player.camera.global_transform.basis.z
		var a := atan2(d.x, d.z) - atan2(cam_fwd.x, cam_fwd.z)
		# sum deesh = kameriin omno. Baruun tald baival tsagiin zvvnii daguu ergene (huuchin +PI ni esreg zaaj bsan)
		_obj_arrow.rotation = -a
		_obj_arrow.queue_redraw()
		if Vector2(d.x, d.z).length() < 4.0 and _beacon.visible:
			_beacon.visible = false


## Belen bish lab-d orohod huuhed "end yu hiih ve" gej gaihahgvi baih (demo review)
var _hinted := {}


func _zone_hint(z: String) -> void:
	if z != "Дулааны төв" or _hinted.has(z):
		return
	_hinted[z] = true
	for id in ["thermal_heating", "thermal_cooling"]:
		if StationInfo.get_info(id).get("status", "") != "ready":
			toast("Дулааны төв: ус халаах, хөргөх лаб дасгал энд байна. Станц дээр очоод «Дасгал хийх» дар.", 4.5)
			return


func _pick_interactable() -> void:
	var best: Interactable = null
	var best_score := 1e9
	var aim: bool = player.cam_mode != 0
	var cam: Camera3D = player.camera
	var fwd: Vector3 = -cam.global_transform.basis.z
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.has_method("can_interact") or not n.can_interact(player):
			continue
		var it: Interactable = n
		var score: float = it.global_position.distance_to(player.global_position) - float(n.get("pick_priority")) * 3.0
		if aim:
			# 1st person / mor: kameriin harj baigaa yum songogdono (oir baigaa olon yumnaas)
			var to := (it.global_position - cam.global_position).normalized()
			score = rad_to_deg(fwd.angle_to(to)) - float(n.get("pick_priority")) * 10.0
		if score < best_score:
			best_score = score
			best = it
	current = best
	if best:
		act_btn.text = best.prompt_text(player) + "  · E"
		act_btn.visible = true
	else:
		act_btn.visible = false


func do_interact() -> void:
	if current and current.can_interact(player):
		current.interact(player)


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("interact"):
		do_interact()
		get_viewport().set_input_as_handled()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_M:
			open_map()
		elif ev.physical_keycode == KEY_L:
			open_lessons()


## Delgets chirgeh = kamer ergvvleh (huruu ba hulganii zuun tovch)
func _on_view_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_drag_idx = ev.index if ev.pressed else -1
	elif ev is InputEventScreenDrag and ev.index == _drag_idx:
		player.look(ev.relative * 0.006)
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		player.look(ev.relative * 0.005)
