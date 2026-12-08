extends WorldScreen
## Gadaa 3D uzegdel (v3): "ertunts uuruu laboratori".
## Bulgiin 1-r dasgal (zone.outdoor) GADAA hiigdene: Hangain energ deer chuluu unhruuleh.
## Jijig talbai (diorama): dur joystick-oor yavna, ard ni zurmal uulnii panorama (backdrop).
##   - Turshiltiin gazar: "Туршилт эхлэх" -> uruunii togloom (lab3d, scene = "outdoor")
##   - Nuuts oldvoruud (artifacts.json): oir ochvol "Олдвор харах" -> kart + temdeglel
##   - Stants ruu haalga: gadaa dasgalaa duusgasnii daraa neegdene (2-3-r dasgal)
## Odoogoor zuvhun Hangain energ (fizik 1-r buleg). Busad bus daraa ni ijil zarchmaar.

const FLAT_R := 12.5                       # yavj boloh tegsh talbain radius
const SPOT := Vector3(1.8, 0, -4.3)        # turshiltiin bairlal (suvagnii dood uzuur)
const GATE := Vector3(7.2, 0, -6.2)        # stants ruu garah haalga
# suvag hondlongoor: kameraas hajuugaar ni haragdana (unaj bui ni ilhuu)
const CHUTE_TOP := Vector3(-4.4, 2.3, -7.4)
const CHUTE_BOT := Vector3(0.6, 0.18, -6.0)

var subject := ""
var c := 1
var od := 1                     # gadaa hiih uruunii dugaar
var _blocks: Array = []         # [[Vector3, radius], ...] yavj bolohgui gazar
var _arts: Array = []           # [{def, pos, node, spark}]
var _rope: Node3D
var _popup: Control


func _init() -> void:
	outdoor = true


func _env_ready(env: Environment) -> void:
	# tenger = backdrop zurgiin deed ungu (zaag haragdahgui)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#4b99e7")
	env.fog_density = 0.006
	env.fog_light_color = Color("#c9dbea")
	env.tonemap_exposure = 0.82
	env.adjustment_saturation = 1.0
	env.adjustment_contrast = 1.08
	env.ambient_light_energy = 0.5


func _build_world() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	od = maxi(1, ContentLoader.outdoor_room(subject, c))
	var ch := ContentLoader.chapter(subject, c)
	var zone: Dictionary = ch.get("zone", {})
	joystick_mode = true
	speed = 4.0
	chase_offset = Vector3(0, 3.0, 7.2)   # namhan kamer: hol uul (backdrop) haragdana
	look_h = 1.9
	zoom = 1.0
	floor_y = 0.0
	radius = 1e6

	var done_out: bool = GameState.room_state(subject, c, od)["done"]
	var n := ContentLoader.room_count(subject, c)
	main.set_top(ch.get("name", ""), "%s · %d / %d дасгал" % [zone.get("name", ""), GameState.chapter_done_rooms(subject, c), n],
		func(): main.open_island(subject))

	_backdrop()
	world.add_child(_terrain())
	world.add_child(_grass())
	_scatter()
	_chute()
	_ovoo(Vector3(-6.2, 0, -0.8))
	_gate(done_out)
	_build_artifacts()
	_path(Vector3(0, 0, 6.5), SPOT + Vector3(0, 0, 1.0))
	_path(SPOT + Vector3(1.2, 0, 0), GATE + Vector3(-0.6, 0, 1.4))

	# saya gadaa dasgalaa duusgasan: haalga neegdeh animation
	var restore: Dictionary = GameState.last_restore if GameState.last_restore.get("subject", "") == subject else {}
	if int(restore.get("c", 0)) == c and int(restore.get("r", 0)) == od:
		if not restore.get("chapter_done", false):
			GameState.last_restore = {}   # map manan arilgahad heregtei bol uldeene
		_open_gate_anim()
		main.toast("Туршилт дууслаа! Станц руу гарах зам нээгдлээ.", 3.2)

	# deed kart: odoo yu hiih ve
	var found := _found_count()
	var extra := [["Тэмдэглэл · олдвор %d/%d" % [found, _arts.size()], func(): main.show_screen("journal", {"subject": subject, "back": "outdoor", "c": c})]]
	if not done_out:
		set_pin(SPOT + Vector3(0, 2.6, 0))
		build_sheet("Гадаа туршилт", ContentLoader.get_room(subject, c, od).get("title", ""), "Очих", func(): walk_to(SPOT), extra)
	elif not GameState.chapter_done(subject, c):
		set_pin(GATE + Vector3(0, 3.6, 0))
		var nx := _next_station_room()
		build_sheet("Судалгааны станц", "Дасгал %d · %s" % [nx, ContentLoader.get_room(subject, c, nx).get("title", "")], "Очих",
			func(): walk_to(GATE + Vector3(0, 0, 1.2)), extra)
	else:
		build_sheet("Бүс бүрэн сэргэлээ", "Арал руу буцаж дараагийн бүс рүү", "Очих", func(): main.open_island(subject), extra)


func _start_pos() -> Vector3:
	if args.get("from", "") == "lab":
		return GATE + Vector3(-0.6, 0, 1.6)
	if args.get("from", "") == "room":
		return SPOT + Vector3(0.4, 0, 1.2)
	return Vector3(0, 0, 6.0)


func _player_ready() -> void:
	player.rotation.y = PI   # chuluu, suvag ruu harna


# ---------- yavah ----------

func _can_walk(p: Vector3) -> bool:
	if Vector2(p.x, p.z).length() > FLAT_R:
		return false
	for b in _blocks:
		var q: Vector3 = b[0]
		if Vector2(p.x - q.x, p.z - q.z).length() < float(b[1]):
			return false
	return true


func _nearby() -> Dictionary:
	if player == null or _popup != null:
		return {}
	for a in _arts:
		if player.position.distance_to(a["pos"]) < 1.9:
			var ad: Dictionary = a["def"]
			var seen := GameState.has_artifact(subject, ad["id"])
			return {"text": "Олдвор харах" if not seen else ad.get("title", "Олдвор"), "cb": func(): _open_artifact(a)}
	if player.position.distance_to(SPOT) < 1.6:
		var done: bool = GameState.room_state(subject, c, od)["done"]
		return {"text": "Туршилт эхлэх" if not done else "Дахин хийх", "cb": _start_experiment}
	if player.position.distance_to(GATE) < 2.2:
		return {"text": "Станц руу орох", "cb": _enter_station}
	return {}


func _on_tap(hit: Vector3) -> void:
	if hit.distance_to(SPOT) < 1.8:
		walk_to(SPOT, _start_experiment)
		return
	if hit.distance_to(GATE) < 2.0:
		walk_to(GATE + Vector3(-0.4, 0, 1.2), _enter_station)
		return
	if _can_walk(hit):
		walk_to(hit)


func _start_experiment() -> void:
	main.show_screen("room", {"subject": subject, "c": c, "r": od, "from": "outdoor"})


func _enter_station() -> void:
	if not GameState.room_state(subject, c, od)["done"]:
		main.toast("Эхлээд энд гадаа туршилтаа хий. Тэгвэл станц руу гарах зам нээгдэнэ.")
		return
	main.show_screen("lab", {"subject": subject, "c": c})


func _next_station_room() -> int:
	for r in range(1, ContentLoader.room_count(subject, c) + 1):
		if r != od and not GameState.room_state(subject, c, r)["done"]:
			return r
	return od


# ---------- orchin ----------

## Ard ni zurmal uulnii panorama: dotor talaasaa haragdah tsilindr (4 udaa toli shig davtana)
func _backdrop() -> void:
	var tex: Texture2D = load("res://assets/maps/khangai_backdrop.webp")
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
void fragment() {
	// toli davtalt: zuun baruun irmeg niilsen gazar zaag haragdahgui
	float u = abs(fract(UV.x * 2.0) * 2.0 - 1.0);
	ALBEDO = texture(tex, vec2(u, UV.y)).rgb;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", tex)
	var cm := CylinderMesh.new()
	cm.top_radius = 80.0
	cm.bottom_radius = 80.0
	cm.height = 74.0
	cm.radial_segments = 48
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 74.0 / 2.0 - 30.0, 0)   # zurgiin tenger-gazriin zaag ~ nudnii undur
	world.add_child(mi)


## Gazar: dund ni tegsh (yavah talbai), gadagsh uul uruu aajmaar undurdunu. Vertex ungu = huvsalt
func _terrain() -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := 1.0
	var half := 36
	var nz := FastNoiseLite.new()
	nz.seed = 7
	nz.frequency = 0.06
	for ix in range(-half, half):
		for iz in range(-half, half):
			var quad := [Vector2(ix, iz), Vector2(ix + 1, iz), Vector2(ix + 1, iz + 1), Vector2(ix, iz + 1)]
			var pts := []
			for q in quad:
				var x: float = q.x * cell
				var z: float = q.y * cell
				pts.append(Vector3(x, _h(x, z, nz), z))
			for tri in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = pts[tri[0]]
				var b: Vector3 = pts[tri[1]]
				var d: Vector3 = pts[tri[2]]
				var nrm := (d - a).cross(b - a).normalized()
				for v in [a, d, b]:
					st.set_normal(nrm)
					st.set_color(_grass_col(v, nz))
					st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


func _h(x: float, z: float, nz: FastNoiseLite) -> float:
	var d := Vector2(x, z).length()
	# zuulun dov: hol uul backdrop-iig halhlahgui baih namhan
	var hill := smoothstep(FLAT_R + 0.5, 34.0, d) * (1.2 + nz.get_noise_2d(x, z) * 1.0)
	# suvagnii oroin ard chuluun ireg (gaussian dov)
	var ledge := 2.5 * exp(-(pow(x + 5.6, 2) / 6.0 + pow(z + 8.6, 2) / 4.0))
	return maxf(hill, ledge) if d > 1.0 else 0.0


func _grass_col(v: Vector3, nz: FastNoiseLite) -> Color:
	var n := nz.get_noise_2d(v.x * 2.3, v.z * 2.3)
	# Hangain zuleg: shar-nogoon ba baraan nogoon tolbo (texture-gui, vertex ungu)
	var base := Color("#86994a").lerp(Color("#4f6b2a"), clampf(0.5 + n * 0.9, 0.0, 1.0))
	# undur gazar ulam shar-nogoon, ireg deer chuluu saaral
	if v.y > 1.6 and Vector2(v.x, v.z).length() < 14.0:
		base = base.lerp(Color("#8d8a7e"), 0.5)
	return base.lerp(Color("#9aa65a"), clampf(v.y / 12.0, 0.0, 0.5))


## Uvs (jijig 3 nalbartai buts), MultiMesh: 900 shirheg neg draw call
func _grass() -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := k * TAU / 3.0
		var dx := Vector3(cos(a), 0, sin(a)) * 0.06
		var tip := Vector3(cos(a) * 0.06, 0.2, sin(a) * 0.06)
		for v in [-dx, dx, tip]:
			st.set_normal(Vector3.UP)
			st.set_color(Color("#4e6a26") if v.y == 0 else Color("#7f9440"))
			st.add_vertex(v)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in mm.instance_count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * (FLAT_R + 2.0)
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.5)), Vector3(cos(a) * r, 0, sin(a) * r))
		mm.set_instance_transform(i, t)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Had chuluu, shinesen mod (hailaas): gadna toirog deer, dund ni chuluu tsuuhen
func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var rocks := ["hex/rock_single_A", "hex/rock_single_B", "hex/rock_single_C", "hex/rock_single_D", "hex/rock_single_E"]
	# ireg deerh tom chuluud
	for i in 6:
		var p := Vector3(-8.2 + i * 1.3, 0.8 + rng.randf() * 0.6, -9.6 - rng.randf() * 1.2)
		world.add_child(KIT.tint(KIT.make(rocks[i % 5], p, rng.randf_range(2.6, 3.6), rng.randf() * 360), Color(0.85, 0.83, 0.8)))
	# yavah talbain irmeg deer jijig chuluu
	for i in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(FLAT_R - 0.5, FLAT_R + 3.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		world.add_child(KIT.tint(KIT.make(rocks[i % 5], p, rng.randf_range(1.0, 2.2), rng.randf() * 360), Color(0.82, 0.8, 0.76)))
	for i in 5:
		var p := Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-6, 9))
		if p.distance_to(SPOT) < 3.0 or p.distance_to(GATE) < 3.0 or Vector2(p.x, p.z).length() < 4.0:
			continue
		world.add_child(KIT.tint(KIT.make(rocks[i % 5], p, 0.7, rng.randf() * 360), Color(0.85, 0.83, 0.8)))
		_blocks.append([p, 0.6])
	# shinesen mod: hoid tal (ard), uulnii energ deer
	var nz := FastNoiseLite.new()
	nz.seed = 7
	nz.frequency = 0.06
	# shinesen moi: hoid tal (ard) ni shiguu, uulnii energ deer
	for i in 34:
		var a := rng.randf_range(PI * 1.05, PI * 1.95) if i < 24 else rng.randf() * TAU
		var r := rng.randf_range(FLAT_R + 1.5, 26.0)
		var x := cos(a) * r
		var z := sin(a) * r
		world.add_child(LP.larch(Vector3(x, _h(x, z, nz) - 0.1, z), rng.randf_range(3.2, 5.5), i))


## Modon suvag (concept 2): iregees doosh, hul tulguurtai. Chuluu oroi deer ni.
func _chute() -> void:
	var g := Node3D.new()
	world.add_child(g)
	var d := CHUTE_BOT - CHUTE_TOP
	var L := d.length()
	var mid := (CHUTE_TOP + CHUTE_BOT) / 2.0
	var frame := Node3D.new()
	g.add_child(frame)
	frame.look_at_from_position(mid, CHUTE_BOT, Vector3.UP)
	var wood := Color("#9a6b3f")
	frame.add_child(LP.box(Vector3(0.7, 0.08, L), wood, Vector3.ZERO))
	for sx in [-1, 1]:
		frame.add_child(LP.box(Vector3(0.08, 0.26, L), wood.darkened(0.15), Vector3(0.36 * sx, 0.11, 0)))
	# tulguur hul
	for k in 5:
		var t := (k + 0.5) / 5.0
		var p := CHUTE_TOP.lerp(CHUTE_BOT, t)
		if p.y > 0.3:
			for sx in [-1, 1]:
				g.add_child(LP.box(Vector3(0.1, p.y, 0.1), wood.darkened(0.3), Vector3(p.x + 0.34 * sx, p.y / 2.0, p.z)))
	# metr (ulaan tuuz) suvagnii hajuud, chuluu, sekundomer gojuur deer
	var tape := LP.box(Vector3(0.12, 0.02, L * 0.9), Color("#e0644a"), Vector3.ZERO)
	tape.position = Vector3(0.52, 0.0, 0)
	frame.add_child(tape)
	var rock := LP.sphere(0.26, Color("#8f8a80"), CHUTE_TOP + Vector3(0, 0.3, 0.2), 6)
	rock.scale = Vector3(1.1, 0.85, 1.0)
	g.add_child(rock)
	var stump := LP.cyl(0.35, 0.4, 0.6, 9, Color("#7a5234"), SPOT + Vector3(0.9, 0.3, -0.6))
	g.add_child(stump)
	g.add_child(LP.cyl(0.18, 0.18, 0.08, 14, Color("#2b2f36"), SPOT + Vector3(0.9, 0.64, -0.6)))
	g.add_child(LP.cyl(0.14, 0.14, 0.02, 14, Color("#f4f1e6"), SPOT + Vector3(0.9, 0.69, -0.6)))
	# turshiltiin gazar: shal deer altan dugui
	var ring := LP.cyl(0.85, 0.85, 0.03, 24, Color("#f2b705"), SPOT + Vector3(0, 0.02, 0))
	ring.material_override = SCN.glow_mat(Color("#f6c445"), 1.2)
	g.add_child(ring)
	for k in 6:
		var bp := CHUTE_TOP.lerp(CHUTE_BOT, k / 5.0)
		_blocks.append([Vector3(bp.x, 0, bp.z), 0.7])
	_blocks.append([Vector3(-5.6, 0, -8.8), 2.4])
	_blocks.append([SPOT + Vector3(0.9, 0, -0.6), 0.5])


## Ovoo: chuluun ovoolgo, deer ni mod, tsenher hadag (soyoliin jijig delgerengui)
func _ovoo(p: Vector3) -> void:
	var g := Node3D.new()
	g.position = p
	world.add_child(g)
	var stone := Color("#7d786e")
	for i in 5:
		var r := 1.2 - i * 0.22
		g.add_child(LP.cyl(r * 0.85, r, 0.36, 9, stone.darkened(0.05 * (i % 2)), Vector3(0, 0.18 + i * 0.34, 0)))
	g.add_child(LP.cyl(0.05, 0.07, 1.8, 6, Color("#6b4a2e"), Vector3(0, 2.4, 0)))
	var blue := Color("#2f7fd8")
	for k in 6:
		var a := k * TAU / 6.0
		var rb := LP.box(Vector3(0.05, 0.9, 0.18), blue, Vector3(cos(a) * 0.55, 1.75, sin(a) * 0.55))
		rb.rotation = Vector3(sin(a) * 0.5, -a, cos(a) * 0.5)
		g.add_child(rb)
	_blocks.append([p, 1.5])


## Stants ruu garah haalga (modon numan haalga + tsoojtoi bol olson tatlaga)
func _gate(open: bool) -> void:
	var g := Node3D.new()
	g.position = GATE
	g.rotation.y = -0.6
	world.add_child(g)
	var wood := Color("#7a5234")
	for sx in [-1, 1]:
		g.add_child(LP.box(Vector3(0.22, 2.8, 0.22), wood, Vector3(1.2 * sx, 1.4, 0)))
	g.add_child(LP.box(Vector3(2.9, 0.26, 0.3), wood.darkened(0.1), Vector3(0, 2.85, 0)))
	var plate := LP.box(Vector3(1.9, 0.5, 0.08), Color("#1f2a3a"), Vector3(0, 2.3, 0.16))
	g.add_child(plate)
	var l := LP.label("Судалгааны станц", 34, Color("#d9ecff"))
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.outline_size = 0
	l.no_depth_test = false
	l.pixel_size = 0.008
	l.position = Vector3(0, 2.3, 0.21)
	g.add_child(l)
	var led := LP.box(Vector3(1.9, 0.04, 0.04), Color.WHITE, Vector3(0, 2.04, 0.2))
	led.material_override = SCN.glow_mat(Color("#3d8bff"), 2.5)
	g.add_child(led)
	# tsaana: jijig modon guur (ard ni stants)
	for i in 6:
		g.add_child(LP.box(Vector3(1.6, 0.08, 0.32), Color("#a77b4f").darkened(0.06 * (i % 2)), Vector3(0, 0.05, -0.6 - i * 0.4)))
	# tsoojtoi: olson tatlaga
	_rope = Node3D.new()
	_rope.add_child(LP.box(Vector3(2.3, 0.06, 0.06), Color("#c9a24a"), Vector3(0, 1.0, 0.2)))
	_rope.add_child(LP.box(Vector3(2.3, 0.06, 0.06), Color("#c9a24a"), Vector3(0, 0.6, 0.2)))
	_rope.visible = not open
	g.add_child(_rope)
	_blocks.append([GATE + Vector3(-0.7, 0, -0.5), 0.35])
	_blocks.append([GATE + Vector3(0.7, 0, 0.5), 0.35])


func _open_gate_anim() -> void:
	if _rope == null:
		return
	_rope.visible = true
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_property(_rope, "scale", Vector3(0.01, 1, 1), 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): _rope.visible = false)


## Chuluun zam (tegsh gazar deer)
func _path(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var n := int(d.length() / 0.55)
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) + Vector3(sin(i * 2.3) * 0.15, 0, cos(i * 1.7) * 0.15)
		var s := LP.cyl(0.17, 0.2, 0.04, 6, Color("#8f8676").darkened(0.08 * (i % 3)), Vector3(p.x, 0.02, p.z))
		s.rotation.y = i * 0.9
		world.add_child(s)


# ---------- oldvor ----------

func _build_artifacts() -> void:
	for ad in ContentLoader.artifacts(subject, c):
		var pp: Array = ad.get("pos", [])
		if pp.size() < 2:
			continue
		var pos := Vector3(float(pp[0]), 0, float(pp[1]))
		var node := _artifact_prop(str(ad.get("kind", "")), pos)
		world.add_child(node)
		var spark := _sparkle(pos + Vector3(0, 1.0, 0))
		spark.emitting = not GameState.has_artifact(subject, ad["id"])
		world.add_child(spark)
		_arts.append({"def": ad, "pos": pos, "node": node, "spark": spark})
		_blocks.append([pos, 0.9])


func _artifact_prop(kind: String, pos: Vector3) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	match kind:
		"petroglyph":
			# tom havtgai had, nuuruu deer ni gereltsen bugiin zurag (sug zurag)
			var r := KIT.tint(KIT.make("hex/rock_single_E", Vector3.ZERO, 2.4, 20), Color(0.72, 0.58, 0.47))
			g.add_child(r)
			var face := Node3D.new()
			face.position = Vector3(0.5, 0.9, 0.75)
			face.rotation.y = 0.5
			g.add_child(face)
			var lc := Color("#ffd98a")
			var parts := [[Vector3(0.5, 0.18, 0.02), Vector3(0, 0, 0), 0.0], [Vector3(0.05, 0.3, 0.02), Vector3(-0.2, -0.2, 0), 0.0],
				[Vector3(0.05, 0.3, 0.02), Vector3(0.2, -0.2, 0), 0.0], [Vector3(0.05, 0.35, 0.02), Vector3(0.3, 0.22, 0), -0.4],
				[Vector3(0.05, 0.25, 0.02), Vector3(0.38, 0.4, 0), 0.6], [Vector3(0.05, 0.25, 0.02), Vector3(0.24, 0.42, 0), -0.7]]
			for p in parts:
				var b := LP.box(p[0], lc, p[1])
				b.rotation.z = p[2]
				b.material_override = SCN.glow_mat(lc, 0.9)
				face.add_child(b)
		"horse":
			# morinii uyaa: hoyor baganad olson, tsenher hadag
			var wood := Color("#6b4a2e")
			for sx in [-1, 1]:
				g.add_child(LP.cyl(0.08, 0.1, 1.5, 6, wood, Vector3(0.9 * sx, 0.75, 0)))
			g.add_child(LP.box(Vector3(1.9, 0.05, 0.05), Color("#c9a24a"), Vector3(0, 1.3, 0)))
			var kh := LP.box(Vector3(0.18, 0.6, 0.03), Color("#2f7fd8"), Vector3(-0.9, 1.15, 0.1))
			g.add_child(kh)
			# hurdan moriny medal' (altan dugui)
			var med := LP.cyl(0.16, 0.16, 0.04, 14, Color("#f2b705"), Vector3(0.2, 1.05, 0.06))
			med.rotation.x = PI / 2
			med.material_override = SCN.glow_mat(Color("#f6c445"), 1.4)
			g.add_child(med)
		_:
			g.add_child(LP.box(Vector3(0.6, 0.6, 0.6), Color("#c9a24a"), Vector3(0, 0.3, 0)))
	return g


## Oldvoriin hajuud aajim altan och (oldoogui uyed)
func _sparkle(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	p.mesh = qm
	var m := SCN.glow_mat(Color("#ffd75a"), 2.5)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	p.material_override = m
	p.amount = 10
	p.lifetime = 1.8
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.7
	p.direction = Vector3.UP
	p.spread = 30
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.5
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	return p


func _found_count() -> int:
	var k := 0
	for a in _arts:
		if GameState.has_artifact(subject, a["def"]["id"]):
			k += 1
	return k


## Oldvoriin kart: barimt + fiziktei holbootoi ni + eh survalj. Temdeglelt avtomataar orno.
func _open_artifact(a: Dictionary) -> void:
	var ad: Dictionary = a["def"]
	var first := not GameState.has_artifact(subject, ad["id"])
	var coins := GameState.find_artifact(subject, ad["id"])
	(a["spark"] as CPUParticles3D).emitting = false
	_popup = Control.new()
	_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_popup)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.08, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(dim)
	var m := UI.margin(36, 0, 36, 60)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(m)
	var v := UI.vbox(0)
	m.add_child(v)
	v.add_child(UI.spacer())
	var card := UI.glass(36)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(0.95, 0.75, 0.2, 0.8)
	(card.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(3)
	v.add_child(card)
	var cv := UI.vbox(14)
	card.add_child(cv)
	cv.add_child(UI.label("Олдвор олдлоо!" if first else "Олдвор", 24, UI.ON_GLASS_SUB, 800))
	cv.add_child(UI.label(str(ad.get("title", "")), 40, Color("#ffd75a"), 900))
	cv.add_child(UI.label(str(ad.get("text", "")), 26, Color.WHITE, 700))
	if ad.has("link"):
		cv.add_child(UI.label(str(ad["link"]), 26, Color("#8fd0ff"), 800))
	cv.add_child(UI.label("Эх сурвалж: " + str(ad.get("source", "")), 20, UI.ON_GLASS_SUB, 700))
	var ok := UI.primary(("Тэмдэглэлд нэмэгдлээ ✓" if first else "Хаах") + (" · +%d coin" % coins if coins > 0 else ""))
	ok.pressed.connect(func():
		_popup.queue_free()
		_popup = null
		_act_text = "-")   # tovchiig dahin shinechlene
	cv.add_child(ok)
	card.scale = Vector2(0.9, 0.9)
	card.pivot_offset = Vector2(300, 300)
	create_tween().tween_property(card, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
