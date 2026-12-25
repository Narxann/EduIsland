class_name MotionExperiment
extends Node3D
## Motion & Speed Park - JINHENE tuurshilt (Station 1, 2).
## B-iin MotionSpeedPark scene-iig oorchlohgui: ajillah uyd ene node-iig park dotor nemne.
##   1. Bombogiig tavtsan deerees avna (E)          -> PickUp animation, baruun gart
##   2. Naluugiin shataar ogsoj, oroid tavina (E)    -> Interact animation
##   3. Barianii haalgaar zaig songono: 4 / 8 / 12 m
##   4. Sullana (E) -> RigidBody bodit fizikeer onhorno (Godot physics)
##   5. 0 m ba s m deerh medregch (photogate) hugatsaag hemjine - bombogiin bairlalaas interpolate
##   6. Hvsnegt + asuult: v = s / t (songoltuud hemjsen utgaas bodogdono, huuramch utga BAIHGUI)
## Station 2: ijil zaid 2+ naluu hemjsen bol "ali naluu deer hurdan be" asuult.

const LANES := [
	{"z": -6.0, "h": 1.0, "col": Color("#e8645a"), "name": "Улаан налуу"},
	{"z": 0.0, "h": 1.6, "col": Color("#4a8fe7"), "name": "Цэнхэр налуу"},
	{"z": 6.0, "h": 2.4, "col": Color("#f2c14e"), "name": "Шар налуу"},
]
const X_TOP := -10.0       # naluugiin oroi
const X_BOTTOM := -6.0     # naluugiin ul = 0 m (ehleh medregch)
const TRACK_TOP := 0.05
const BALL_R := 0.2
const DISTANCES := [4.0, 8.0, 12.0]
const BALL_LAYER := 4      # bombog
const RAMP_LAYER := 2      # bombogiin zam (toglogch mordohgvi)

enum S { STAND, CARRIED, PLACED, ROLLING, STOPPED }

var park: Node3D
var screen: Node
var ball: RigidBody3D
var ball_state := S.STAND
var ball_lane := -1
var stand_pos := Vector3(-14.5, 0.95, 1.8)
var finish_s := [12.0, 12.0, 12.0]
var results: Array = []          # [{lane, h, angle, s, t, v_answered}]
var pending := -1                # hariult hvleej bui results index
var session: ExperimentSession

var _gates: Array = []           # lane bvriin barianii haalga (Node3D)
var _lane_labels: Array = []
var _score_label: Label3D
var _phys_t := 0.0
var _prev_x := 0.0
var _t0 := -1.0
var _still_t := 0.0
var _roll_t := 0.0


static func attach(world: Node, scr: Node) -> MotionExperiment:
	var parks := world.find_children("MotionSpeedPark", "", true, false)
	if parks.is_empty():
		return null
	var e := MotionExperiment.new()
	e.name = "MotionExperiment"
	e.park = parks[0]
	e.screen = scr
	parks[0].add_child(e)
	return e


func _ready() -> void:
	session = ExperimentSession.new(screen, "physics", 1, 1, "Физик VIII (2019), 2.1. Жигд хөдөлгөөн")
	_hide_static_balls()
	_recolor_lanes()
	for i in LANES.size():
		_build_lane(i)
	_build_ball()
	_hook_scoreboard()
	_hook_stations()


# ---------- park-iin byutets ----------

func _hide_static_balls() -> void:
	# B-iin hodolgoongvi bombog (mesh) - jinhene bombogoor solino
	for n in park.find_children("Ball", "MeshInstance3D", true, false):
		n.visible = false


## B-iin tsaivar tsagaan naluu, tavtsan, shatiig lane bvriin ongoor budna (B-iin failiig oorchlohgui)
func _recolor_lanes() -> void:
	var lanes := park.find_children("Lane*", "Node3D", true, false)
	for ln in lanes:
		var idx := -1
		for i in LANES.size():
			if absf((ln as Node3D).position.z - LANES[i]["z"]) < 0.1:
				idx = i
		if idx < 0:
			continue
		var col: Color = LANES[idx]["col"]
		for mi in ln.find_children("*", "MeshInstance3D", true, false):
			var top: Node = mi.get_parent()
			while top != null and top.get_parent() != ln:
				top = top.get_parent()
			if top == null:
				continue
			if top.name.begins_with("Primitive_Cube") or top.name.begins_with("Primitive_Stairs"):
				mi.material_override = _mat(col.lerp(Color.WHITE, 0.2))
			elif top.name.begins_with("Primitive_Slope"):
				mi.material_override = _mat(col.darkened(0.1))
		# B-iin "2.4 м налуу" shoshgiig nuuna - shine shoshgo (h, untsug) iluu delgerengui
		for l in ln.find_children("*", "Label3D", true, false):
			if (l as Label3D).text.contains("налуу"):
				l.visible = false


func _angle(h: float) -> float:
	return rad_to_deg(atan2(h, X_BOTTOM - X_TOP))


func _slope_y(h: float, x: float) -> float:
	return TRACK_TOP + (h - TRACK_TOP) * (X_BOTTOM - x) / (X_BOTTOM - X_TOP)


func _build_lane(i: int) -> void:
	var L: Dictionary = LANES[i]
	var z: float = L["z"]
	var h: float = L["h"]
	var lane := Node3D.new()
	lane.name = "ExpLane%d" % (i + 1)
	lane.position = Vector3(0, 0, z)
	add_child(lane)
	# --- bombogiin fizik zam (layer 2): naluu + tavtsan + zam + hashlaga + togtoogch ---
	var body := StaticBody3D.new()
	body.collision_layer = RAMP_LAYER
	body.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 1.0
	pm.bounce = 0.0
	body.physics_material_override = pm
	lane.add_child(body)
	var w := 0.6
	_shape(body, ConvexPolygonShape3D.new(), [Vector3(X_TOP, h, -w), Vector3(X_TOP, h, w), Vector3(X_BOTTOM, TRACK_TOP, -w), Vector3(X_BOTTOM, TRACK_TOP, w),
		Vector3(X_TOP, 0, -w), Vector3(X_TOP, 0, w), Vector3(X_BOTTOM, 0, -w), Vector3(X_BOTTOM, 0, w)])
	_box(body, Vector3(2.0, 0.3, 1.2), Vector3(-11.0, h - 0.15, 0))
	_box(body, Vector3(14.5, 0.3, 1.2), Vector3(1.25, TRACK_TOP - 0.15, 0))
	for sz in [-1.0, 1.0]:
		_box(body, Vector3(14.5, 0.4, 0.06), Vector3(1.25, TRACK_TOP + 0.2, sz * 0.63))
		var rail := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		var len := Vector2(X_BOTTOM - X_TOP, h - TRACK_TOP).length()
		rb.size = Vector3(len, 0.4, 0.06)
		rail.shape = rb
		rail.position = Vector3((X_TOP + X_BOTTOM) / 2, (h + TRACK_TOP) / 2 + 0.2, sz * 0.63)
		rail.rotation.z = -atan2(h - TRACK_TOP, X_BOTTOM - X_TOP)
		body.add_child(rail)
	_box(body, Vector3(0.3, 0.6, 1.2), Vector3(8.6, 0.3, 0))
	# --- haragdah baidal: ongot naluu, tsagaan hashlaga, untsug, ondor ---
	var col: Color = L["col"]
	var slen := Vector2(X_BOTTOM - X_TOP, h - TRACK_TOP).length()
	var ang := atan2(h - TRACK_TOP, X_BOTTOM - X_TOP)
	var strip := _mesh(lane, BoxMesh.new(), _mat(col), Vector3((X_TOP + X_BOTTOM) / 2, (h + TRACK_TOP) / 2 + 0.03, 0))
	(strip.mesh as BoxMesh).size = Vector3(slen, 0.05, 0.5)
	strip.rotation.z = -ang
	for sz in [-1.0, 1.0]:
		var r := _mesh(lane, BoxMesh.new(), _mat(Color("#f4f8ff")), Vector3((X_TOP + X_BOTTOM) / 2, (h + TRACK_TOP) / 2 + 0.16, sz * 0.66))
		(r.mesh as BoxMesh).size = Vector3(slen, 0.12, 0.08)
		r.rotation.z = -ang
	# ondor hemjeh bagana + untsug
	var pole := _mesh(lane, BoxMesh.new(), _mat(Color("#2f6fde")), Vector3(X_TOP, h / 2, -0.95))
	(pole.mesh as BoxMesh).size = Vector3(0.08, h, 0.08)
	# review: "Налуу 1 · h = 1.0 м · 14°" gesen bichig huuhdiig toogoor dvvrgej bsan.
	# ongoor ni nerlej, ondor/ontsgiig kart deer l haruulna
	_label(lane, LANES[i]["name"], Vector3(-11.0, h + 1.6, 0), 40, col.darkened(0.45))
	# ehleh medregch (0 m)
	_gate(lane, X_BOTTOM, Color("#2fd0ff"), "Эхлэл")
	# barianii haalga (zai songoh) - Interactable
	var g := _gate(lane, X_BOTTOM + finish_s[i], Color("#ffffff"), "")
	_gates.append(g)
	var gi := FinishGateInteract.new()
	gi.ex = self
	gi.lane = i
	gi.position = Vector3(0, 0, 1.25)
	var gcs := CollisionShape3D.new()
	var gsp := SphereShape3D.new()
	gsp.radius = 1.6
	gcs.shape = gsp
	gcs.position.y = 1.0
	gi.add_child(gcs)
	g.add_child(gi)
	var ll := _label(g, "Барианы шугам · %d м" % int(finish_s[i]), Vector3(0, 2.1, 0), 40, Color("#1d2733"))
	_lane_labels.append(ll)
	# naluugiin oroi: bombog tavih / sullah
	# demo review: shataar ogsoh hetsvv bsan (kamer shat dotor ordog). Bvs naluugiin oroi-gaas
	# gazar hvrtel sungasan -> naluugiin hajuu gazar zogsood ch "Бөмбөг тавих" garna
	var rp := ReleasePoint.new()
	rp.ex = self
	rp.lane = i
	rp.position = Vector3(-11.0, 0, 0)
	var rcs := CollisionShape3D.new()
	var rbx := BoxShape3D.new()
	rbx.size = Vector3(4.2, h + 2.6, 3.4)
	rcs.shape = rbx
	rcs.position.y = (h + 2.6) / 2.0
	rp.add_child(rcs)
	lane.add_child(rp)


func _gate(parent: Node3D, x: float, col: Color, text: String) -> Node3D:
	var g := Node3D.new()
	g.position = Vector3(x, 0, 0)
	parent.add_child(g)
	for sz in [-1.0, 1.0]:
		var p := _mesh(g, BoxMesh.new(), _mat(Color("#dfe7f2")), Vector3(0, 0.6, sz * 0.82))
		(p.mesh as BoxMesh).size = Vector3(0.12, 1.2, 0.12)
	var beam := _mesh(g, BoxMesh.new(), _glow(col), Vector3(0, 0.25, 0))
	(beam.mesh as BoxMesh).size = Vector3(0.03, 0.03, 1.6)
	var top := _mesh(g, BoxMesh.new(), _mat(Color("#dfe7f2")), Vector3(0, 1.22, 0))
	(top.mesh as BoxMesh).size = Vector3(0.14, 0.1, 1.8)
	if text != "":
		_label(g, text, Vector3(0, 1.6, 0), 34, Color("#1d2733"))
	return g


func _build_ball() -> void:
	# bombog tavih tavtsan (KayKit Prototype Pillar_B)
	var stand: Node3D = load("res://assets/science/kaykit_prototype/Pillar_B.gltf").instantiate()
	stand.scale = Vector3(0.5, 0.22, 0.5)
	stand.position = stand_pos - Vector3(0, 0.95, 0)
	add_child(stand)
	_label(self, "Бөмбөг", stand_pos + Vector3(0, 0.9, 0), 48, Color("#1d2733"))
	ball = RigidBody3D.new()
	ball.name = "ExperimentBall"
	ball.set_meta("label", "Туршилтын бөмбөг")   # gart barihad "ExperimentBall" gej garch bsan
	ball.set_meta("hint", "налуугийн дэргэд очоод E-ээр тавина")
	ball.mass = 0.4
	ball.collision_layer = BALL_LAYER
	ball.collision_mask = RAMP_LAYER
	ball.continuous_cd = true
	# project-iin default damp (0.1) bombogiig udaashruulj fizikiin ur dung buruu bolgono -> 0
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.0
	ball.angular_damp = 0.0
	ball.can_sleep = true
	var pm := PhysicsMaterial.new()
	pm.friction = 1.0
	pm.bounce = 0.0
	ball.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = BALL_R
	cs.shape = sp
	ball.add_child(cs)
	var sm := SphereMesh.new()
	sm.radius = BALL_R
	sm.height = BALL_R * 2
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = _mat(Color("#e8463c"))
	ball.add_child(mi)
	# bombog ooroo Interactable (avah)
	var bi := BallPick.new()
	bi.ex = self
	var bcs := CollisionShape3D.new()
	var bsp := SphereShape3D.new()
	bsp.radius = 1.4
	bcs.shape = bsp
	bi.add_child(bcs)
	ball.add_child(bi)
	add_child(ball)
	ball_to_stand()


func _hook_scoreboard() -> void:
	# B-iin onoonii sambar deerh tогtmol "--.- с" bichgiig jinhene hemjiltiin utgaar solino
	for l in park.find_children("*", "Label3D", true, false):
		if (l as Label3D).text.contains("Хугацаа"):
			_score_label = l
	_update_scoreboard()


func _hook_stations() -> void:
	for st in park.find_children("Station_*", "", true, false):
		if st.station_id in ["motion_speed", "motion_compare"]:
			if st.station_used.is_connected(screen.open_station):
				st.station_used.disconnect(screen.open_station)
			st.station_used.connect(func(id): open_card(id))


# ---------- bombogiin tuluv ----------

func ball_to_stand() -> void:
	if ball.get_parent() != self:
		ball.reparent(self, false)
	ball.freeze = true
	ball.linear_velocity = Vector3.ZERO
	ball.angular_velocity = Vector3.ZERO
	ball.position = stand_pos
	ball.rotation = Vector3.ZERO
	ball_state = S.STAND
	ball_lane = -1


func pick_ball(player: Node) -> void:
	ball.freeze = true
	ball_state = S.CARRIED
	player.carry(ball)


func place_ball(player: Node, lane: int) -> void:
	var h: float = LANES[lane]["h"]
	var x := X_TOP + 0.3
	var ang := atan2(h - TRACK_TOP, X_BOTTOM - X_TOP)
	var n := Vector3(sin(ang), cos(ang), 0)   # naluugiin normal
	var local := Vector3(x, _slope_y(h, x), LANES[lane]["z"]) + n * (BALL_R + 0.01)
	player.drop_to(self, to_global(local))
	ball.freeze = true
	ball_state = S.PLACED
	ball_lane = lane


func release_ball() -> void:
	ball.freeze = false
	ball.sleeping = false
	ball.linear_velocity = Vector3.ZERO
	ball_state = S.ROLLING
	AudioManager.play("ball", -6.0)
	_t0 = -1.0
	_roll_t = 0.0
	_still_t = 0.0
	_prev_x = ball.position.x
	if screen:
		screen.toast("Бөмбөг өнхөрч байна… мэдрэгчүүд хугацааг хэмжинэ.", 2.0)


func cycle_distance(lane: int) -> void:
	var cur: float = finish_s[lane]
	var i := DISTANCES.find(cur)
	finish_s[lane] = DISTANCES[(i + 1) % DISTANCES.size()]
	_gates[lane].position.x = X_BOTTOM + finish_s[lane]
	(_lane_labels[lane] as Label3D).text = "s = %d м" % int(finish_s[lane])


func _physics_process(delta: float) -> void:
	_phys_t += delta
	if ball_state != S.ROLLING:
		return
	_roll_t += delta
	var x := ball.position.x
	# photogate: bairlalaas interpolate hiij yag ogtlolson hugatsaag olno
	if _t0 < 0.0 and _prev_x < X_BOTTOM and x >= X_BOTTOM:
		_t0 = _phys_t - delta + delta * (X_BOTTOM - _prev_x) / maxf(x - _prev_x, 0.0001)
	var xf: float = X_BOTTOM + finish_s[ball_lane]
	if _t0 >= 0.0 and _prev_x < xf and x >= xf:
		var t1: float = _phys_t - delta + delta * (xf - _prev_x) / maxf(x - _prev_x, 0.0001)
		AudioManager.play("beep", -4.0)
		_record(t1 - _t0)
	_prev_x = x
	if ball.linear_velocity.length() < 0.05:
		_still_t += delta
	else:
		_still_t = 0.0
	if _still_t > 0.6 or _roll_t > 12.0:
		ball_state = S.STOPPED
		ball.freeze = true
	if ball.global_position.y < -5.0:
		ball_to_stand()


func _record(t: float) -> void:
	var lane := ball_lane
	var h: float = LANES[lane]["h"]
	var r := {"lane": lane, "h": h, "angle": _angle(h), "s": finish_s[lane], "t": snappedf(t, 0.01), "v": -1.0}
	results.append(r)
	pending = results.size() - 1
	_update_scoreboard()
	if screen:
		screen.toast("Хэмжлээ: %d метрийг %.2f секундэд" % [int(r["s"]), r["t"]], 3.0)
		open_card("motion_speed")


func _update_scoreboard() -> void:
	if _score_label == null:
		return
	if results.is_empty():
		_score_label.text = "Бөмбөгөө налуу дээр тавиад сулла\nХугацаа: хэмжээгүй байна"
	else:
		var r: Dictionary = results[-1]
		_score_label.text = "Сүүлд: %s · %d м · %.2f с\nХурд = зам ÷ хугацаа" % [LANES[r["lane"]]["name"], int(r["s"]), r["t"]]


# ---------- karta (hvsnegt, asuult) ----------

func open_card(id: String) -> void:
	var info := StationInfo.get_info(id)
	# v3 quest karta: alham bvr avtomat ✔ (huuhed ali alham deer baigaagaa harna)
	var got := ball_state != S.STAND or not results.is_empty()
	var placed := ball_state in [S.PLACED, S.ROLLING, S.STOPPED] or not results.is_empty()
	var ran := not results.is_empty()
	var solved := GameState.done_stations.has("motion_speed")
	var flags := [got, placed, placed, ran, solved] if id == "motion_speed" else [ran, results.size() >= 2, results.size() >= 2, GameState.done_stations.has(id)]
	var meas := ""
	if ran:
		var lr: Dictionary = results[-1]
		meas = "Сүүлийн хэмжилт: s = %d м · t = %.2f с" % [int(lr["s"]), lr["t"]]
	var tips := ["Сагснаас бөмбөгөө аваарай.", "Налуугийн дэргэд очоод E дар — бөмбөг оройд нь тавигдана.", "Барианы хаалган дээр дарж зайгаа сонго.", "Одоо «Суллах» дар, хугацааг хаалга өөрөө хэмжинэ!", "Хүснэгтээс s, t-г аваад хурдаа бод."]
	var tip := ""
	if id == "motion_speed":
		for k in flags.size():
			if not flags[k]:
				tip = tips[k]
				break
	var b: VBoxContainer = screen.quest_card(id, flags, meas, tip)
	if id == "motion_speed" and pending >= 0:
		var r: Dictionary = results[pending]
		# review: "№ налуу s t v" hvsnegtiin orond energiin ugtsuur bichne
		b.add_child(UI.label("Чиний хэмжилт: бөмбөг %s дээрээс өнхөрч %d метр замыг %.2f секундэд туулсан." % [LANES[r["lane"]]["name"].to_lower(), int(r["s"]), r["t"]], 23, UI.INK, 800))
		b.add_child(UI.label("Хурд = зам ÷ хугацаа = %d ÷ %.2f" % [int(r["s"]), r["t"]], 23, UI.BLUE2, 900))
		var v := snappedf(r["s"] / r["t"], 0.01)
		var opts := ["%.2f м/с" % v, "%.2f м/с" % snappedf(r["s"] * r["t"], 0.01), "%.2f м/с" % snappedf(r["t"] / r["s"], 0.01)]
		var order := [0, 1, 2]
		order.shuffle()
		var why_src := [null, "Зам ба хугацааг үржүүлчихлээ. Хурд = зам ÷ хугацаа.", "Хугацааг замд хуваачихлаа. Дээр нь зам, доор нь хугацаа байна."]
		var shown := []
		var why := []
		for o in order:
			shown.append(opts[o])
			why.append(why_src[o])
		var hints := ["Дундаж хурд = туулсан зам ÷ зарцуулсан хугацаа.", "Зам нь барианы шугам хүртэлх зай: %d м." % int(r["s"]), "Хугацаа нь самбар дээр: %.2f с." % r["t"], "%d ÷ %.2f-г бодоод үз. 1 секундэд хэдэн метр явсныг олно." % [int(r["s"]), r["t"]]]
		session.ask(b, "physics-w3d-motion-v-%d" % pending, "Бөмбөгний дундаж хурд хэд вэ?", shown, order.find(0), hints,
			"v = %d м ÷ %.2f с ≈ %.2f м/с" % [int(r["s"]), r["t"], v], func(_res):
				results[pending]["v"] = v
				pending = -1
				# A-iin content: fizik 1.1 "Bombogniii hurd" = ene tuurshilt
				GameState.complete_room("physics", 1, 1, 3 if session.wrong == 0 else 2)
				GameState.mark_station_done("motion_speed")
				AudioManager.play("success")
				screen.update_objective()
				_update_scoreboard()
		, why)
	elif id == "motion_compare":
		_compare(b)
	else:
		_table(b)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	var reset := UI.ghost("Бөмбөгийг буцаах", 22)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(func():
		if ball_state == S.CARRIED:
			screen.toast("Бөмбөг чиний гарт байна.")
			return
		ball_to_stand()
		screen.toast("Бөмбөг тавцан дээрээ буцлаа."))
	row.add_child(reset)
	var close := UI.ghost("Хаах", 22)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(screen.card_close)
	row.add_child(close)


func _table(b: VBoxContainer) -> void:
	if results.is_empty():
		b.add_child(UI.label("Хэмжилт хийгдээгүй байна.", 22, UI.QUIET, 700))
		return
	b.add_child(UI.label("Чиний хэмжилтүүд", 22, UI.QUIET, 900, false))
	for i in results.size():
		var r: Dictionary = results[i]
		var v := "хурд бодоогүй" if r["v"] < 0 else "хурд %.2f м/с" % r["v"]
		b.add_child(UI.label("%d. %s (%.0f°): %d м-ийг %.2f с-д → %s" % [i + 1, LANES[r["lane"]]["name"], r["angle"], int(r["s"]), r["t"], v], 22, UI.INK, 800, true))


func _compare(b: VBoxContainer) -> void:
	_table(b)
	# ijil zaid hemjsen, hurd ni bodogdson naluunuud
	var best_by_s := {}
	for r in results:
		if r["v"] < 0:
			continue
		var key := int(r["s"])
		if not best_by_s.has(key):
			best_by_s[key] = {}
		best_by_s[key][r["lane"]] = max(best_by_s[key].get(r["lane"], 0.0), r["v"])
	var use_s := -1
	for k in best_by_s:
		if best_by_s[k].size() >= 2 and (use_s < 0 or best_by_s[k].size() > best_by_s[use_s].size()):
			use_s = k
	if use_s < 0:
		b.add_child(UI.label("Харьцуулахын тулд ИЖИЛ зайд дор хаяж 2 өөр налуу дээр хэмжиж, хурдыг нь тооцоол (Станц 1).", 23, Color("#8a5a00"), 800))
		return
	var lanes: Array = best_by_s[use_s].keys()
	lanes.sort()
	var fastest: int = lanes[0]
	for l in lanes:
		if best_by_s[use_s][l] > best_by_s[use_s][fastest]:
			fastest = l
	var opts := []
	for l in lanes:
		opts.append("%s (%.0f°)" % [LANES[l]["name"], _angle(LANES[l]["h"])])
	var hints := ["Дээрх хэмжилтүүдийн «хурд»-ыг хар.", "Зөвхөн %d м зайд хэмжсэн мөрүүдийг харьцуул." % use_s, "Хамгийн их хурд аль налуу дээр гарсан бэ?", "Өндөр налуу → бөмбөг илүү их хурд авна."]
	session.ask(b, "physics-w3d-motion-compare", "%d м зайд аль налуу дээр дундаж хурд хамгийн их байсан бэ?" % use_s, opts, lanes.find(fastest), hints,
		"Налуу өндөр байх тусам бөмбөг доош ирэхдээ илүү их хурд авдаг (боломжит энерги → кинетик энерги).", func(_r):
			GameState.mark_station_done("motion_compare")
			AudioManager.play("success")
			screen.update_objective())


# ---------- tuslah ----------

func _shape(body: Node, shape: ConvexPolygonShape3D, pts: Array) -> void:
	shape.points = PackedVector3Array(pts)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)


func _box(body: Node, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	body.add_child(cs)


func _mesh(parent: Node, m: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m


func _glow(c: Color) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.5
	return m


func _label(parent: Node, text: String, pos: Vector3, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	# review: tom 3D bichig deed taliin HUD-tai davhtsaj bsan -> jijigruulj, oir/hol uyd alga bolgono
	l.pixel_size = 0.0045
	l.visibility_range_begin = 3.0
	l.visibility_range_begin_margin = 1.0
	l.visibility_range_end = 16.0
	l.visibility_range_end_margin = 4.0
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	l.modulate = col
	l.outline_modulate = Color(1, 1, 1, 0.9)
	l.outline_size = 12
	l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	l.position = pos
	parent.add_child(l)
	return l


# ---------- Interactable-uud ----------

class BallPick extends Interactable:
	var ex: MotionExperiment

	func prompt_text(player: Node) -> String:
		if player.carried != null:
			return ""
		if ex.ball_state in [S.STAND, S.STOPPED]:
			return "Бөмбөг авах"
		return ""

	func interact(player: Node) -> void:
		ex.pick_ball(player)


class ReleasePoint extends Interactable:
	var ex: MotionExperiment
	var lane := 0

	func prompt_text(player: Node) -> String:
		if player.carried == ex.ball and ex.ball_state == S.CARRIED:
			return "Бөмбөг тавих (%s)" % LANES[lane]["name"].to_lower()
		if ex.ball_state == S.PLACED and ex.ball_lane == lane:
			return "Суллах"
		return ""

	func interact(player: Node) -> void:
		if ex.ball_state == S.CARRIED:
			ex.place_ball(player, lane)
		elif ex.ball_state == S.PLACED and ex.ball_lane == lane:
			player.play_action("Interact", 0.4)
			ex.release_ball()


class FinishGateInteract extends Interactable:
	var ex: MotionExperiment
	var lane := 0

	func prompt_text(_player: Node) -> String:
		if ex.ball_state == S.ROLLING:
			return ""
		var cur: float = ex.finish_s[lane]
		var nxt: float = DISTANCES[(DISTANCES.find(cur) + 1) % DISTANCES.size()]
		return "Зай: %d м → %d м" % [int(cur), int(nxt)]

	func interact(player: Node) -> void:
		player.play_action("Interact", 0.4)
		ex.cycle_distance(lane)
