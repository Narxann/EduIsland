extends WorldScreen
## Neg bulgiin laboratori (barilgiin dotor). Shiree = uruu (station).
## Dur station ruu yavj ochood tuhain uruunii togloom (MiniGame) ehelne.
## Shugaman: umnuh station-oo duusgaagui bol daraagiin ni tsoojtoi.

var subject := ""
var c := 1
var _spos: Array = []
var _rooms: Array = []    # stants deer hiih uruunuud (gadaa uruu-g algasna)

const W := 14.0
const D := 15.0


## Orchin laboratori: baraan-tsenher, LED gerel, glow (concept zurag 3)
func _env_ready(env: Environment) -> void:
	vp.transparent_bg = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#141b26")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#a9bad3")
	env.ambient_light_energy = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.1


func _build_world() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	var isl := ContentLoader.get_island(subject)
	var ch := ContentLoader.chapter(subject, c)
	var n := ContentLoader.room_count(subject, c)
	joystick_mode = true
	speed = 3.6
	chase_offset = Vector3(0, 3.9, 5.6)
	look_h = 1.7
	cam_size = 13.5
	cam.size = cam_size
	cam_center = Vector3(0, 0, 1.2)
	cam_offset = Vector3(11, 13, 11)
	floor_y = 0.0
	rect = Rect2(-W / 2 + 0.6, -D / 2 + 0.6, W - 1.2, D - 1.2)

	main.set_top(ch.get("name", ""), "Судалгааны станц · %d / %d" % [GameState.chapter_done_rooms(subject, c), n],
		_leave)

	var accent := Color(isl.get("color", "#2f6fde"))
	var led := Color("#3d8bff")
	# shal: guyalgatai saaral havtan
	world.add_child(LP.box(Vector3(W, 0.3, D + 8), Color("#4a515b"), Vector3(0, -0.15, 4)))
	for i in range(-6, 7):
		world.add_child(LP.box(Vector3(0.03, 0.01, D), Color("#474d56"), Vector3(i * 1.1, 0.005, 0)))
	for j in range(-5, 6):
		world.add_child(LP.box(Vector3(W, 0.01, 0.03), Color("#474d56"), Vector3(0, 0.006, j * 1.1)))
	# hana: tsagaan, doodoh LED zuraas
	world.add_child(LP.box(Vector3(W, 4.6, 0.3), Color("#2b3442"), Vector3(0, 2.3, -D / 2)))
	world.add_child(LP.box(Vector3(0.3, 4.6, D), Color("#323b4a"), Vector3(-W / 2, 2.3, 0)))
	world.add_child(LP.box(Vector3(0.3, 4.6, D), Color("#323b4a"), Vector3(W / 2, 2.3, 0)))
	for wpos in [[Vector3(0, 0.25, -D / 2 + 0.17), Vector3(W, 0.06, 0.04)], [Vector3(-W / 2 + 0.17, 0.25, 0), Vector3(0.04, 0.06, D)], [Vector3(W / 2 - 0.17, 0.25, 0), Vector3(0.04, 0.06, D)]]:
		var l := LP.box(wpos[1], led, wpos[0])
		l.material_override = SCN.glow_mat(led, 3.0)
		world.add_child(l)
	# zuun hana: tom tsonh (gadaa tenger)
	for k in 3:
		var wz := -4.5 + k * 3.0
		var pane := LP.box(Vector3(0.05, 2.6, 2.5), Color.WHITE, Vector3(-W / 2 + 0.17, 2.4, wz))
		pane.material_override = SCN.glow_mat(Color("#bfe0ff"), 0.9)
		world.add_child(pane)
		world.add_child(LP.box(Vector3(0.12, 2.8, 0.12), Color("#2b313a"), Vector3(-W / 2 + 0.2, 2.4, wz + 1.3)))
	# hologram delgets (hurdnii grafik)
	var holo := LP.box(Vector3(4.6, 2.4, 0.05), Color.WHITE, Vector3(1.6, 2.7, -D / 2 + 0.2))
	var hm := SCN.glow_mat(Color("#1d5fd8"), 1.2)
	hm.albedo_color = Color(0.12, 0.35, 0.85, 0.75)
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	holo.material_override = hm
	world.add_child(holo)
	var hl := LP.label(_holo_text(), 34, Color("#d9ecff"))
	hl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	hl.outline_size = 0
	hl.position = Vector3(1.6, 3.55, -D / 2 + 0.25)
	world.add_child(hl)
	# grafik shugam
	var g1 := LP.box(Vector3(2.6, 0.05, 0.02), Color.WHITE, Vector3(1.4, 2.6, -D / 2 + 0.25))
	g1.rotation.z = 0.5
	g1.material_override = SCN.glow_mat(Color("#7fd2ff"), 2.5)
	world.add_child(g1)
	for ax in [[Vector3(0.0, 2.35, -D / 2 + 0.24), Vector3(3.2, 0.03, 0.02)], [Vector3(-1.5, 2.85, -D / 2 + 0.24), Vector3(0.03, 1.1, 0.02)]]:
		var a_ := LP.box(ax[1], Color.WHITE, ax[0] + Vector3(1.6, 0, 0))
		a_.material_override = SCN.glow_mat(Color("#cfe6ff"), 1.5)
		world.add_child(a_)
	# deed gerel (taazny LED zuraas)
	for x in [-3.8, 0.0, 3.8]:
		var strip := LP.box(Vector3(2.2, 0.06, 0.25), Color.WHITE, Vector3(x, 4.4, -3.0))
		strip.material_override = SCN.glow_mat(Color("#eaf3ff"), 2.0)
		world.add_child(strip)
		var om := OmniLight3D.new()
		om.light_color = Color("#dce9ff")
		om.light_energy = 1.1
		om.omni_range = 6.0
		om.position = Vector3(x, 3.6, -2.6)
		world.add_child(om)
	# ugaalga, tavtsan (baruun hana)
	world.add_child(KIT.make("space/cargo_A", Vector3(W / 2 - 0.8, 0, 2.5), 1.6, -90))
	world.add_child(KIT.make("space/containers_A", Vector3(W / 2 - 0.8, 0.84, 2.5), 1.6, -90))
	world.add_child(KIT.make("city/bush", Vector3(-W / 2 + 0.8, 0, D / 2 - 1.0), 3.0))

	# station-uud (uruu): baraan saaral shiree, tsagaan deed tal, tsenher LED
	var od := ContentLoader.outdoor_room(subject, c)
	for rr in range(1, n + 1):
		if rr != od:
			_rooms.append(rr)
	for i in _rooms.size():
		var r: int = _rooms[i]
		var p := Vector3((i - (_rooms.size() - 1) / 2.0) * 3.8, 0, -3.4)
		_spos.append(p)
		var done: bool = GameState.room_state(subject, c, r)["done"]
		var open := GameState.room_unlocked(subject, c, r)
		var top := Color("#2c8a4f") if done else (Color("#f2b705") if open else Color("#6b727c"))
		world.add_child(LP.box(Vector3(2.6, 0.95, 1.3), Color("#3a414b"), p + Vector3(0, 0.5, 0)))
		world.add_child(LP.box(Vector3(2.75, 0.1, 1.45), Color("#eef1f4"), p + Vector3(0, 1.02, 0)))
		var strip := LP.box(Vector3(2.62, 0.05, 0.03), Color.WHITE, p + Vector3(0, 0.12, 0.67))
		strip.material_override = SCN.glow_mat(led if open else Color("#55606e"), 3.0 if open else 0.4)
		world.add_child(strip)
		var num := LP.label(str(r), 64, Color("#d9e4f2"))
		num.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		num.no_depth_test = false
		num.outline_size = 0
		num.position = p + Vector3(-0.9, 0.6, 0.66)
		world.add_child(num)
		_equipment(p + Vector3(0, 1.07, 0), open, r)
		# tuluviin dugui shal deer
		var ring := LP.cyl(0.55, 0.55, 0.03, 20, top, p + Vector3(0, 0.02, 1.35))
		ring.material_override = SCN.glow_mat(top, 0.8)
		world.add_child(ring)
		var room := ContentLoader.get_room(subject, c, r)
		var st := "✓" if done else ("" if open else "түгжээтэй")
		var lab := LP.label("%d · %s\n%s" % [r, room.get("title", ""), st], 22, Color.WHITE if open else Color("#c3ccd8"))
		lab.outline_modulate = Color(0.06, 0.1, 0.17, 0.9)
		lab.outline_size = 14
		lab.fixed_size = true        # kamer oirhon baisan ch delgets deer ijil hemjeetei
		lab.pixel_size = 0.0008
		lab.position = p + Vector3(0, 2.2, 0)
		world.add_child(lab)

	var nx := _next_in_chapter()
	if nx > 0 and nx == od:
		build_sheet("Эхлээд гадаа", "%s · %s" % [ch.get("zone", {}).get("name", ""), ContentLoader.get_room(subject, c, nx).get("title", "")], "Гарах",
			_leave)
	elif nx > 0:
		set_pin(_spos[_rooms.find(nx)] + Vector3(-0.8, 1.9, 0.3))
		build_sheet("Дараагийн өрөө", "Өрөө %d · %s" % [nx, ContentLoader.get_room(subject, c, nx).get("title", "")], "Орох",
			func(): _go_station(nx))
	else:
		build_sheet("Энэ бүлэг дууслаа", "Арал руу буцаж дараагийн бүс рүү оч", "Арал руу",
			func(): main.open_island(subject))


## Joystick: shal deer, shireenii dotor bish
func _can_walk(p: Vector3) -> bool:
	if not rect.has_point(Vector2(p.x, p.z)):
		return false
	for sp in _spos:
		if absf(p.x - sp.x) < 1.6 and absf(p.z - sp.z) < 0.95:
			return false
	return true


func _nearby() -> Dictionary:
	if player == null:
		return {}
	for i in _spos.size():
		var front: Vector3 = _spos[i] + Vector3(0, 0, 1.3)
		if player.position.distance_to(front) < 1.2:
			var r: int = _rooms[i]
			if GameState.room_unlocked(subject, c, r):
				return {"text": "Дасгал эхлэх", "cb": func(): main.show_screen("room", {"subject": subject, "c": c, "r": r, "from": "lab"})}
			return {"text": "Түгжээтэй", "cb": func(): main.toast("Өмнөх дасгалаа дуусгавал энэ ширээ нээгдэнэ.")}
	if player.position.distance_to(_start_pos()) < 1.0:
		return {"text": "Гарах", "cb": _leave}
	return {}


func _start_pos() -> Vector3:
	return Vector3(0, 0, D / 2 - 1.2)   # haalganaas orj irne


func _player_ready() -> void:
	player.rotation.y = PI   # shiree ruu harna


func _holo_text() -> String:
	match "%s_%d" % [subject, c]:
		"physics_1": return "v = s / t"
		"physics_2": return "Q = c·m·Δt"
		"physics_3": return "I = U / R"
		"math_1": return "x + 3 = 7"
		"math_2": return "a : b = c : d"
		"math_3": return "S = a·h / 2"
	return ""


## Shiree deerh bagaj: buleg buriin sedev (concept: nalu havtgai, kolb, helhee)
func _equipment(at: Vector3, open: bool, r: int) -> void:
	var g := Node3D.new()
	g.position = at
	world.add_child(g)
	match "%s_%d" % [subject, c]:
		"physics_1":
			var ramp := LP.box(Vector3(1.8, 0.06, 0.3), Color("#b98a52"), Vector3(-0.2, 0.32, 0))
			ramp.rotation.z = 0.33
			g.add_child(ramp)
			g.add_child(LP.box(Vector3(0.12, 0.6, 0.3), Color("#8a6a42"), Vector3(-1.0, 0.3, 0)))
			g.add_child(LP.sphere(0.09, Color("#c9ced6"), Vector3(-0.95, 0.72, 0), 10))
			g.add_child(LP.box(Vector3(0.28, 0.06, 0.22), Color("#22262c"), Vector3(0.95, 0.03, 0.25)))
		"physics_2":
			g.add_child(LP.cyl(0.03, 0.03, 0.9, 6, Color("#8a9099"), Vector3(-0.3, 0.45, -0.2)))
			g.add_child(LP.cyl(0.16, 0.16, 0.06, 12, Color("#8a9099"), Vector3(0, 0.55, 0)))
			var bk := LP.cyl(0.14, 0.12, 0.3, 12, Color("#cfeaf5"), Vector3(0, 0.74, 0))
			g.add_child(bk)
			g.add_child(LP.cyl(0.1, 0.12, 0.2, 10, Color("#3a3f47"), Vector3(0, 0.1, 0)))
			if open:
				var fl := LP.sphere(0.07, Color.WHITE, Vector3(0, 0.27, 0), 8)
				fl.material_override = SCN.glow_mat(Color("#4fb3ff"), 3.0)
				g.add_child(fl)
		"physics_3":
			g.add_child(LP.box(Vector3(1.6, 0.04, 0.8), Color("#2e7d4f"), Vector3(0, 0.02, 0)))
			g.add_child(LP.box(Vector3(0.3, 0.18, 0.16), Color("#2b2f36"), Vector3(-0.5, 0.13, -0.1)))
			var bulb := LP.sphere(0.09, Color("#fff2b0"), Vector3(0.4, 0.2, -0.1), 10)
			if open:
				bulb.material_override = SCN.glow_mat(Color("#ffe58a"), 2.5)
			g.add_child(bulb)
			g.add_child(LP.box(Vector3(0.22, 0.18, 0.1), Color("#f2f2f2"), Vector3(0.0, 0.13, 0.25)))
		"math_1":
			g.add_child(LP.cyl(0.03, 0.04, 0.5, 6, Color("#c9a24a"), Vector3(0, 0.25, 0)))
			g.add_child(LP.box(Vector3(1.0, 0.04, 0.04), Color("#c9a24a"), Vector3(0, 0.5, 0)))
			for sx in [-1, 1]:
				g.add_child(LP.cyl(0.16, 0.14, 0.03, 12, Color("#c9a24a"), Vector3(0.48 * sx, 0.36, 0)))
			g.add_child(LP.box(Vector3(0.14, 0.14, 0.14), Color("#7b6cf6"), Vector3(-0.48, 0.45, 0)))
		"math_2":
			g.add_child(LP.cyl(0.1, 0.1, 0.4, 10, Color("#f2a93b"), Vector3(-0.5, 0.2, 0)))
			g.add_child(LP.cyl(0.1, 0.1, 0.4, 10, Color("#4fb6e2"), Vector3(0.5, 0.2, 0)))
			g.add_child(LP.cyl(0.16, 0.13, 0.36, 12, Color("#e8f4fb"), Vector3(0, 0.18, 0)))
		_:
			var tri := LP.cyl(0.0, 0.45, 0.04, 3, Color("#2f6fde"), Vector3(-0.1, 0.03, 0))
			g.add_child(tri)
			g.add_child(LP.box(Vector3(0.9, 0.02, 0.1), Color("#f2c94c"), Vector3(0.2, 0.02, 0.35)))
	if not open:
		SCN.gray_out(g)


func _next_in_chapter() -> int:
	for r in range(1, ContentLoader.room_count(subject, c) + 1):
		if GameState.room_unlocked(subject, c, r) and not GameState.room_state(subject, c, r)["done"]:
			return r
	return 0


func _on_tap(hit: Vector3) -> void:
	for i in _spos.size():
		var p: Vector3 = _spos[i]
		if absf(hit.x - p.x) < 1.6 and absf(hit.z - p.z) < 1.4:
			_go_station(_rooms[i])
			return
	walk_to(hit)


## Stantsaas garah: gadaa uzegdeltei buleg bol tiishee, ugui bol map
func _leave() -> void:
	if ContentLoader.outdoor_room(subject, c) > 0:
		main.show_screen("outdoor", {"subject": subject, "c": c, "from": "lab"})
	else:
		main.open_island(subject)


func _go_station(r: int) -> void:
	var p: Vector3 = _spos[_rooms.find(r)]
	if not GameState.room_unlocked(subject, c, r):
		main.toast("Өмнөх өрөөгөө дуусгавал энэ ширээ нээгдэнэ.")
		walk_to(p + Vector3(0, 0, 1.3))
		return
	walk_to(p + Vector3(0, 0, 1.3), func(): main.show_screen("room", {"subject": subject, "c": c, "r": r, "from": "lab"}))
