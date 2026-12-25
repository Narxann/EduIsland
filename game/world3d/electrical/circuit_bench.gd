class_name CircuitBench
extends Node3D
## Electrical lab - HELHEE UGSRAH bodit tuurshilt (Station 5-8). A-iin physics_circuit-iin logik + ch3 JSON ogogdol.
## Shiree deer: helhee-nii sambar (4 uur) + ed angiin tavtsan.
##   uur A, M, B = TSUVAA (series), uur V = B-tei ZERELDEE (parallel)
##   ed angi: tejeel (togtmol 4.5 V), untraalga, rezistor, chiideng, huvantsar savaa, ampermetr, voltmetr
## Simulyatsi (Omiin huul): I = U / R_niit. Buruu holbolt TANIGDANA:
##   huvantsar tsuvaa -> helhee zadgai;  voltmetr tsuvaa -> I ~ 0;  ampermetr zereldee -> bogino holbolt
## Ed angiin 3D zagvar: res://assets/lab/models/<kind>.scn (tools/build_lab_models.gd-eer Mint/Vinish-ees beltgesen).
## Zagvargvi ed angi (rezistor, hemjvvr, plastic) tembdegt tile hevereeree.
## Odoogoor: "tembegtei havtan" (Snap Circuits shig) - doroo tembeg, ner, ongo.

const U := 4.5
const MODEL_DIR := "res://assets/lab/models/"
const PARTS := {
	"switch": {"name": "Унтраалга", "r": 0.0, "col": Color("#5b6b82")},
	"r5": {"name": "Резистор 5 Ом", "r": 5.0, "col": Color("#c9833a")},
	"r9": {"name": "Резистор 9 Ом", "r": 9.0, "col": Color("#c9833a")},
	"r15": {"name": "Резистор 15 Ом", "r": 15.0, "col": Color("#c9833a")},
	"rx": {"name": "Үл мэдэгдэх Rx", "r": -1.0, "col": Color("#8a5cc9")},
	"bulb": {"name": "Чийдэн 10 Ом", "r": 10.0, "col": Color("#e0b43a")},
	"plastic": {"name": "Хуванцар саваа", "r": INF, "col": Color("#b9bec6")},
	"ammeter": {"name": "Амперметр", "r": 0.0, "col": Color("#2f6fde")},
	"voltmeter": {"name": "Вольтметр", "r": 1.0e6, "col": Color("#2c8a4f")},
}
## Bench bvriin tohirgoo (station_id -> ...). room = A-iin content (fizik bvleg 3).
## 2026-12-25: "huvantsar savaa"-g hasav - huuhded stress ogdog, hereggvi alham (hereglegchiin sanal)
const BENCHES := {
	"circuit_1": {"parts": ["switch", "r9", "ammeter", "voltmeter"], "room": [3, 2]},
	"circuit_2": {"parts": ["switch", "r5", "r9", "r15", "ammeter"], "room": [3, 3]},
	"circuit_3": {"parts": ["switch", "rx", "ammeter", "voltmeter"], "room": [3, 1]},
	# 4: 2 chiiden - neg chiiden -> zeregtsee 2 chiiden (V vvrend) -> niit gvideliig haritsuulna
	"circuit_4": {"parts": ["switch", "bulb", "bulb", "ammeter"], "room": []},
}
# uur: [ner, bairlal (bench local), tsuvaa uu]
const SOCKETS := [
	["A", Vector3(-0.25, 0.80, -0.48), true],
	["M", Vector3(0.30, 0.80, -0.48), true],
	["B", Vector3(0.62, 0.80, -0.15), true],
	["V", Vector3(0.95, 0.80, -0.15), false],
]

var screen: Node
var station_id := ""
var cfg := {}
var session: ExperimentSession
var rx_value := 12.0
var slots := {"A": null, "M": null, "B": null, "V": null}   # uur -> tile (Node3D)
var switch_on := false
var state := {}                 # simulate()-iin ur dun
var readings: Array = []        # [{R, I}] - circuit_2 hemjilt
var bulb_readings := {}         # circuit_4: {"one": I, "two": I}
var _data_label: Label3D        # circuit_2: hemjiltiin hvsnegt (3D)
var _wires: Array = []
var _meter_labels := {}
var _tiles: Array = []
var _status_label: Label3D
var _last_warn := ""


static func attach_all(world: Node, scr: Node) -> Array:
	var out := []
	var labs := world.find_children("ElectricalEngineeringLab", "", true, false)
	if labs.is_empty():
		return out
	for st in labs[0].find_children("Station_circuit_*", "", true, false):
		var b := CircuitBench.new()
		b.screen = scr
		b.station_id = st.station_id
		b.name = "Bench_" + st.station_id
		st.get_parent().add_child(b)
		# station ring shireenii urd (+1.9 z) baigaa -> shireenii tov
		b.position = st.position - Vector3(0, 0, 1.9)
		if st.station_used.is_connected(scr.open_station):
			st.station_used.disconnect(scr.open_station)
		st.station_used.connect(func(_id): b.enter_bench())
		out.append(b)
	return out


func _ready() -> void:
	cfg = BENCHES.get(station_id, BENCHES["circuit_1"])
	var room: Array = cfg["room"]
	var section := "Физик VIII, Цахилгаан"
	if room.size() == 2:
		section = ContentLoader.get_room("physics", room[0], room[1]).get("textbook_section", section)
	session = ExperimentSession.new(screen, "physics", 3, room[1] if room.size() == 2 else 1, section)
	rx_value = [6.0, 12.0, 18.0][randi() % 3]
	_build_board()
	_build_tray()
	_restore()
	simulate()
	# ширээний 2.6 m dotor hamaagvi gazraas "Ширээнд суух" (tooirog ruu ochih shaardlagagvi)
	var sit := BenchSit.new()
	sit.bench = self
	sit.position = Vector3(0.18, 0.8, -0.05)
	_sphere_area(sit, 2.6)
	add_child(sit)


# ---------- sambar ----------

const BOARD_COL := {"circuit_1": Color("#e8f1f8"), "circuit_2": Color("#eef6ec"), "circuit_3": Color("#f6efe4"), "circuit_4": Color("#f1ecf7")}


func _build_board() -> void:
	# stants bvr oor ongo: 4 shireeg yalgana (adilhan met sanagdaj bsan). Garchig n stantsiin temdeg deer bii.
	var board := _box(self, Vector3(1.75, 0.03, 0.78), Vector3(0.18, 0.765, -0.2), BOARD_COL.get(station_id, Color("#eef3f8")))
	board.name = "Board"
	if station_id == "circuit_2":
		_data_label = _label(self, "", Vector3(1.25, 1.2, -0.3), 28)
		_data_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# tejeel (zuun tal, togtmol)
	if ResourceLoader.exists(MODEL_DIR + "battery.scn"):
		# 3 shirheg 1.5 V AA batarei = 4.5 V (huuhed toolj harj bolno)
		for k in 3:
			var b := _model("battery", 0.2)
			b.rotation_degrees.x = 90
			b.position = Vector3(-0.68 + k * 0.06, 0.81, -0.1)
			add_child(b)
	else:
		var bat := _box(self, Vector3(0.14, 0.1, 0.3), Vector3(-0.62, 0.83, -0.2), Color("#2b2f36"))
		_box(bat, Vector3(0.145, 0.04, 0.12), Vector3(0, 0, 0), Color("#f2b705"))
	_label(self, "Тэжээл 3 × 1.5 В\n= %.1f В" % U, Vector3(-0.62, 1.0, -0.2), 30)
	# utas: dorvoljin huree + V-iin zereldee salaa
	var path := [
		[Vector3(-0.62, 0.79, -0.48), Vector3(0.62, 0.79, -0.48)],
		[Vector3(0.62, 0.79, -0.48), Vector3(0.62, 0.79, 0.12)],
		[Vector3(0.62, 0.79, 0.12), Vector3(-0.62, 0.79, 0.12)],
		[Vector3(-0.62, 0.79, 0.12), Vector3(-0.62, 0.79, -0.48)],
		[Vector3(0.62, 0.79, -0.36), Vector3(0.95, 0.79, -0.36)],
		[Vector3(0.95, 0.79, -0.36), Vector3(0.95, 0.79, 0.04)],
		[Vector3(0.95, 0.79, 0.04), Vector3(0.62, 0.79, 0.04)],
	]
	for seg in path:
		var a: Vector3 = seg[0]
		var b: Vector3 = seg[1]
		var w := _box(self, Vector3(maxf(absf(b.x - a.x), 0.02), 0.012, maxf(absf(b.z - a.z), 0.02)), (a + b) / 2, Color("#6b7380"))
		_wires.append(w)
	for s in SOCKETS:
		var sk := SocketPoint.new()
		sk.bench = self
		sk.key = s[0]
		sk.position = s[1]
		_sphere_area(sk, 1.7)
		add_child(sk)
		var pad := _box(self, Vector3(0.2, 0.008, 0.14), s[1] - Vector3(0, 0.02, 0), Color("#cfe3ff"))
		pad.material_override = _glow_mat(Color("#69b7ff"), 0.6)
		_label(self, s[0] + (" · цуваа" if s[2] else " · зэрэгцээ"), s[1] + Vector3(0, 0.0, 0.12), 22)
	_status_label = _label(self, "", Vector3(0.18, 1.32, -0.55), 34)


func _build_tray() -> void:
	var parts: Array = cfg["parts"]
	for i in parts.size():
		var kind: String = parts[i]
		var t := _make_tile(kind)
		t.position = _tray_pos(i)
		t.set_meta("home", t.position)
		add_child(t)
		_tiles.append(t)
	_label(self, "Эд ангиуд", Vector3(-0.7, 0.86, 0.48), 24)


func _tray_pos(i: int) -> Vector3:
	return Vector3(-0.55 + i * 0.26, 0.8, 0.45)


func _make_tile(kind: String) -> Node3D:
	var info: Dictionary = PARTS[kind]
	var t := Node3D.new()
	t.name = "Part_" + kind
	t.set_meta("kind", kind)
	t.set_meta("label", info["name"])
	if kind in ["bulb", "switch"] and ResourceLoader.exists(MODEL_DIR + kind + ".scn"):
		_box(t, Vector3(0.2, 0.02, 0.13), Vector3(0, 0.01, 0), Color("#3a4450") if kind == "bulb" else info["col"])
		if kind == "bulb":
			# asahad jinhene gerel tusgana (tuvug/hairtsag shig haragdahgui)
			var lt := OmniLight3D.new()
			lt.name = "BulbLight"
			lt.position = Vector3(0, 0.17, 0)
			lt.omni_range = 1.6
			lt.light_color = Color("#ffd27a")
			lt.light_energy = 0.0
			lt.shadow_enabled = false
			t.add_child(lt)
		var m := _model(kind, 0.16 if kind == "bulb" else 0.13)
		m.name = "Model"
		m.position.y = 0.02
		if kind == "switch":
			m.rotation_degrees.x = -70   # hanan untraalgiig shireen deer naluulna
			m.position.z = 0.02
			# asaah/untraah baidliig haruulah jijig hel (Lever)
			var lever := _box(t, Vector3(0.07, 0.012, 0.02), Vector3(0, 0.03, 0.055), Color("#f2b705"))
			lever.name = "Lever"
			lever.rotation_degrees.z = 25
		t.add_child(m)
		_label(t, _symbol(kind), Vector3(0, 0.19, 0), 26)
	else:
		_box(t, Vector3(0.2, 0.035, 0.13), Vector3(0, 0.017, 0), info["col"])
		match kind:
			"bulb":
				var s := SphereMesh.new()
				s.radius = 0.045
				s.height = 0.09
				var mi := MeshInstance3D.new()
				mi.mesh = s
				mi.name = "Glow"
				mi.material_override = _glow_mat(Color("#fff3c4"), 0.0)
				mi.position = Vector3(0, 0.08, 0)
				t.add_child(mi)
			"switch":
				var lever := _box(t, Vector3(0.11, 0.015, 0.025), Vector3(0, 0.06, 0), Color("#f2f4f7"))
				lever.name = "Lever"
				lever.rotation_degrees.z = 25
			"ammeter", "voltmeter":
				var c := CylinderMesh.new()
				c.top_radius = 0.045
				c.bottom_radius = 0.05
				c.height = 0.04
				var mi2 := MeshInstance3D.new()
				mi2.mesh = c
				mi2.material_override = _mat(Color("#fbf6e8"))
				mi2.position = Vector3(0, 0.055, 0)
				t.add_child(mi2)
		_label(t, _symbol(kind), Vector3(0, 0.12, 0), 26)
	var pick := PartPick.new()
	pick.bench = self
	pick.tile = t
	_sphere_area(pick, 1.7)
	t.add_child(pick)
	if kind in ["ammeter", "voltmeter"]:
		_meter_labels[kind] = _label(t, "", Vector3(0, 0.22, 0), 34)
	return t


func _symbol(kind: String) -> String:
	match kind:
		"switch": return "S"
		"ammeter": return "A"
		"voltmeter": return "V"
		"bulb": return "⊗ 10 Ом"
		"plastic": return "хуванцар"
		"rx": return "Rx = ?"
	return "%d Ом" % int(PARTS[kind]["r"])


# ---------- simulyatsi (Omiin huul) ----------

func _r(kind: String) -> float:
	return rx_value if kind == "rx" else float(PARTS[kind]["r"])


func kind_at(key: String) -> String:
	return "" if slots[key] == null else str(slots[key].get_meta("kind"))


func simulate() -> Dictionary:
	var s := {"closed": false, "I": 0.0, "U_B": 0.0, "warn": "", "short": false}
	var series := ["A", "M", "B"]
	var missing := []
	var r_total := 0.0
	for k in series:
		var kind := kind_at(k)
		if kind == "":
			missing.append(k)
			continue
		if kind == "plastic":
			s["warn"] = "Хуванцар саваа гүйдэл дамжуулдаггүй — хэлхээ задгай байна."
		r_total += _r(kind)
	var has_switch := false
	for k in series:
		if kind_at(k) == "switch":
			has_switch = true
	if kind_at("V") == "ammeter":
		s["warn"] = "Богино холболт! Амперметрийг зэрэгцээ биш, ЦУВАА холбодог."
		s["short"] = true
	elif kind_at("V") == "bulb" and kind_at("B") == "bulb":
		pass   # circuit_4: B-tei zeregtsee 2 dahi chiiden (zov)
	elif kind_at("V") != "" and kind_at("V") != "voltmeter":
		s["warn"] = "V үүрэнд вольтметр, эсвэл B-тэй зэрэгцээ 2 дахь чийдэн тавина."
	for k in series:
		if kind_at(k) == "voltmeter":
			s["warn"] = "Вольтметр цуваа холбогдсон: эсэргүүцэл нь маш их тул гүйдэл бараг гүйхгүй. Вольтметрийг ЗЭРЭГЦЭЭ холбодог."
	# zeregtsee chiiden: B-iin esergvvtsel 10||10 = 5 Om
	var parallel := kind_at("V") == "bulb" and kind_at("B") == "bulb"
	if parallel:
		r_total += -_r("bulb") + (_r("bulb") * _r("bulb")) / (2.0 * _r("bulb"))
	s["parallel"] = parallel
	var closed: bool = missing.is_empty() and r_total < INF and has_switch and switch_on and not s["short"]
	s["closed"] = closed
	if closed and r_total > 0.0:
		s["I"] = U / r_total
		var kb := kind_at("B")
		s["U_B"] = s["I"] * (_r(kb) if kb != "" else 0.0)
	state = s
	# circuit_2: oor oor rezistortoi hemjiltiig hadgalna
	if closed and station_id == "circuit_2" and kind_at("B").begins_with("r") and s["I"] > 0.0:
		var r := _r(kind_at("B"))
		if readings.filter(func(x): return x["R"] == r).is_empty():
			readings.append({"R": r, "I": snappedf(s["I"], 0.01)})
			AudioManager.play("beep")
	# circuit_4: neg chiiden ba zeregtsee 2 chiidengiin niit gvidel
	if closed and station_id == "circuit_4" and kind_at("B") == "bulb" and _slot_of("ammeter") != "":
		var key := "two" if parallel else "one"
		if not bulb_readings.has(key):
			bulb_readings[key] = snappedf(s["I"], 0.01)
			AudioManager.play("beep")
	_update_visuals()
	return s


## Neg chiidengeer gvih gvidel (gereltei baidal)
func _bulb_current(t: Node3D) -> float:
	var I: float = state.get("I", 0.0)
	if I <= 0.0:
		return 0.0
	var on_b: bool = slots["B"] == t
	var on_v: bool = slots["V"] == t
	if state.get("parallel", false) and (on_b or on_v):
		return I / 2.0
	return I if on_b else 0.0


func _update_visuals() -> void:
	var I: float = state.get("I", 0.0)
	var on := I > 0.001
	for w in _wires:
		(w as MeshInstance3D).material_override = _glow_mat(Color("#ffd75a"), 1.2) if on else _mat(Color("#6b7380"))
	for t in _tiles:
		var kind: String = t.get_meta("kind")
		if kind == "bulb":
			var mdl: Node = t.find_child("Model", false, false)
			var bI := _bulb_current(t)
			if mdl:
				_set_emission(mdl, clampf(bI / 0.45, 0.0, 1.0) * 1.6)
			var bl := t.find_child("BulbLight", false, false) as OmniLight3D
			if bl:
				bl.light_energy = clampf(bI / 0.45, 0.0, 1.0) * 1.8
			var g := t.find_child("Glow", true, false) as MeshInstance3D
			if g:
				g.material_override = _glow_mat(Color("#ffd75a"), clampf(bI / 0.45, 0.0, 1.0) * 3.0)
		if kind == "switch":
			var lv := t.find_child("Lever", true, false) as Node3D
			if lv:
				lv.rotation_degrees.z = 0 if switch_on else 25
	if _meter_labels.has("ammeter"):
		var am_in := _slot_of("ammeter")
		(_meter_labels["ammeter"] as Label3D).text = "I = %.2f А" % I if am_in in ["A", "M", "B"] else ""
	if _meter_labels.has("voltmeter"):
		var vm_in := _slot_of("voltmeter")
		var txt := ""
		if vm_in == "V":
			txt = "U = %.2f В" % state.get("U_B", 0.0)
		elif vm_in in ["A", "M", "B"]:
			txt = "U ≈ %.1f В" % U
		(_meter_labels["voltmeter"] as Label3D).text = txt
	if _data_label:
		var txt2 := "Хэмжилтийн хүснэгт\nR (Ом)   I (А)"
		for r in readings:
			txt2 += "\n%5d     %.2f" % [int(r["R"]), r["I"]]
		_data_label.text = txt2
	var warn: String = state.get("warn", "")
	_status_label.text = warn if warn != "" else ("Хэлхээ битүү · гүйдэл гүйж байна" if on else "Хэлхээ задгай")
	_status_label.modulate = Color("#b3261e") if warn != "" else (Color("#2c8a4f") if on else Color("#4a525c"))
	if warn != "" and warn != _last_warn:
		AudioManager.play("spark" if state.get("short", false) else "wrong", -8.0)
		if screen:
			screen.toast(warn, 3.5)
	_last_warn = warn


func _slot_of(kind: String) -> String:
	for k in slots:
		if kind_at(k) == kind:
			return k
	return ""


# ---------- tolov hadgalah (butsaj irehed ed angi toglogchiin tavisan gazart) ----------

func _save() -> void:
	var sl := {}
	for k in slots:
		if slots[k] != null:
			sl[k] = slots[k].get_meta("kind")
	GameState.save_world("bench_" + station_id, {"slots": sl, "switch": switch_on, "readings": readings, "rx": rx_value, "bulb_I": bulb_readings})


func _restore() -> void:
	var d := GameState.load_world("bench_" + station_id)
	if d.is_empty():
		return
	rx_value = float(d.get("rx", rx_value))
	readings = d.get("readings", [])
	bulb_readings = d.get("bulb_I", {})
	var used := []
	var sl: Dictionary = d.get("slots", {})
	for k in sl:
		for t in _tiles:
			if t.get_meta("kind") == sl[k] and not used.has(t):
				used.append(t)
				var pos: Vector3 = SOCKETS.filter(func(x): return x[0] == k)[0][1]
				t.position = pos
				slots[k] = t
				break
	switch_on = bool(d.get("switch", false))


# ---------- uildel ----------

func pick_part(player: Node, tile: Node3D) -> void:
	for k in slots:
		if slots[k] == tile:
			slots[k] = null
			if tile.get_meta("kind") == "switch":
				switch_on = false
	player.carry(tile)
	simulate()
	_save()
	_after_change()


func place_part(player: Node, key: String) -> void:
	var tile: Node3D = player.carried
	var pos: Vector3 = SOCKETS.filter(func(s): return s[0] == key)[0][1]
	player.drop_to(self, to_global(pos))
	slots[key] = tile
	simulate()
	_save()
	_after_change()


func toggle_switch() -> void:
	switch_on = not switch_on
	AudioManager.play("toggle")
	simulate()
	_save()
	_after_change()


## Gartaa barisan ed angiig tavtsan deer ni butsaana
## Hel hee oorchlogdoh bvrt: asuult belen bolson bol kartyg AVTOMAT neej asuultyg haruulna.
## Omno ni asuult zovhon kart neeh vyd shalgagddag -> hvvhed helhee bitvvlsen ch asuult garch irdeggvi bsan.
var _q_ready := false


func _after_change() -> void:
	if screen == null:
		return
	var ready := not _question().is_empty() and not GameState.done_stations.has(station_id)
	var mine: bool = screen.card.visible and screen.get_meta("card_owner", null) == self
	if ready and not _q_ready:
		AudioManager.play("success", -6.0)
		screen.toast("Хэлхээ бэлэн боллоо! Одоо асуултад хариулаарай.", 3.0)
		open_card()
	elif mine:
		open_card()   # "Одоо: битүү · I = ..." hemjilt shinechlegdene
	_q_ready = ready


func drop_hand_home(player: Node) -> void:
	var t: Node3D = player.carried
	if t == null:
		return
	player.drop_to(self, to_global(t.get_meta("home")))


func reset_board() -> void:
	for k in slots:
		slots[k] = null
	switch_on = false
	for i in _tiles.size():
		var t: Node3D = _tiles[i]
		if t.get_parent() != self:
			t.reparent(self, false)
		t.position = t.get_meta("home")
		t.rotation = Vector3.ZERO
	readings = []
	bulb_readings = {}
	_save()
	simulate()


# ---------- karta: zorilgo, hemjilt, asuult ----------

func open_card() -> void:
	# v3 quest karta: alham bvr helheenii tolovoos AVTOMAT ✔
	var closed: bool = state.get("closed", false)
	var I: float = state.get("I", 0.0)
	var flags := _flags()
	var meas := "Хэлхээ %s · I = %.2f А" % ["битүү ✓" if closed else "задгай", I]
	if station_id == "circuit_3" and closed:
		meas += " · U = %.2f В" % float(state.get("U_B", 0.0))
	var tip := str(state.get("warn", ""))
	if tip == "" and _question().is_empty():
		tip = _todo_text() if seated else "Ширээнд суугаад (E) эд ангийг дарж аваад үүр дээр дарж тавиарай."
	var b: VBoxContainer = screen.quest_card(station_id, flags, meas, tip)
	screen.set_meta("card_owner", self)
	if station_id == "circuit_2" and not readings.is_empty():
		for r in readings:
			b.add_child(UI.label("R = %d Ом  →  I = %.2f А" % [int(r["R"]), r["I"]], 22, UI.INK, 800))
	var q := _question()
	var qi := b.get_child_count()
	if not q.is_empty():
		session.ask(b, "physics-w3d-%s-%d" % [station_id, Time.get_ticks_msec() % 100000], q["text"], q["opts"], q["answer"], q["hints"], q["expl"], func(res):
			var room: Array = cfg["room"]
			if room.size() == 2:
				GameState.complete_room("physics", room[0], room[1], 3 if session.wrong == 0 else 2)
			GameState.mark_station_done(station_id)
			AudioManager.play("success")
			screen.update_objective(), q.get("why", []))
		screen.card_scroll_bottom(b.get_child(qi))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	b.add_child(row)
	var reset := UI.ghost("Самбар цэвэрлэх", 22)
	reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset.pressed.connect(func():
		_held = null
		reset_board()
		_update_hand()
		_q_ready = false
		open_card())
	row.add_child(reset)
	var close := UI.ghost("Ширээнээс гарах" if seated else "Хаах", 22)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(func(): exit_bench() if seated else screen.card_close())
	row.add_child(close)
	if not seated:
		var sit := UI.primary("Ширээнд суух · хэлхээ угсрах")
		sit.pressed.connect(enter_bench)
		b.add_child(sit)


## Quest kartiin alham bvriin ✔ (stations.json-ii steps-tei ijil daraalal)
func _flags() -> Array:
	var closed: bool = state.get("closed", false)
	var done := GameState.done_stations.has(station_id)
	match station_id:
		"circuit_1":
			return [kind_at("A") == "switch", kind_at("M") == "ammeter", kind_at("B") == "r9", (closed and _slot_of("ammeter") != "") or done]
		"circuit_2":
			return [kind_at("A") == "switch" and kind_at("M") == "ammeter", readings.size() >= 1 or done, readings.size() >= 2 or done, done]
		"circuit_3":
			var base: bool = kind_at("A") == "switch" and kind_at("M") == "ammeter" and kind_at("B") == "rx"
			return [base or done, kind_at("V") == "voltmeter" or done, kind_at("V") == "voltmeter" or done, (base and closed and kind_at("V") == "voltmeter") or done]
		"circuit_4":
			return [bulb_readings.has("one") or done, kind_at("V") == "bulb" or done, bulb_readings.has("two") or done, done]
	return []


func _todo_text() -> String:
	if station_id == "circuit_1":
		var tips := ["Тавиураас «S» унтраалгыг дарж аваад A үүр дээр дар.", "Сайн байна! Одоо «A» амперметрийг M үүрэнд тавь.", "9 Ом-ын резисторыг B үүрэнд тавь.", "Бүгд байрандаа! Унтраалга (A үүр) дээр дарж асаа."]
		var f := _flags()
		for i in f.size():
			if not f[i]:
				return tips[i]
	match station_id:
		"circuit_2":
			return "Дор хаяж 2 өөр резистортой хэлхээг битүүлж хэмж (одоо: %d)." % readings.size()
		"circuit_3":
			return "Rx-тэй хэлхээ угсарч, амперметрийг цуваа, вольтметрийг зэрэгцээ холбоод унтраалгыг асаа."
		"circuit_4":
			return "1) Нэг чийдэнтэй хэлхээг асааж гүйдлийг хэмж. 2) Хоёр дахь чийдэнг V үүрэнд (зэрэгцээ) тавиад дахин хэмж. (%s)" % ("1 чийдэн ✓" if bulb_readings.has("one") else "1 чийдэн —") + (" · 2 чийдэн ✓" if bulb_readings.has("two") else "")
	return "Хэлхээг битүүлж (унтраалга асаалттай), амперметр гүйдлийг заах хүртэл угсар."


## why_a, why_b: buruu songolt a, b-giin shaltgaan (huuhded haruulna)
func _opts3(correct: float, a: float, b: float, unit: String, why_a := "", why_b := "") -> Dictionary:
	var vals := [correct, a, b]
	var whys := [null, why_a, why_b]
	var order := [0, 1, 2]
	order.shuffle()
	var opts := []
	var why := []
	for o in order:
		opts.append(("%.2f " % vals[o]) + unit)
		why.append(whys[o])
	return {"opts": opts, "answer": order.find(0), "why": why}


## Zorilgo biyelsen bol asuult (songoltuud HEMJSEN utgaas bodogdono)
func _question() -> Dictionary:
	var I: float = state.get("I", 0.0)
	match station_id:
		"circuit_1":
			if state.get("closed", false) and _slot_of("ammeter") != "" and kind_at("B") == "r9":
				var o := _opts3(snappedf(U / 9.0, 0.01), U * 9.0 / 10.0, 9.0 / U, "А",
					"Хүчдэл ба эсэргүүцлийг үржүүлж болохгүй. Гүйдэл = хүчдэл ÷ эсэргүүцэл.",
					"Эсэргүүцлийг хүчдэлд хуваачихлаа. Дээр нь хүчдэл (U), доор нь эсэргүүцэл (R).")
				return {"text": "U = 4.5 В, R = 9 Ом. Амперметр хэд заах ёстой вэ? (Омын хууль)", "opts": o["opts"], "answer": o["answer"], "why": o["why"],
					"hints": ["Омын хууль: I = U / R.", "4.5-ыг 9-д хуваа.", "Амперметр цуваа холбогдсон үү?", "Хариу: 0.5 орчим А."], "expl": "I = U / R = 4.5 / 9 = 0.5 А — амперметр ч яг үүнийг заалаа."}
		"circuit_2":
			if readings.size() >= 2:
				var srt := readings.duplicate()
				srt.sort_custom(func(x, y): return x["R"] < y["R"])
				var dec: bool = srt[-1]["I"] < srt[0]["I"]
				var opts := ["Гүйдэл багасна", "Гүйдэл ихэснэ", "Өөрчлөгдөхгүй"]
				var why2 := [null, "Хүснэгтээ хар: том эсэргүүцэлтэй үед амперметр бага заасан.", "Хоёр хэмжилтийн гүйдэл өөр байна. Тэгэхээр өөрчлөгдсөн."] if dec else []
				return {"text": "Хүчдэл тогтмол (4.5 В). Эсэргүүцэл ихсэхэд гүйдэл яах вэ? (Хэмжилтээ хар)", "opts": opts, "answer": 0 if dec else 1, "why": why2,
					"hints": ["Хүснэгтийн R ба I-г харьцуул.", "I = U / R — хуваагч ихсэхэд?", "%d Ом → %.2f А, %d Ом → %.2f А." % [int(srt[0]["R"]), srt[0]["I"], int(srt[-1]["R"]), srt[-1]["I"]], "Том R → бага I."],
					"expl": "I = U / R: U тогтмол үед R ихсэх тусам гүйдэл багасна (урвуу хамааралтай)."}
		"circuit_3":
			if state.get("closed", false) and kind_at("B") == "rx" and _slot_of("ammeter") in ["A", "M"] and _slot_of("voltmeter") == "V":
				var Ub: float = state["U_B"]
				var o := _opts3(snappedf(Ub / I, 0.01), Ub * I, I / Ub, "Ом",
					"Хүчдэл ба гүйдлийг үржүүлчихлээ. Эсэргүүцэл = хүчдэл ÷ гүйдэл.",
					"Гүйдлийг хүчдэлд хуваачихлаа. Дээр нь вольтметрийн заалт (U) байна.")
				return {"text": "Вольтметр U = %.2f В, амперметр I = %.2f А заалаа. Rx хэд вэ?" % [Ub, I], "opts": o["opts"], "answer": o["answer"], "why": o["why"],
					"hints": ["R = U / I.", "Вольтметрийн заалтыг амперметрийн заалтад хуваа.", "%.2f ÷ %.2f" % [Ub, I], "Эсэргүүцлийн нэгж Ом."], "expl": "R = U / I = %.2f / %.2f = %.1f Ом." % [Ub, I, Ub / I]}
		"circuit_4":
			if bulb_readings.has("one") and bulb_readings.has("two"):
				var i1: float = bulb_readings["one"]
				var i2: float = bulb_readings["two"]
				return {"text": "1 чийдэнтэй үед I = %.2f А, 2 чийдэнг зэрэгцээ холбоход I = %.2f А. Нийт гүйдэл яасан бэ?" % [i1, i2],
					"opts": ["Ойролцоогоор 2 дахин ихэссэн", "2 дахин багассан", "Өөрчлөгдөөгүй"], "answer": 0 if i2 > i1 * 1.5 else (1 if i2 < i1 * 0.7 else 2),
					"hints": ["Хоёр хэмжилтээ харьцуул.", "Зэрэгцээ холбоход гүйдэл явах зам нэмэгддэг.", "Нийт эсэргүүцэл: 10 Ом || 10 Ом = 5 Ом.", "I = U / R: R хоёр дахин багасвал I?"],
					"expl": "Зэрэгцээ холбоход нийт эсэргүүцэл багасна (10 || 10 = 5 Ом), тиймээс нийт гүйдэл ~2 дахин ихэснэ. Чийдэн тус бүрээр өмнөхтэй адил гүйдэл гүйнэ."}
	return {}


var _seen_lit := false


func _process(_d: float) -> void:
	if station_id == "circuit_4" and state.get("I", 0.0) > 0.0 and kind_at("B") == "bulb":
		_seen_lit = true


# ---------- tuslah ----------

## Lab model-iig achaalj hamgiin urt taliig `size` metr bolgono, suuri ni y=0, dund ni x/z=0
func _model(kind: String, size: float) -> Node3D:
	var n: Node3D = load(MODEL_DIR + kind + ".scn").instantiate()
	var ab := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
		ab = a if first else ab.merge(a)
		first = false
	var holder := Node3D.new()
	var k: float = size / maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
	n.scale = Vector3.ONE * k
	n.position = -Vector3(ab.get_center().x, ab.position.y, ab.get_center().z) * k
	holder.add_child(n)
	return holder


## Chiidengiin material-d gerel nemne (instance bvrt tusdaa material)
func _set_emission(root: Node, e: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var m := (mi as MeshInstance3D).get_surface_override_material(s) as StandardMaterial3D
			if m == null:
				m = (mesh.surface_get_material(s) as StandardMaterial3D).duplicate()
				(mi as MeshInstance3D).set_surface_override_material(s, m)
			m.emission_enabled = e > 0.0
			m.emission = Color("#ffd75a")
			m.emission_energy_multiplier = e


func _box(parent: Node, size: Vector3, pos: Vector3, col: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mat(col)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m


func _glow_mat(c: Color, e: float) -> StandardMaterial3D:
	var m := _mat(c)
	if e > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = e
	return m


func _label(parent: Node, text: String, pos: Vector3, size: int) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.0022
	l.modulate = Color("#1d2733")
	l.outline_modulate = Color(1, 1, 1, 0.95)
	l.outline_size = 10
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	l.no_depth_test = false
	parent.add_child(l)
	return l


func _sphere_area(a: Area3D, r: float) -> void:
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = r
	cs.shape = sp
	a.add_child(cs)


# ---------- Interactable-uud ----------

class PartPick extends Interactable:
	var bench: CircuitBench
	var tile: Node3D

	func prompt_text(player: Node) -> String:
		return ""   # v3: zovhon shireenii gorimd (dar -> av)

	func interact(player: Node) -> void:
		bench.pick_part(player, tile)


class SocketPoint extends Interactable:
	var bench: CircuitBench
	var key := "A"

	func prompt_text(player: Node) -> String:
		return ""   # v3: zovhon shireenii gorimd

	func interact(player: Node) -> void:
		if player.carried != null:
			bench.place_part(player, key)
		elif bench.kind_at(key) == "switch":
			player.play_action("Interact", 0.3)
			bench.toggle_switch()


class BenchSit extends Interactable:
	var bench: CircuitBench

	func prompt_text(player: Node) -> String:
		if bench.seated or player.carried != null:
			return ""
		return "Ширээнд суух · хэлхээ угсрах"

	func interact(player: Node) -> void:
		bench.enter_bench()


# ======================================================================
# v3 ШИРЭЭНИЙ ГОРИМ (2026-12-25, hereglegchiin sanal)
# Omno ni: kamer aravaas hana harj sambar haragdahgvi, gartaa barisan ed angi haragdahgvi,
# zovhon hooson vvrend tavina (buruu yum avbal gatsna), kart neehiin tuld toirog dotor orno.
# Odoo: E -> kamer sambaryg deeres harna. Ed angi deer DAR = av, vvr deer DAR = tav,
#   vvr deer ed angi baival SOLINO, taviur/hooson gazar deer DAR = butsaana. Barisan yum kursoryg dagana.
# ======================================================================
var seated := false
var _cam: Camera3D
var _ui: Control
var _held: Node3D = null
var _hand_name: Label
var _hand_icon: ColorRect
var _mouse := Vector2(-1, -1)
const PICK_PX := 64.0     # dars tseg ed angi/vvrees hed pixel dotor baival songogdono


func enter_bench() -> void:
	if seated or screen == null:
		return
	seated = true
	var pl = screen.player
	pl.controls_locked = true
	pl.velocity = Vector3.ZERO
	_cam = Camera3D.new()
	_cam.fov = 46
	add_child(_cam)
	# sambar zuun tald (baruun tald kart) -> harah tseg baruun tiish shiljsen
	var target := to_global(Vector3(0.66, 0.78, 0.16))
	_cam.global_position = to_global(Vector3(0.66, 3.05, 1.55))
	_cam.look_at(target, Vector3.UP)
	_cam.make_current()
	screen.set_world_hud(false)
	_build_ui()
	open_card()
	AudioManager.play("open", -8.0)


func exit_bench() -> void:
	if not seated:
		return
	if _held:
		_put_home(_held)
		_held = null
		simulate()
		_save()
	seated = false
	if _ui:
		_ui.queue_free()
	if _cam:
		_cam.queue_free()
	screen.player.camera.make_current()
	screen.set_world_hud(true)
	screen.card_close()


func _build_ui() -> void:
	_ui = Control.new()
	_ui.name = "BenchUI"
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.add_child(_ui)
	screen.move_child(screen.card, -1)   # kart deer ni dargdana
	_ui.gui_input.connect(_on_gui)
	# zuun deed: garah
	var back := UIB.button("Ширээнээс гарах", "Ghost", "lucide/chevron-left")
	back.position = Vector2(24, 96)
	back.custom_minimum_size = Vector2(0, 52)
	back.pressed.connect(exit_bench)
	_ui.add_child(back)
	# zuun dood: "Гарт" - yu barisan ni tod haragdana
	var hp := PanelContainer.new()
	var hs := UI.box_style(Color(0.05, 0.11, 0.17, 0.9), 18, Color("#e9b949"), 2)
	hs.set_content_margin_all(12)
	hp.add_theme_stylebox_override("panel", hs)
	hp.anchor_top = 1.0
	hp.anchor_bottom = 1.0
	hp.offset_left = 24
	hp.offset_top = -150
	hp.offset_bottom = -24
	hp.offset_right = 380
	var hv := UI.vbox(4)
	hp.add_child(hv)
	hv.add_child(UI.label("ГАРТ", 16, Color("#f2cf73"), 900))
	var hh := UI.hbox(10)
	hv.add_child(hh)
	_hand_icon = ColorRect.new()
	_hand_icon.custom_minimum_size = Vector2(36, 36)
	hh.add_child(_hand_icon)
	_hand_name = UI.label("", 24, Color.WHITE, 900)
	_hand_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hh.add_child(_hand_name)
	hv.add_child(UI.label("Үүр дээр дарж тавь · тавиур дээр дарвал буцна", 16, UI.ON_GLASS_SUB, 700))
	_ui.add_child(hp)
	_update_hand()


func _update_hand() -> void:
	if _hand_name == null:
		return
	if _held:
		var k: String = _held.get_meta("kind")
		_hand_name.text = str(PARTS[k]["name"])
		_hand_icon.color = PARTS[k]["col"]
		_hand_icon.visible = true
	else:
		_hand_name.text = "Хоосон — эд анги дээр дар"
		_hand_icon.visible = false


func _on_gui(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		_mouse = e.position
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		_mouse = e.position
		click_at(e.position)


## Delgetsiin tseg -> oir ed angi/vvr (pixel zaigaar: jijig ed angi deer onoh hetsvv bish)
func _nearest(pos: Vector2) -> Dictionary:
	var best := {}
	var bd := PICK_PX
	for sk in SOCKETS:
		var d := _cam.unproject_position(to_global(sk[1])).distance_to(pos)
		if d < bd:
			bd = d
			best = {"socket": sk[0]}
	for t in _tiles:
		if t == _held or _slot_of_tile(t) != "":
			continue
		var d2 := _cam.unproject_position(t.global_position).distance_to(pos)
		if d2 < bd:
			bd = d2
			best = {"tile": t}
	return best


func _slot_of_tile(t: Node3D) -> String:
	for k in slots:
		if slots[k] == t:
			return k
	return ""


## Neg darals: av / tav / soli / butsaa / untraalga
func click_at(pos: Vector2) -> void:
	var hit := _nearest(pos)
	if hit.has("tile"):
		var t: Node3D = hit["tile"]
		if _held:
			_put_home(_held)
		_hold(t)
	elif hit.has("socket"):
		var key: String = hit["socket"]
		var cur: Node3D = slots[key]
		if _held:
			var h := _held
			_held = null
			if cur:
				slots[key] = null
				if cur.get_meta("kind") == "switch":
					switch_on = false
			_place(h, key)
			if cur:
				_hold(cur)   # solih: omnoh ni gart orno
		elif cur:
			if cur.get_meta("kind") == "switch":
				toggle_switch()
				return
			slots[key] = null
			_hold(cur)
	elif _held:
		_put_home(_held)
		_held = null
	else:
		return
	AudioManager.play("click", -10.0)
	_update_hand()
	simulate()
	_save()
	_after_change()


func _hold(t: Node3D) -> void:
	for k in slots:
		if slots[k] == t:
			slots[k] = null
			if t.get_meta("kind") == "switch":
				switch_on = false
	_held = t
	t.scale = Vector3.ONE * 1.35
	_update_hand()


func _place(t: Node3D, key: String) -> void:
	var pos: Vector3 = SOCKETS.filter(func(x): return x[0] == key)[0][1]
	t.position = pos
	t.rotation = Vector3.ZERO
	t.scale = Vector3.ONE
	slots[key] = t


func _put_home(t: Node3D) -> void:
	t.position = t.get_meta("home")
	t.rotation = Vector3.ZERO
	t.scale = Vector3.ONE


func _physics_process(_d: float) -> void:
	# barisan ed angi kursoryg dagaj sambaraas 12 sm deer hovono
	if not seated or _held == null or _cam == null or _mouse.x < 0:
		return
	var o := _cam.project_ray_origin(_mouse)
	var n := _cam.project_ray_normal(_mouse)
	var y := to_global(Vector3(0, 0.92, 0)).y
	if absf(n.y) < 0.001:
		return
	var t := (y - o.y) / n.y
	if t > 0:
		_held.global_position = o + n * t
