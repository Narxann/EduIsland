extends WorldScreen
## Neg hicheeliin aral = 4 jijig huvdug aral (buleg), hoorondoo guureer holbogdono (HTML prototype).
## Buleg duusahad daraagiin guur zasagdana. Aral bur deer neg laboratori (barilga).
## Dur aral, guureer yavna; barilga deer darval haalga ruu ochood laboratori ruu orno.

const R := 6.4          # jijig araliin radius
const GAP := 18.0       # aral hoorondiin zai
const BS := 1.7         # barilgiin masshtab: hun (1.75 m)-ees 3-4 dahin undur baih

var subject := ""
var _centers: Array = []    # buleg buriin araliin tuv
var _doors: Array = []
var _bridges: Array = []    # [{node, a, b}] k ba k+1 hoorond
var _cur := 0               # dur odoo ali aral deer
var _path: Array = []       # yavah tseguud
var _path_cb: Callable
var _buildings: Array = []
var _door_nodes: Array = []  # haalganii nugas (Node3D), ergej neegdene
var _entering := false
var _lock_t := 0.0           # tsoojtoi haalganii toast-iig dahin dahin haruulahgui


func _init() -> void:
	outdoor = true


func _build_world() -> void:
	subject = args.get("subject", "physics")
	var isl := ContentLoader.get_island(subject)
	var chs := ContentLoader.chapters(subject)
	follow = true
	joystick_mode = true
	chase_offset = Vector3(0, 6.0, 10.0)
	look_h = 1.6
	speed = 4.5
	cam_size = 22.0
	cam.size = cam_size
	cam_offset = Vector3(14, 16, 14)
	floor_y = 0.5
	radius = 1e6   # hyazgaariig ene script uuruu shalgana

	main.set_top(isl.get("title", subject), "%d бүлэг · %d/%d өрөө" % [chs.size(), GameState.done_count(subject), ContentLoader.total_rooms(subject)],
		func(): main.show_screen("world"))

	var right := Vector3(1, 0, -1).normalized()
	var up := Vector3(-1, 0, -1).normalized()
	var accent := Color(isl.get("color", "#2f6fde"))
	var restore: Dictionary = GameState.last_restore if GameState.last_restore.get("subject", "") == subject else {}
	GameState.last_restore = {}

	for c in range(1, chs.size() + 1):
		var k := c - 1
		var p := up * (k * GAP) + right * (3.5 if k % 2 == 0 else -3.5)
		_centers.append(p)
		var n := ContentLoader.room_count(subject, c)
		var unlocked := GameState.chapter_unlocked(subject, c) and n > 0
		var done := GameState.chapter_done(subject, c)
		var f: float = float(GameState.chapter_done_rooms(subject, c)) / max(1, n)
		if unlocked:
			f = maxf(f, 0.5)   # neegdsen buleg ungutei, hurhreetei
		# hurhree: daraagiin aral ruu haraagui tald
		var node := SCN.island(R, f, 11 + k * 7 + (0 if subject == "physics" else 50), PI / 4 + 2.2 + k * 0.9)
		node.position = p
		world.add_child(node)
		# Dulaanii aral = bodit uvliin zuslan (WINTER). Busad ni hevee
		var winter := subject == "physics" and c == 2
		if winter:
			WINTER.reskin(node)
		# kampusiin barilga, urd tal ni (1,0,1) zug ruu
		var b: Node3D
		if winter:
			b = WINTER.cabin()
			b.position = p + Vector3(0, 0.5, 0)
		else:
			b = SCN.campus(subject, c, accent)
			b.position = p + Vector3(0, 0.5, 0)
			b.rotation.y = PI / 4
			b.scale = Vector3.ONE * BS
		world.add_child(b)
		_buildings.append(b)
		var door := p + Vector3(1, 0, 1).normalized() * 3.9 + Vector3(0, 0.5, 0)
		_doors.append(door)
		_door_nodes.append(_make_door(door, unlocked))
		SCN.path(world, door, p + Vector3(1, 0, 1).normalized() * (R - 0.4))
		if winter:
			WINTER.decorate(world, p, R, [[door, 2.6], [p, 4.4], [p + Vector3(1, 0, 1).normalized() * (R - 1.0), 1.6]], 7 + k * 13)
			WINTER.yard(world, door)
		else:
			SCN.decorate(world, p, R, [[door, 1.8], [p, 4.6], [p + Vector3(1, 0, 1).normalized() * (R - 1.0), 1.4]], 5 + k * 13)
			# gudamjnii gerel, sandal haalganii hajuud
			for sd in [-1, 1]:
				var side: Vector3 = Vector3(1, 0, -1).normalized() * 1.0 * sd
				world.add_child(KIT.make("city/streetlight", door + side + Vector3(1, 0, 1).normalized() * 0.9, 1.25, 45 + (180 if sd > 0 else 0)))
			world.add_child(KIT.make("city/bench", door + Vector3(1, 0, -1).normalized() * 2.0 + Vector3(1, 0, 1).normalized() * 0.4, 1.4, 45))
		if not unlocked:
			SCN.gray_out(b)
		var ch := ContentLoader.chapter(subject, c)
		var st := "✓ сэргэсэн" if done else ("%d / %d өрөө" % [GameState.chapter_done_rooms(subject, c), n] if unlocked else ("удахгүй" if n == 0 else "түгжээтэй"))
		var lab := LP.label("%s\n%s" % [ch.get("name", "Бүлэг %d" % c), st], 30, Color.WHITE if unlocked else Color("#d5dbe2"))
		lab.outline_modulate = Color(0.06, 0.1, 0.17, 0.85)
		lab.outline_size = 14
		lab.pixel_size = 0.02        # holiin aral deerh shoshgo jijig, oirhon ni tom
		lab.position = p + Vector3(0, 9.5, 0)
		world.add_child(lab)
		# sergeh animation: saya duussan uruunii barilga
		if restore.get("c", 0) == c:
			_pop(b)

	SCN.cloud_sea(world, _centers[_centers.size() / 2], 45.0, -12.0, 26, 3 if subject == "physics" else 9)

	# guur: k ba k+1 hoorond. k+1 neegdsen bol zasagdsan
	for k in range(_centers.size() - 1):
		var a: Vector3 = _centers[k]
		var bb: Vector3 = _centers[k + 1]
		var dir := (bb - a).normalized()
		var e1 := a + dir * (R - 0.3) + Vector3(0, 0.5, 0)
		var e2 := bb - dir * (R - 0.3) + Vector3(0, 0.5, 0)
		var ok := GameState.chapter_unlocked(subject, k + 2)
		var br := LP.bridge(e1, e2, ok)
		br.scale = Vector3.ONE
		world.add_child(br)
		_bridges.append({"node": br, "a": e1, "b": e2})
		if ok and restore.get("chapter_done", false) and restore.get("c", 0) == k + 1:
			_repair_anim(br)

	# ehleh bairlal: suuld duussan esvel daraagiin uruunii aral
	var nx := GameState.next_room(subject)
	_cur = int(restore.get("c", nx.get("c", 1))) - 1
	_cur = clampi(_cur, 0, _centers.size() - 1)
	cam_yaw = PI / 4              # kamer duriin ard (barilga ruu harna)

	if not nx.is_empty():
		set_pin(_doors[nx["c"] - 1] + Vector3(0, 3.4, 0))
	if nx.is_empty():
		build_sheet("Бэлэн өрөөнүүд дууслаа", "Шинэ өрөө удахгүй нэмэгдэнэ", "Орох", Callable(), _extra())
	else:
		var chn := ContentLoader.chapter(subject, nx["c"])
		build_sheet("Дараагийн өрөө · " + str(chn.get("semester", "")), "%s · Өрөө %d" % [chn.get("name", ""), nx["r"]], "Орох",
			func(): _go_building(nx["c"]), _extra())
	if restore.get("chapter_done", false):
		main.toast("%s бүрэн сэргэлээ! Гүүр засагдаж байна." % ContentLoader.chapter(subject, restore["c"]).get("name", ""), 3.2)


func _start_pos() -> Vector3:
	var p: Vector3 = _doors[_cur] + Vector3(1, 0, 1).normalized() * 1.8
	return Vector3(p.x, floor_y, p.z)


func _player_ready() -> void:
	player.rotation.y = -3.0 * PI / 4.0


func _extra() -> Array:
	return []   # deed kart tsever: "Миний дүр" ≡ menu-d bii


# ---------- animation ----------

func _pop(b: Node3D) -> void:
	b.scale = Vector3(0.05, 0.05, 0.05)
	var tw := create_tween()
	tw.tween_interval(0.4)
	tw.tween_property(b, "scale", Vector3.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var sp := CPUParticles3D.new()
	var m := SphereMesh.new()
	m.radius = 0.12
	m.height = 0.24
	m.radial_segments = 6
	m.rings = 3
	sp.mesh = m
	sp.material_override = LP.mat(Color("#ffd54a"))
	sp.amount = 28
	sp.one_shot = true
	sp.explosiveness = 0.9
	sp.lifetime = 1.4
	sp.direction = Vector3.UP
	sp.spread = 60
	sp.initial_velocity_min = 4
	sp.initial_velocity_max = 7
	sp.gravity = Vector3(0, -9, 0)
	sp.position = b.position + Vector3(0, 2.5, 0)
	world.add_child(sp)
	sp.emitting = true


func _repair_anim(br: Node3D) -> void:
	# dund hesgiin havtanguud neg negeer garch irne
	var mids: Array = []
	for ch in br.get_children():
		if ch.has_meta("t") and ch.get_meta("t") > 0.22 and ch.get_meta("t") < 0.78:
			ch.visible = false
			mids.append(ch)
	var tw := create_tween()
	tw.tween_interval(1.2)
	for p in mids:
		tw.tween_callback(func(): p.visible = true)
		tw.tween_interval(0.08)


# ---------- yavah ----------

## Joystick: zuvhun neegdsen araliin deer (barilgiin dotor bish) esvel zasagdsan guur deer
func _can_walk(p: Vector3) -> bool:
	for i in _centers.size():
		var c: Vector3 = _centers[i]
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		if d < R - 0.45 and _reachable(i):
			return d > 3.4   # barilgiin dotor orohgui
	for k in _bridges.size():
		if not _reachable(k + 1):
			continue
		var a: Vector3 = _bridges[k]["a"]
		var b: Vector3 = _bridges[k]["b"]
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var ap := Vector2(p.x - a.x, p.z - a.z)
		var t := clampf(ap.dot(ab) / ab.length_squared(), -0.15, 1.15)
		if (ap - ab * t).length() < 0.6:
			return true
	return false


## Haalga oirhon baihad tovch gargahgui: haalga uuruu neegdeed shuud orno (_tick)
func _nearby() -> Dictionary:
	return {}


func _tick(delta: float) -> void:
	_lock_t = maxf(0.0, _lock_t - delta)
	if player:
		var i := _island_at(player.position)
		if i >= 0:
			_cur = i
		# haalga ruu ochvol avtomataar neegdeed orno
		if not _entering:
			for d in _doors.size():
				if player.position.distance_to(_doors[d]) < 1.0:
					if _reachable(d) and ContentLoader.room_count(subject, d + 1) > 0:
						_enter(d)
					elif _lock_t <= 0.0:
						_lock_t = 3.0
						main.toast("Түгжээтэй. Өмнөх бүлгээ дуусгахад нээгдэнэ.")
					break


## Haalga: barilgiin urd talin modon haalga + deer ni gerel. Nugas ni zuun talaa
func _make_door(at: Vector3, open: bool) -> Node3D:
	var fwd := Vector3(1, 0, 1).normalized()
	var side := Vector3(1, 0, -1).normalized()
	var base := at - fwd * 0.1 + Vector3(0, -0.5, 0) + Vector3(0, floor_y, 0)
	var frame := Node3D.new()
	frame.position = base
	frame.rotation.y = PI / 4
	world.add_child(frame)
	var fc := Color("#3b3f45")
	frame.add_child(LP.box(Vector3(0.12, 2.35, 0.16), fc, Vector3(-0.66, 1.17, 0)))
	frame.add_child(LP.box(Vector3(0.12, 2.35, 0.16), fc, Vector3(0.66, 1.17, 0)))
	frame.add_child(LP.box(Vector3(1.44, 0.14, 0.16), fc, Vector3(0, 2.36, 0)))
	var lamp := LP.box(Vector3(0.5, 0.06, 0.1), Color.WHITE, Vector3(0, 2.52, 0.06))
	lamp.material_override = SCN.glow_mat(Color("#ffd27a") if open else Color("#8a929c"), 2.0 if open else 0.3)
	frame.add_child(lamp)
	# nugas: zuun bagana deer, haalganii hawtan baruun tiish sungana
	var hinge := Node3D.new()
	hinge.position = Vector3(-0.6, 0, 0)
	frame.add_child(hinge)
	hinge.add_child(LP.box(Vector3(1.2, 2.25, 0.07), Color("#6b4a2e") if open else Color("#5a5e64"), Vector3(0.6, 1.13, 0)))
	var glass := LP.box(Vector3(0.7, 0.9, 0.075), Color.WHITE, Vector3(0.6, 1.55, 0))
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.75, 0.88, 1.0, 0.55)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.roughness = 0.1
	glass.material_override = gm
	hinge.add_child(glass)
	hinge.add_child(LP.box(Vector3(0.05, 0.22, 0.12), Color("#c9ccd1"), Vector3(1.05, 1.05, 0.06)))
	var _unused := side
	return hinge


## Haalga neegdeh -> dur dotogsh alhana -> delgets bvdgerch lab ruu
func _enter(i: int) -> void:
	_entering = true
	var hinge: Node3D = _door_nodes[i]
	var fwd := Vector3(1, 0, 1).normalized()
	var inside: Vector3 = _doors[i] - fwd * 1.4
	_target = Vector3(inside.x, floor_y, inside.z)
	_arrive = Callable()
	var tw := create_tween()
	tw.tween_property(hinge, "rotation:y", -1.75, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fade := ColorRect.new()
	fade.color = Color(0.03, 0.05, 0.08, 0.0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fade)
	var tw2 := create_tween()
	tw2.tween_interval(0.3)
	tw2.tween_property(fade, "color:a", 1.0, 0.4)
	tw2.tween_callback(func(): main.show_screen("lab", {"subject": subject, "c": i + 1}))

func _island_at(hit: Vector3) -> int:
	for i in _centers.size():
		var c: Vector3 = _centers[i]
		if Vector2(hit.x - c.x, hit.z - c.z).length() < R:
			return i
	return -1


func _reachable(i: int) -> bool:
	return GameState.chapter_unlocked(subject, i + 1)


## cur aralaas i aral hurtel guureer damjih tseguud
func _route(i: int, final: Vector3) -> Array:
	var pts: Array = []
	var k := _cur
	while k != i:
		var step := 1 if i > k else -1
		var br: Dictionary = _bridges[min(k, k + step)]
		if step > 0:
			pts.append(br["a"])
			pts.append(br["b"])
		else:
			pts.append(br["b"])
			pts.append(br["a"])
		k += step
	pts.append(final)
	return pts


func _follow_path(pts: Array, cb: Callable = Callable()) -> void:
	_path = pts.duplicate()
	_path_cb = cb
	_next_point()


func _next_point() -> void:
	if _path.is_empty():
		if _path_cb.is_valid():
			var cb := _path_cb
			_path_cb = Callable()
			cb.call()
		return
	var p: Vector3 = _path.pop_front()
	var i := _island_at(p)
	walk_to(p, func():
		if i >= 0:
			_cur = i
		_next_point())


func _on_tap(hit: Vector3) -> void:
	var i := _island_at(hit)
	if i < 0:
		return
	if not _reachable(i):
		main.toast("Өмнөх бүлгээ дуусгахад гүүр засагдаж энэ арал нээгдэнэ.")
		return
	# barilga deer darsan uu?
	if Vector2(hit.x - _centers[i].x, hit.z - _centers[i].z).length() < 3.6:
		_go_building(i + 1)
		return
	_follow_path(_route(i, hit))


func _go_building(c: int) -> void:
	var i := c - 1
	if ContentLoader.room_count(subject, c) == 0:
		main.toast("Энэ бүлгийн өрөөнүүд бэлдэгдэж байна.")
		return
	if not _reachable(i):
		main.toast("Өмнөх бүлгээ дуусгахад гүүр засагдаж энэ лаборатори нээгдэнэ.")
		return
	_follow_path(_route(i, _doors[i]), func(): if not _entering: _enter(i))
