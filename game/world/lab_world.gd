extends WorldScreen
## Neg bulgiin laboratori (barilgiin dotor). Shiree = uruu (station).
## Dur station ruu yavj ochood tuhain uruunii togloom (MiniGame) ehelne.
## Shugaman: umnuh station-oo duusgaagui bol daraagiin ni tsoojtoi.

var subject := ""
var c := 1
var _spos: Array = []
# lab-iin stil: gadna talin barilgiin helberees hamaarna (scenery.gd campus())
#   "dome"     - Hodolgoon: dugui ajiglaltyn tsamhag -> dugui ard hana, dugui tsonh
#   "cabin"    - Dulaan: modon urlan -> modon hana/shal, tumur zuuh, tulee
#   "workshop" - Tsahilgaan: tsahilgaan stants -> beton, tumur, samb, kabel
#   "school"   - busad: engiin surguuliin lab
var style := "school"

const W := 14.0
const D := 11.0


## Orchin: bodit surguuliin fizikiin laboratori (Poly Haven CC0 texture, model).
## Tsonhoor nar orj irne, taazny gerel, terrazzo shal, tsagaan hana.
func _env_ready(env: Environment) -> void:
	vp.transparent_bg = false
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#cfd6dc")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e6e9ee")
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.9
	env.glow_enabled = false
	env.fog_enabled = false
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.06


func _build_world() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	var ch := ContentLoader.chapter(subject, c)
	var n := ContentLoader.room_count(subject, c)
	joystick_mode = true
	speed = 3.6
	chase_offset = Vector3(0, 3.4, 5.2)
	look_h = 1.4
	cam_size = 13.5
	cam.size = cam_size
	cam_center = Vector3(0, 0, 1.2)
	cam_offset = Vector3(11, 13, 11)
	floor_y = 0.0
	rect = Rect2(-W / 2 + 0.6, -D / 2 + 0.6, W - 1.2, D - 1.2)

	style = {"physics_1": "dome", "physics_2": "cabin", "physics_3": "workshop"}.get("%s_%d" % [subject, c], "school")
	main.set_top(ch.get("name", ""), "Лаборатори · %d / %d" % [GameState.chapter_done_rooms(subject, c), n],
		func(): main.show_screen("island3d", {"subject": subject}))

	_room()
	_lights()
	_props()

	# station-uud (uruu): modon shuugee + baraan granit oroi, urd ni tumur sandal
	for r in range(1, n + 1):
		var i := r - 1
		var p := Vector3(-3.8 + i * 3.8, 0, -3.4)
		_spos.append(p)
		var done: bool = GameState.room_state(subject, c, r)["done"]
		var open := GameState.room_unlocked(subject, c, r)
		var top := Color("#2c8a4f") if done else (Color("#f2b705") if open else Color("#8a929c"))
		_bench(p)
		# shuugeenii haalganii zaag, bariul
		for k in [-0.65, 0.65]:
			world.add_child(LP.box(Vector3(0.015, 0.78, 0.01), Color("#a9adb2"), p + Vector3(k, 0.47, 0.63)))
			world.add_child(LP.box(Vector3(0.12, 0.02, 0.03), Color("#c9ccd1"), p + Vector3(k - 0.12 * sign(k), 0.78, 0.64)))
		world.add_child(PH.make("wooden_stool_01" if style == "cabin" and PH.scene("wooden_stool_01") else "metal_stool_01", p + Vector3(0.7, 0, 1.0), 0.95, 20))
		var num := LP.label(str(r), 64, Color("#2a3a55"))
		num.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		num.no_depth_test = false
		num.outline_size = 0
		num.position = p + Vector3(-0.95, 0.6, 0.64)
		world.add_child(num)
		_equipment(p + Vector3(0, 0.98, 0), open, r)
		# tuluviin dugui shal deer (namuuhan, gereltdeggui)
		var ring := LP.cyl(0.55, 0.55, 0.012, 28, top, p + Vector3(0, 0.008, 1.35))
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(top, 0.55)
		rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rm.emission_enabled = open and not done
		rm.emission = top
		rm.emission_energy_multiplier = 0.25
		ring.material_override = rm
		world.add_child(ring)
		var room := ContentLoader.get_room(subject, c, r)
		var st := "✓" if done else ("" if open else "түгжээтэй")
		var lab := LP.label("%d · %s\n%s" % [r, room.get("title", ""), st], 22, Color.WHITE if open else Color("#e2e6ec"))
		lab.outline_modulate = Color(0.06, 0.1, 0.17, 0.9)
		lab.outline_size = 14
		lab.fixed_size = true        # kamer oirhon baisan ch delgets deer ijil hemjeetei
		lab.pixel_size = 0.0008
		lab.position = p + Vector3(0, 2.2, 0)
		world.add_child(lab)

	var nx := _next_in_chapter()
	if nx > 0:
		set_pin(_spos[nx - 1] + Vector3(-0.8, 1.9, 0.3))
	if nx > 0:
		build_sheet("Дараагийн өрөө", "Өрөө %d · %s" % [nx, ContentLoader.get_room(subject, c, nx).get("title", "")], "Орох",
			func(): _go_station(nx))
	else:
		build_sheet("Энэ бүлэг дууслаа", "Арал руу буцаж дараагийн бүлэг рүү оч", "Арал руу",
			func(): main.show_screen("island3d", {"subject": subject}))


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
			var r := i + 1
			if GameState.room_unlocked(subject, c, r):
				return {"text": "Дасгал эхлэх", "cb": func(): main.show_screen("room", {"subject": subject, "c": c, "r": r, "from": "lab"})}
			return {"text": "Түгжээтэй", "cb": func(): main.toast("Өмнөх дасгалаа дуусгавал энэ ширээ нээгдэнэ.")}
	if player.position.distance_to(_start_pos()) < 1.0:
		return {"text": "Гарах", "cb": func(): main.show_screen("island3d", {"subject": subject})}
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


## Shiree deerh bagaj: buleg buriin sedev. Bodit model (Poly Haven) + engiin hairtsag
func _equipment(at: Vector3, open: bool, r: int) -> void:
	var g := Node3D.new()
	g.position = at
	world.add_child(g)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.85, 0.93, 1.0, 0.35)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic_specular = 1.0
	match "%s_%d" % [subject, c]:
		"physics_1":
			# nalu havtgai (modon), bumbug, hemjih tuuz
			var ramp := PH.box(Vector3(1.6, 0.04, 0.28), "wood_table_001", Vector3(-0.15, 0.28, 0), 0.6)
			ramp.rotation.z = 0.33
			g.add_child(ramp)
			g.add_child(PH.box(Vector3(0.1, 0.56, 0.28), "wood_table_001", Vector3(-0.88, 0.28, 0), 0.6))
			g.add_child(LP.sphere(0.07, Color("#b8bec6"), Vector3(-0.82, 0.62, 0), 12))
			g.add_child(PH.make("measuring_tape_01", Vector3(0.75, 0.0, 0.3), 1.6, 70))
			g.add_child(PH.make("clipboard", Vector3(0.95, 0.0, -0.25), 1.0, 15))
		"physics_2":
			# spirtiin den + shil kolb (tulguur deer)
			g.add_child(PH.make("bunsen_burner", Vector3(0, 0, 0), 1.3))
			g.add_child(LP.cyl(0.015, 0.015, 0.7, 6, Color("#8a9099"), Vector3(-0.28, 0.35, -0.12)))
			g.add_child(LP.box(Vector3(0.22, 0.04, 0.22), Color("#3a3f47"), Vector3(-0.28, 0.02, -0.12)))
			g.add_child(LP.cyl(0.13, 0.13, 0.012, 16, Color("#8a9099"), Vector3(0, 0.36, 0)))
			var bk := LP.cyl(0.11, 0.1, 0.22, 16, Color.WHITE, Vector3(0, 0.48, 0))
			bk.material_override = glass
			g.add_child(bk)
			var water := LP.cyl(0.095, 0.095, 0.12, 16, Color("#7fb7e6"), Vector3(0, 0.43, 0))
			g.add_child(water)
			if open:
				var fl := LP.sphere(0.035, Color.WHITE, Vector3(0, 0.24, 0), 8)
				fl.scale = Vector3(1, 2.2, 1)
				fl.material_override = SCN.glow_mat(Color("#4fa6ff"), 2.5)
				g.add_child(fl)
		"physics_3":
			# helhee: tseeten haltsag, chiidengiin bulb
			g.add_child(PH.make("circuit_board", Vector3(-0.2, 0, 0), 1.6))
			var bulb := PH.make("lightbulb_01", Vector3(0.55, 0.0, -0.1), 2.2)
			g.add_child(bulb)
			if open:
				var lit := OmniLight3D.new()
				lit.light_color = Color("#ffe2a0")
				lit.light_energy = 0.6
				lit.omni_range = 1.2
				lit.position = Vector3(0.55, 0.25, -0.1)
				g.add_child(lit)
			g.add_child(LP.box(Vector3(0.22, 0.14, 0.1), Color("#2b2f36"), Vector3(0.1, 0.07, 0.3)))
		"math_1":
			g.add_child(LP.cyl(0.03, 0.04, 0.5, 6, Color("#c9a24a"), Vector3(0, 0.25, 0)))
			g.add_child(LP.box(Vector3(1.0, 0.04, 0.04), Color("#c9a24a"), Vector3(0, 0.5, 0)))
			for sx in [-1, 1]:
				g.add_child(LP.cyl(0.16, 0.14, 0.03, 12, Color("#c9a24a"), Vector3(0.48 * sx, 0.36, 0)))
			g.add_child(LP.box(Vector3(0.14, 0.14, 0.14), Color("#7b6cf6"), Vector3(-0.48, 0.45, 0)))
		"math_2":
			g.add_child(LP.cyl(0.1, 0.1, 0.4, 10, Color("#f2a93b"), Vector3(-0.5, 0.2, 0)))
			g.add_child(LP.cyl(0.1, 0.1, 0.4, 10, Color("#4fb6e2"), Vector3(0.5, 0.2, 0)))
			var jug := LP.cyl(0.16, 0.13, 0.36, 12, Color.WHITE, Vector3(0, 0.18, 0))
			jug.material_override = glass
			g.add_child(jug)
		_:
			g.add_child(LP.cyl(0.0, 0.45, 0.04, 3, Color("#2f6fde"), Vector3(-0.1, 0.03, 0)))
			g.add_child(LP.box(Vector3(0.9, 0.02, 0.1), Color("#f2c94c"), Vector3(0.2, 0.02, 0.35)))
	if not open:
		SCN.gray_out(g)


## Engiin ungutei material (budag, epoxy, metall)
func _solid(size: Vector3, col: Color, pos: Vector3, rough := 0.6, metal := 0.0) -> MeshInstance3D:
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


## Lab-iin shiree: stil-ees hamaarch material uur
func _bench(p: Vector3) -> void:
	match style:
		"cabin":
			world.add_child(PH.box(Vector3(2.6, 0.9, 1.25), "wood_cabinet_worn_long", p + Vector3(0, 0.45, 0), 1.0, Color(0.85, 0.8, 0.75)))
			world.add_child(PH.box(Vector3(2.75, 0.08, 1.4), "wood_table_001", p + Vector3(0, 0.94, 0), 0.8, Color(1.1, 1.0, 0.95)))
		"workshop":
			world.add_child(_solid(Vector3(2.6, 0.9, 1.25), Color("#5d666f"), p + Vector3(0, 0.45, 0), 0.45, 0.6))
			world.add_child(_solid(Vector3(2.75, 0.06, 1.4), Color("#2d4b3c"), p + Vector3(0, 0.95, 0), 0.9))
			world.add_child(_solid(Vector3(2.75, 0.03, 0.06), Color("#f2b705"), p + Vector3(0, 0.12, 0.64), 0.6))
		_:
			world.add_child(_solid(Vector3(2.6, 0.92, 1.25), Color("#d9dcdf"), p + Vector3(0, 0.46, 0), 0.7))
			world.add_child(_solid(Vector3(2.75, 0.06, 1.4), Color("#1c1e21"), p + Vector3(0, 0.95, 0), 0.25))


## Shal: tom havtan, tom zaagtai (alag biish, gyalalzahgui)
func _floor(col: Color, seam: Color, tile: float, rough := 0.75) -> void:
	world.add_child(_solid(Vector3(W, 0.3, D + 8), col, Vector3(0, -0.15, 4), rough))
	var nx := int(W / tile)
	for i in range(-nx / 2, nx / 2 + 1):
		world.add_child(_solid(Vector3(0.025, 0.005, D + 8), seam, Vector3(i * tile, 0.003, 4), 0.9))
	for j in range(int(-D / 2 / tile), int((D / 2 + 8) / tile) + 1):
		world.add_child(_solid(Vector3(W, 0.005, 0.025), seam, Vector3(0, 0.004, j * tile), 0.9))


func _sky_mat() -> StandardMaterial3D:
	var sky := StandardMaterial3D.new()
	sky.albedo_color = Color("#dfefff")
	sky.emission_enabled = true
	sky.emission = Color("#cfe6ff")
	sky.emission_energy_multiplier = 1.4
	return sky


## Uruu: shal, hana, tsonh - barilgiin helbereer
func _room() -> void:
	match style:
		"cabin":
			_room_cabin()
			return
		"workshop":
			_room_workshop()
			return
	# school / dome: saaral vinil havtan shal
	_floor(Color("#9aa1a6"), Color("#7f868b"), 1.2, 0.6)
	var wall := Color(0.95, 0.94, 0.9)
	if style == "dome":
		# ard tal hagas dugui hana (gadna talin bombogor barilga shig) + dugui tsonh
		var rr := W / 2
		var seg := 14
		for k in seg:
			var a0 := PI + PI * k / seg
			var a1 := PI + PI * (k + 1) / seg
			var mid := (a0 + a1) / 2
			var pos := Vector3(cos(mid) * rr, 2.3, sin(mid) * rr * 0.75 - 0.5)
			var wp := PH.box(Vector3(rr * PI / seg * 1.05, 4.6, 0.3), "white_plaster_02", pos, 2.5, wall)
			wp.rotation.y = -mid - PI / 2
			world.add_child(wp)
			if k % 3 == 1:
				var port := LP.cyl(0.45, 0.45, 0.06, 20, Color.WHITE, pos + Vector3(cos(mid), 0.6, sin(mid) * 0.75) * -0.17 + Vector3(0, 0.6, 0))
				port.rotation = Vector3(PI / 2, -mid - PI / 2, 0)
				port.material_override = _sky_mat()
				world.add_child(port)
		world.add_child(PH.box(Vector3(0.3, 4.6, D / 2 + 1), "white_plaster_02", Vector3(-W / 2, 2.3, D / 4), 2.5, wall))
		world.add_child(PH.box(Vector3(0.3, 4.6, D / 2 + 1), "white_plaster_02", Vector3(W / 2, 2.3, D / 4), 2.5, wall))
		return
	world.add_child(PH.box(Vector3(W, 4.6, 0.3), "white_plaster_02", Vector3(0, 2.3, -D / 2), 2.5, wall))
	world.add_child(PH.box(Vector3(0.3, 4.6, D), "white_plaster_02", Vector3(-W / 2, 2.3, 0), 2.5, wall))
	world.add_child(PH.box(Vector3(0.3, 4.6, D), "white_plaster_02", Vector3(W / 2, 2.3, 0), 2.5, wall))
	# hanan dood heseg: saaral-nogoon budag (surguuliin hana shig)
	var dado := Color("#7d8f86")
	world.add_child(LP.box(Vector3(W, 1.1, 0.02), dado, Vector3(0, 0.55, -D / 2 + 0.16)))
	world.add_child(LP.box(Vector3(0.02, 1.1, D), dado, Vector3(W / 2 - 0.16, 0.55, 0)))
	world.add_child(LP.box(Vector3(0.02, 1.1, D), dado, Vector3(-W / 2 + 0.16, 0.55, 0)))
	# zuun hana: 3 tom tsonh
	for k in 3:
		var wz := -4.0 + k * 3.0
		var pane := LP.box(Vector3(0.04, 2.4, 2.4), Color.WHITE, Vector3(-W / 2 + 0.17, 2.35, wz))
		pane.material_override = _sky_mat()
		world.add_child(pane)
		var frame := Color("#e9ecef")
		for fz in [-1.2, 0.0, 1.2]:
			world.add_child(LP.box(Vector3(0.1, 2.5, 0.07), frame, Vector3(-W / 2 + 0.2, 2.35, wz + fz)))
		for fy in [1.15, 2.35, 3.55]:
			world.add_child(LP.box(Vector3(0.1, 0.07, 2.45), frame, Vector3(-W / 2 + 0.2, fy, wz)))


## Dulaan: modon urlan (gadna talaasaa modon barilga, yandantai)
func _room_cabin() -> void:
	world.add_child(PH.box(Vector3(W, 0.3, D + 8), "wood_cabinet_worn_long", Vector3(0, -0.15, 4), 1.6, Color(0.62, 0.55, 0.5)))
	var plank := Color(0.9, 0.82, 0.72)
	world.add_child(PH.box(Vector3(W, 4.2, 0.3), "wood_cabinet_worn_long", Vector3(0, 2.1, -D / 2), 1.4, plank))
	world.add_child(PH.box(Vector3(0.3, 4.2, D), "wood_cabinet_worn_long", Vector3(-W / 2, 2.1, 0), 1.4, plank))
	world.add_child(PH.box(Vector3(0.3, 4.2, D), "wood_cabinet_worn_long", Vector3(W / 2, 2.1, 0), 1.4, plank))
	# hanan dagu bagana, deed dam (log)
	for x in [-W / 2 + 0.25, -2.0, 2.0, W / 2 - 0.25]:
		world.add_child(PH.box(Vector3(0.28, 4.2, 0.28), "wood_table_001", Vector3(x, 2.1, -D / 2 + 0.25), 1.0))
	world.add_child(PH.box(Vector3(W, 0.3, 0.3), "wood_table_001", Vector3(0, 4.1, -D / 2 + 0.25), 1.0))
	# jijig tsonhnuud (uvliin tsasan gadaa)
	for k in 2:
		var wz := -2.5 + k * 4.0
		var pane := LP.box(Vector3(0.04, 1.2, 1.4), Color.WHITE, Vector3(-W / 2 + 0.17, 2.3, wz))
		pane.material_override = _sky_mat()
		world.add_child(pane)
		for fz in [-0.7, 0.0, 0.7]:
			world.add_child(LP.box(Vector3(0.1, 1.3, 0.08), Color("#5a3f2a"), Vector3(-W / 2 + 0.2, 2.3, wz + fz)))
		for fy in [1.7, 2.3, 2.9]:
			world.add_child(LP.box(Vector3(0.1, 0.08, 1.45), Color("#5a3f2a"), Vector3(-W / 2 + 0.2, fy, wz)))


## Tsahilgaan: beton hana, budsan beton shal, sharga anhaaruulgyn zuraas
func _room_workshop() -> void:
	_floor(Color("#5b6166"), Color("#4c5257"), 2.0, 0.7)
	for x in [-W / 2 + 0.8, W / 2 - 0.8]:
		world.add_child(_solid(Vector3(0.1, 0.01, D), Color("#e0b21f"), Vector3(x, 0.006, 0), 0.6))
	var con := Color(0.78, 0.79, 0.8)
	world.add_child(PH.box(Vector3(W, 4.6, 0.3), "white_plaster_02", Vector3(0, 2.3, -D / 2), 2.0, con))
	world.add_child(PH.box(Vector3(0.3, 4.6, D), "white_plaster_02", Vector3(-W / 2, 2.3, 0), 2.0, con))
	world.add_child(PH.box(Vector3(0.3, 4.6, D), "white_plaster_02", Vector3(W / 2, 2.3, 0), 2.0, con))
	# hanan dagu kabeliin tavtsan, hoolói
	for y in [3.6, 3.75]:
		world.add_child(_solid(Vector3(W - 0.4, 0.05, 0.25), Color("#8d949a"), Vector3(0, y, -D / 2 + 0.3), 0.4, 0.8))
	for k in 4:
		world.add_child(_solid(Vector3(W - 0.4, 0.04, 0.04), [Color("#c0392b"), Color("#2c3e50"), Color("#e0b21f"), Color("#27ae60")][k], Vector3(0, 3.65, -D / 2 + 0.22 + k * 0.05), 0.5))
	# zuun hanan deed tsonh (urt narii)
	var pane := LP.box(Vector3(0.04, 0.8, D - 2), Color.WHITE, Vector3(-W / 2 + 0.17, 3.7, 0))
	pane.material_override = _sky_mat()
	world.add_child(pane)


## Gerel: tsonhoor orj irsen nar (suudertei) + taazny lamp
func _lights() -> void:
	# WorldScreen-ii undsen nariig hasna (hoyor nar bol hetsuu tod)
	for n_ in world.get_children():
		if n_ is DirectionalLight3D:
			n_.queue_free()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -115, 0)
	sun.light_color = Color("#fff1dc")
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 25.0
	world.add_child(sun)
	if style == "cabin":
		# dulaan shar gerel: deegur kerosin dennuu, zuuhnii gal
		sun.light_energy = 0.15
		for x in [-3.8, 0.0, 3.8]:
			world.add_child(PH.make("Lantern_01", Vector3(x, 3.4, -2.0), 1.2))
			var lo := OmniLight3D.new()
			lo.light_color = Color("#ffc27a")
			lo.light_energy = 0.7
			lo.omni_range = 6.0
			lo.position = Vector3(x, 3.2, -1.6)
			world.add_child(lo)
		return
	for x in [-3.8, 0.0, 3.8]:
		for z in [-3.0, 1.5]:
			var fl := PH.make("mounted_fluorescent_lights", Vector3(x, 4.55, z), 2.2)
			for m in fl.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			world.add_child(fl)
		var om := OmniLight3D.new()
		om.light_color = Color("#f4f7ff")
		om.light_energy = 0.6
		om.omni_range = 7.0
		om.position = Vector3(x, 3.9, -1.0)
		world.add_child(om)


## Tavilga, chimeglel: shohoin samboor, tsag, shuugee, nomiin tavyur, urgamal, mikroskop
func _props() -> void:
	match style:
		"cabin":
			_props_cabin()
		"workshop":
			_props_workshop()
	_board()
	if style == "school" or style == "dome":
		_props_school()
	# hana, tsonhnii suuder shal deer surjilt uusgedeg tul suuder unagaahgui
	for n_ in world.get_children():
		if n_ is MeshInstance3D and (n_ as MeshInstance3D).position.y > 1.0:
			(n_ as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ard hana: nogoon samboor + tomyo (shohoor bichsen shig)
func _board() -> void:
	var bz := -D / 2 + 0.17 + (0.2 if style == "cabin" else 0.0)
	var bx := 1.2
	if style == "dome":
		bz = -W / 2 * 0.75 - 0.5 + 0.45
		bx = 0.0
	world.add_child(_solid(Vector3(4.2, 1.6, 0.04), Color("#23392f"), Vector3(bx, 2.45, bz), 0.85))
	for fr in [[Vector3(4.3, 0.06, 0.06), Vector3(bx, 3.27, bz + 0.02)], [Vector3(4.3, 0.06, 0.06), Vector3(bx, 1.63, bz + 0.02)], [Vector3(0.06, 1.7, 0.06), Vector3(bx - 2.15, 2.45, bz + 0.02)], [Vector3(0.06, 1.7, 0.06), Vector3(bx + 2.15, 2.45, bz + 0.02)]]:
		world.add_child(_solid(fr[0], Color("#b8bcc1"), fr[1], 0.35, 0.8))
	world.add_child(_solid(Vector3(4.2, 0.04, 0.12), Color("#b8bcc1"), Vector3(bx, 1.6, bz + 0.07), 0.35, 0.8))
	var hl := LP.label(_holo_text(), 64, Color("#eeeee4"))
	hl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	hl.outline_size = 0
	hl.no_depth_test = false
	hl.pixel_size = 0.006
	hl.position = Vector3(bx, 2.55, bz + 0.03)
	world.add_child(hl)


func _props_school() -> void:
	world.add_child(PH.make("standing_chalkboard_01", Vector3(-W / 2 + 1.0, 0, D / 2 - 2.6), 1.0, 70))
	if style != "dome":
		world.add_child(PH.make("wall_clock", Vector3(-2.6, 3.4, -D / 2 + 0.18), 1.6))
	# baruun hana: shuugee, nomiin tavyur, deer ni nom
	world.add_child(PH.make("drawer_cabinet", Vector3(W / 2 - 0.45, 0, 1.2), 1.0, -90))
	world.add_child(PH.make("wooden_bookshelf_worn", Vector3(W / 2 - 0.45, 0, 3.6), 1.0, -90))
	for b in 6:
		world.add_child(PH.make("book_encyclopedia_set_01", Vector3(W / 2 - 0.5, 1.32, 3.1 + b * 0.09), 1.4, -90))
	# baruun buland: mikroskop, shireenii lamp jijig shiree deer
	var tz := -D / 2 + 0.7 if style != "dome" else 0.6
	world.add_child(_solid(Vector3(0.8, 0.9, 1.8), Color("#d9dcdf"), Vector3(W / 2 - 0.55, 0.45, tz + 0.6), 0.7))
	world.add_child(_solid(Vector3(0.9, 0.05, 1.9), Color("#1c1e21"), Vector3(W / 2 - 0.55, 0.92, tz + 0.6), 0.25))
	world.add_child(PH.make("industrial_microscope", Vector3(W / 2 - 0.55, 0.95, tz + 0.3), 1.0, -90))
	world.add_child(PH.make("desk_lamp_arm_01", Vector3(W / 2 - 0.4, 0.95, tz + 1.2), 0.9, -120))
	world.add_child(PH.make("potted_plant_01", Vector3(-W / 2 + 0.7, 0, D / 2 - 1.2), 1.0))
	if style != "dome":
		world.add_child(PH.make("potted_plant_01", Vector3(-W / 2 + 0.7, 0, -D / 2 + 0.7), 0.9, 120))


func _next_in_chapter() -> int:
	for r in range(1, ContentLoader.room_count(subject, c) + 1):
		if GameState.room_unlocked(subject, c, r) and not GameState.room_state(subject, c, r)["done"]:
			return r
	return 0


func _on_tap(hit: Vector3) -> void:
	for i in _spos.size():
		var p: Vector3 = _spos[i]
		if absf(hit.x - p.x) < 1.6 and absf(hit.z - p.z) < 1.4:
			_go_station(i + 1)
			return
	walk_to(hit)


func _go_station(r: int) -> void:
	var p: Vector3 = _spos[r - 1]
	if not GameState.room_unlocked(subject, c, r):
		main.toast("Өмнөх өрөөгөө дуусгавал энэ ширээ нээгдэнэ.")
		walk_to(p + Vector3(0, 0, 1.3))
		return
	walk_to(p + Vector3(0, 0, 1.3), func(): main.show_screen("room", {"subject": subject, "c": c, "r": r, "from": "lab"}))


## Dulaan lab: tumur torhon zuuh, tulee, sav, us, termos, dennuu
func _props_cabin() -> void:
	var st := PH.make("barrel_stove", Vector3(-W / 2 + 1.2, 0, -D / 2 + 1.2), 1.0, 30)
	world.add_child(st)
	world.add_child(_solid(Vector3(0.14, 3.2, 0.14), Color("#2b2b2b"), Vector3(-W / 2 + 1.2, 2.6, -D / 2 + 1.2), 0.4, 0.7))
	var fire := OmniLight3D.new()
	fire.light_color = Color("#ff9a4a")
	fire.light_energy = 1.4
	fire.omni_range = 4.0
	fire.position = Vector3(-W / 2 + 1.6, 0.6, -D / 2 + 1.6)
	world.add_child(fire)
	for k in 5:
		var lg := PH.box(Vector3(0.6, 0.12, 0.12), "wood_table_001", Vector3(-W / 2 + 0.5, 0.06 + (k / 3) * 0.12, -D / 2 + 2.4 + (k % 3) * 0.14), 0.5, Color(0.8, 0.7, 0.6))
		world.add_child(lg)
	world.add_child(PH.make("wooden_axe", Vector3(-W / 2 + 0.6, 0, -D / 2 + 3.0), 1.0, 80))
	world.add_child(PH.make("wooden_bucket_01", Vector3(W / 2 - 0.8, 0, -D / 2 + 1.0), 1.0))
	world.add_child(PH.make("Barrel_01", Vector3(W / 2 - 0.8, 0, 2.0), 1.0))
	world.add_child(PH.make("wooden_crate_01", Vector3(W / 2 - 0.9, 0, 3.4), 1.0, 15))
	world.add_child(PH.make("modified_thermos", Vector3(W / 2 - 0.9, 0.6, 3.4), 1.3))
	world.add_child(PH.make("wall_clock", Vector3(2.8, 3.2, -D / 2 + 0.4), 1.6))


## Tsahilgaan lab: tsahilgaan samb (gerel zaagch), anhaaruulgyn temdeg, kabeliin oroomog
func _props_workshop() -> void:
	var bz := -D / 2 + 0.2
	for k in 3:
		var x := -5.6 + k * 1.0
		world.add_child(_solid(Vector3(0.85, 1.6, 0.3), Color("#a7adb3"), Vector3(x, 1.6, bz + 0.15), 0.35, 0.7))
		for j in 3:
			var led := LP.sphere(0.04, Color.WHITE, Vector3(x - 0.2 + j * 0.2, 2.15, bz + 0.31), 8)
			led.material_override = SCN.glow_mat([Color("#2ecc71"), Color("#f1c40f"), Color("#e74c3c")][j], 2.0)
			world.add_child(led)
		world.add_child(_solid(Vector3(0.5, 0.04, 0.02), Color("#2b2f36"), Vector3(x, 1.6, bz + 0.31), 0.5))
	var sign := LP.label("⚡ 220 В", 40, Color("#1d1d1d"))
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.outline_size = 0
	sign.no_depth_test = false
	sign.pixel_size = 0.005
	sign.position = Vector3(-4.6, 2.75, bz + 0.33)
	world.add_child(_solid(Vector3(0.9, 0.35, 0.02), Color("#f2c200"), Vector3(-4.6, 2.75, bz + 0.31), 0.6))
	world.add_child(sign)
	for k in 3:
		world.add_child(LP.cyl(0.32, 0.32, 0.22, 16, Color("#2b2f36"), Vector3(W / 2 - 0.8, 0.11 + k * 0.0, -1.0 + k * 0.9)))
		world.add_child(LP.cyl(0.1, 0.1, 0.24, 12, Color("#d35400"), Vector3(W / 2 - 0.8, 0.12, -1.0 + k * 0.9)))
	world.add_child(PH.make("drawer_cabinet", Vector3(W / 2 - 0.45, 0, 3.0), 1.0, -90))
	world.add_child(PH.make("desk_lamp_arm_01", Vector3(W / 2 - 0.45, 1.88, 3.2), 0.9, -120))
