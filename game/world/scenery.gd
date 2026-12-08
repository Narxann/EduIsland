class_name SCN
extends RefCounted
## Shine dur torh (v2 concept): tenger, manan, had-hurhreetei huvogch aral, kampusiin barilga.
## KayKit (CC0) zagvar + kodoor hiisen had, us. Concept zurag: Figma "EduIsland — Visual direction v2".

const ROCK_TOP := Color("#8a7a68")
const ROCK_MID := Color("#6f6458")
const ROCK_LOW := Color("#4f4a45")
const GRASS := Color("#6fae4a")
const GRASS_DARK := Color("#4f8a37")
const DIRT := Color("#7a5a3c")

const WATER_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float speed = 1.4;
uniform float fade_start = 0.55;
void fragment() {
	vec2 uv = UV;
	float col = floor(uv.x * 12.0);
	float n = fract(sin(col * 43.7) * 921.3);
	float s = sin((uv.y * 9.0 - TIME * speed * (0.8 + n * 0.6)) * 6.283) * 0.5 + 0.5;
	vec3 base = vec3(0.60, 0.84, 0.97);
	ALBEDO = mix(base, vec3(1.0), smoothstep(0.55, 1.0, s) * 0.85);
	float edge = smoothstep(0.0, 0.18, min(uv.x, 1.0 - uv.x));
	ALPHA = (0.70 + 0.25 * s) * edge * (1.0 - smoothstep(fade_start, 1.0, uv.y));
}
"""

## nursan (tsoojtoi) aral: ungiig saarluulna
const GRAY_SHADER := """
shader_type spatial;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 col : source_color = vec4(1.0);
uniform float sat = 0.12;
void fragment() {
	vec3 c = texture(tex, UV).rgb * col.rgb;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(vec3(g) * 0.95 + 0.04, c, sat);
	ROUGHNESS = 0.95;
}
"""

static var _water_mat: ShaderMaterial
static var _gray_shader: Shader
static var _white: ImageTexture


# ---------- tenger ----------

## Gadna (aral, delhii zurag): tsenher tenger, nar, manan, glow
static func sky_environment(evening := false) -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("#3b7cc9")
	sm.sky_horizon_color = Color("#cfe5f4") if not evening else Color("#f3c9a0")
	sm.ground_horizon_color = Color("#cfe5f4")
	sm.ground_bottom_color = Color("#a9c9e6")
	sm.sun_angle_max = 25.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# tenger-ees tsenher ambient avbal buh yum tsenhertej haragddag tul saaral-dulaan ungu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c9c3b8")
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.0
	env.tonemap_exposure = 0.88
	env.fog_enabled = true
	env.fog_light_color = Color("#dbeaf5")
	env.fog_density = 0.002
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.15
	return env


static func sun(parent: Node3D) -> DirectionalLight3D:
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-38, -35, 0)   # zuun deereesh dulaan gerel
	s.light_color = Color("#ffe9c7")
	s.light_energy = 1.15
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 45.0
	parent.add_child(s)
	return s


## Doorh uulnii dalai (aral ni uulen deer huvj bui mmetrijin)
static func cloud_sea(parent: Node3D, center: Vector3, spread := 40.0, y := -11.0, n := 22, seed_ := 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	for i in n:
		var p := center + Vector3(rng.randf_range(-spread, spread), y + rng.randf_range(-2.0, 1.5), rng.randf_range(-spread, spread))
		var c := KIT.make("hex/cloud_big" if i % 3 else "hex/cloud_small", p, rng.randf_range(2.2, 4.2), rng.randf() * 360.0)
		parent.add_child(c)


# ---------- huvogch aral ----------

## r = radius, f = sergesen hemjee (0 = saaral nursan, 1 = buren). seed_ = had bur uur helbertei
static func island(r: float, f: float, seed_ := 1, fall_angle := 0.6) -> Node3D:
	var g := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var segs := 30
	# ireg tegsh bish: radius bur bag zereg uur
	var rim: Array = []
	for i in segs:
		rim.append(r * (1.0 + rng.randf_range(-0.05, 0.06)))
	# 1) zulgen deed tal
	g.add_child(_disc(rim, 0.5, GRASS, GRASS_DARK))
	# 2) shoroo + had: 4 davhar, doosh narijna, ireg ni tegsh bish
	var layers := [[0.5, 1.0, 0.0, DIRT], [0.15, 0.97, 0.9, ROCK_TOP], [-1.6, 0.78, 1.2, ROCK_MID], [-3.6, 0.5, 1.4, ROCK_MID], [-6.0, 0.22, 1.0, ROCK_LOW], [-8.2, 0.04, 0.6, ROCK_LOW]]
	for li in range(layers.size() - 1):
		var a: Array = layers[li]
		var b: Array = layers[li + 1]
		g.add_child(_ring(rim, a[0], a[1], b[0], b[1], b[2], a[3], b[3], rng))
	# 3) KayKit uul doosh ni urvuulj had-nii dethal (naalt)
	for i in 0:   # KayKit uul urvuulsan ni saaral hairtsag shig haragdsan tul ashiglahgui
		var a := rng.randf() * TAU
		var d := r * rng.randf_range(0.25, 0.6)
		var m := KIT.make("hex/mountain_%s" % ["A", "B", "C"][i % 3], Vector3(cos(a) * d, -1.2 - rng.randf() * 1.5, sin(a) * d), r * rng.randf_range(0.45, 0.7), rng.randf() * 360.0)
		m.rotation_degrees.x = 180.0
		g.add_child(m)
	# 4) unjij bui jijig chuluu aral
	for i in 3:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a), 0, sin(a)) * r * rng.randf_range(1.25, 1.6) + Vector3(0, rng.randf_range(-4.0, -1.5), 0)
		var mini := _mini_rock(r * 0.16, rng)
		mini.position = p
		g.add_child(mini)
	# 5) hurhree: iregnees doosh
	if f > 0.0:
		g.add_child(waterfall(Vector3(cos(fall_angle), 0, sin(fall_angle)) * (r * 0.98), fall_angle, 1.3, 11.0))
		# jijig nuur, gol
		var pond_p := Vector3(cos(fall_angle), 0, sin(fall_angle)) * (r * 0.62)
		var pond := LP.cyl(0.85, 0.85, 0.06, 14, Color("#5fb3dd"), pond_p + Vector3(0, 0.52, 0))
		g.add_child(pond)
		var st := LP.box(Vector3(0.7, 0.05, r * 0.38), Color("#6cc0e6"), Vector3(cos(fall_angle), 0, sin(fall_angle)) * (r * 0.8) + Vector3(0, 0.53, 0))
		st.rotation.y = -fall_angle + PI / 2
		g.add_child(st)
		for k in 4:
			g.add_child(KIT.tint(KIT.make("hex/rock_single_%s" % ["A", "C", "D", "E"][k], pond_p + Vector3(cos(k * 1.7) * 1.0, 0.5, sin(k * 1.7) * 1.0), 2.2, k * 50.0), Color(0.72, 0.7, 0.66)))
	if f < 0.15:
		gray_out(g)
	return g


## Deed zulgen tal: tuv ni tod, ireg ruugaa baraan (vertex color)
static func _disc(rim: Array, y: float, c_in: Color, c_out: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rim.size()
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		var p0 := Vector3(cos(a0) * rim[i], y, sin(a0) * rim[i])
		var p1 := Vector3(cos(a1) * rim[(i + 1) % n], y, sin(a1) * rim[(i + 1) % n])
		st.set_normal(Vector3.UP)
		st.set_color(c_in)
		st.add_vertex(Vector3(0, y, 0))
		st.set_color(c_out)
		st.add_vertex(p1)
		st.set_color(c_out)
		st.add_vertex(p0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _vc_mat()
	return mi


## Had-nii neg davhar: deed radius ra -> dood radius rb, ireg ni jagged (flat shading)
static func _ring(rim: Array, ya: float, ka: float, yb: float, kb: float, jag: float, ca: Color, cb: Color, rng: RandomNumberGenerator) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rim.size()
	var bot: Array = []
	for i in n:
		bot.append(Vector3(0, yb + rng.randf_range(-jag, jag * 0.4), 0))
	for i in n:
		var j := (i + 1) % n
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		var t0 := Vector3(cos(a0) * rim[i] * ka, ya, sin(a0) * rim[i] * ka)
		var t1 := Vector3(cos(a1) * rim[j] * ka, ya, sin(a1) * rim[j] * ka)
		var w0: float = rim[i] * kb * rng.randf_range(0.85, 1.15)
		var b0 := Vector3(cos(a0) * w0, bot[i].y, sin(a0) * w0)
		var b1 := Vector3(cos(a1) * rim[j] * kb, bot[j].y, sin(a1) * rim[j] * kb)
		# ungu: bosoo zuraas shig bag zereg yalgaatai
		var v := rng.randf_range(-0.06, 0.06)
		var c1 := ca.lightened(v) if v > 0 else ca.darkened(-v)
		var c2 := cb.lightened(v) if v > 0 else cb.darkened(-v)
		for tri in [[t0, t1, b1], [t0, b1, b0]]:
			var nrm: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized() * -1.0
			for k in 3:
				st.set_normal(nrm)
				st.set_color(c1 if tri[k].y > (ya + yb) / 2.0 else c2)
				st.add_vertex(tri[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _vc_mat()
	return mi


static func _mini_rock(s: float, rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var rim: Array = []
	for i in 9:
		rim.append(s * rng.randf_range(0.85, 1.15))
	g.add_child(_disc(rim, 0.0, GRASS, GRASS_DARK))
	g.add_child(_ring(rim, 0.0, 1.0, -s * 1.6, 0.05, s * 0.3, ROCK_TOP, ROCK_LOW, rng))
	return g


static func _vc_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Hurhree: bosoo, doosh ursdag us (shader), deed tald ni huus
static func waterfall(edge: Vector3, ang: float, width: float, height: float) -> Node3D:
	var g := Node3D.new()
	if _water_mat == null:
		var sh := Shader.new()
		sh.code = WATER_SHADER
		_water_mat = ShaderMaterial.new()
		_water_mat.shader = sh
	var q := QuadMesh.new()
	q.size = Vector2(width, height)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _water_mat
	mi.position = edge + Vector3(cos(ang), 0, sin(ang)) * 0.25 + Vector3(0, 0.5 - height / 2.0, 0)
	mi.rotation.y = -ang + PI / 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	# huus (tsagaan jijig bumbug)
	var p := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	sm.radial_segments = 6
	sm.rings = 3
	p.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1, 1, 1, 0.55)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mm
	p.amount = 18
	p.lifetime = 1.6
	p.position = edge + Vector3(0, 0.45, 0)
	p.direction = Vector3(cos(ang), 0.4, sin(ang))
	p.spread = 25
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, -1.5, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	g.add_child(p)
	return g


## Tsoojtoi aral: buh mesh-iig saaral bolgono (tekstur hevendee)
static func gray_out(n: Node) -> void:
	if _gray_shader == null:
		_gray_shader = Shader.new()
		_gray_shader.code = GRAY_SHADER
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			mi.visible = false   # us baihgui
			continue
		var base: Material = mi.material_override
		if base == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			base = mi.mesh.surface_get_material(0)
		var sm := ShaderMaterial.new()
		sm.shader = _gray_shader
		var tex: Texture2D = _white
		var col := Color.WHITE
		if base is StandardMaterial3D:
			var b := base as StandardMaterial3D
			if b.albedo_texture:
				tex = b.albedo_texture
			col = b.albedo_color
			if b.vertex_color_use_as_albedo:
				col = Color(0.62, 0.62, 0.62)
		sm.set_shader_parameter("tex", tex)
		sm.set_shader_parameter("col", col)
		mi.material_override = sm


# ---------- kampusiin barilga ----------

## Buleg bur uur barilga. Butsaah: {node, door (lokal, +Z tald), size}
static func campus(subject: String, c: int, accent: Color) -> Node3D:
	var b := Node3D.new()
	var key := "%s_%d" % [subject, c]
	match key:
		"physics_1":   # Hodolgoon: bombogor laboratori (ajiglaltyn tsamhag shig) + salhin turbin
			b.add_child(KIT.make("space/basemodule_A", Vector3(0, 0, 0), 2.1))
			b.add_child(KIT.make("space/solarpanel", Vector3(-2.2, 0, 1.3), 1.8, 20))
			b.add_child(KIT.make("space/solarpanel", Vector3(-2.6, 0, 0.2), 1.8, 20))
			b.add_child(KIT.make("space/windturbine_tall", Vector3(2.5, 0, -1.8), 1.6, -30))
		"physics_2":   # Dulaan: deeg huvtei urlan (yandantai) + us teerem
			b.add_child(KIT.make("hex/building_blacksmith_blue", Vector3.ZERO, 2.8))
			b.add_child(KIT.make("hex/building_watermill_blue", Vector3(-2.6, 0, -1.2), 2.0, 90))
			b.add_child(smoke(Vector3(0.9, 3.4, -0.6)))
		"physics_3":   # Tsahilgaan: tsahilgaan stants + Tesla tsamhag
			b.add_child(KIT.make("space/basemodule_C", Vector3.ZERO, 2.1))
			b.add_child(tesla(Vector3(2.5, 0, -1.4)))
			b.add_child(KIT.make("space/windturbine_low", Vector3(-2.4, 0, -1.4), 1.6, 40))
		"math_1":   # Tegshitgel: tsagnii tsamhag + jingiin hushuu
			b.add_child(KIT.make("hex/building_tower_A_blue", Vector3.ZERO, 2.4))
			b.add_child(balance_statue(Vector3(2.2, 0, 1.0), accent))
		"math_2":   # Harits: zah + salhin teerem
			b.add_child(KIT.make("hex/building_market_blue", Vector3.ZERO, 2.3))
			b.add_child(KIT.make("hex/building_windmill_blue", Vector3(-2.4, 0, -1.4), 2.2, 30))
		"math_3":   # Geometr: shilen piramid + kristal
			b.add_child(KIT.make("hex/building_church_blue", Vector3(-1.6, 0, -1.2), 2.2))
			b.add_child(pyramid(Vector3(1.0, 0, 0.2), 2.4))
			for k in 4:
				b.add_child(crystal(Vector3(2.3 + cos(k * 1.6) * 0.8, 0, -1.2 + sin(k * 1.6) * 0.8), 0.5 + 0.25 * k, accent))
		_:
			b.add_child(KIT.make("city/building_A", Vector3.ZERO, 1.7))
	return b


static func smoke(pos: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	sm.radial_segments = 8
	sm.rings = 4
	p.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.85, 0.85, 0.85, 0.45)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = mm
	p.amount = 10
	p.lifetime = 3.0
	p.position = pos
	p.direction = Vector3(0.3, 1, 0)
	p.spread = 12
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.7
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.8
	return p


static func glow_mat(c: Color, e := 2.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


static func tesla(pos: Vector3) -> Node3D:
	var t := Node3D.new()
	t.position = pos
	t.add_child(LP.cyl(0.5, 0.6, 0.4, 10, Color("#3a3f47"), Vector3(0, 0.2, 0)))
	t.add_child(LP.cyl(0.18, 0.22, 2.6, 10, Color("#b8732f"), Vector3(0, 1.7, 0)))   # zes oroomog
	for i in 6:
		t.add_child(LP.cyl(0.26, 0.26, 0.05, 12, Color("#d89a52"), Vector3(0, 0.6 + i * 0.4, 0)))
	var top := LP.sphere(0.42, Color.WHITE, Vector3(0, 3.3, 0), 14)
	top.material_override = glow_mat(Color("#8fe3ff"), 3.0)
	t.add_child(top)
	var ring := LP.cyl(0.62, 0.62, 0.12, 16, Color("#c9ced6"), Vector3(0, 3.0, 0))
	t.add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = Color("#8fe3ff")
	light.light_energy = 1.5
	light.omni_range = 4.0
	light.position = Vector3(0, 3.3, 0)
	t.add_child(light)
	return t


static func balance_statue(pos: Vector3, accent: Color) -> Node3D:
	var s := Node3D.new()
	s.position = pos
	s.add_child(LP.cyl(0.4, 0.5, 0.3, 8, Color("#9a948a"), Vector3(0, 0.15, 0)))
	s.add_child(LP.cyl(0.07, 0.09, 1.8, 8, Color("#c9a24a"), Vector3(0, 1.2, 0)))
	var beam := LP.box(Vector3(1.8, 0.08, 0.08), Color("#c9a24a"), Vector3(0, 2.1, 0))
	s.add_child(beam)
	for sx in [-1, 1]:
		s.add_child(LP.cyl(0.32, 0.26, 0.08, 12, Color("#c9a24a"), Vector3(0.85 * sx, 1.6, 0)))
	var x := LP.box(Vector3(0.3, 0.3, 0.3), accent, Vector3(-0.85, 1.8, 0))
	s.add_child(x)
	return s


static func pyramid(pos: Vector3, s: float) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	var m := LP.cyl(0.0, s * 0.75, s, 4, Color.WHITE, Vector3(0, s / 2.0, 0))
	m.rotation.y = PI / 4
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.62, 1.0, 0.55)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.metallic = 0.3
	gm.roughness = 0.1
	m.material_override = gm
	p.add_child(m)
	# huree (zuraas)
	var fr := LP.cyl(0.0, s * 0.77, s * 1.01, 4, Color("#d8dde6"), Vector3(0, s / 2.0, 0))
	fr.rotation.y = PI / 4
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("#e6ebf2")
	wm.flags_use_point_size = false
	fr.material_override = wm
	fr.scale = Vector3(1.0, 1.0, 1.0)
	fr.visible = false
	p.add_child(fr)
	p.add_child(LP.box(Vector3(s * 1.15, 0.12, s * 1.15), Color("#cfd3da"), Vector3(0, 0.06, 0)))
	return p


static func crystal(pos: Vector3, h: float, c: Color) -> MeshInstance3D:
	var m := LP.cyl(0.0, h * 0.28, h, 6, c, pos + Vector3(0, h / 2.0, 0))
	m.material_override = glow_mat(c.lightened(0.15), 1.2)
	m.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))
	return m


## Dekor: mod, chuluu, but, gerel, sandal. Zam ba haalga ruu bairluulahgui.
static func decorate(parent: Node3D, center: Vector3, r: float, keep_out: Array, seed_ := 3, f := 1.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var items := ["hex/tree_single_A", "hex/tree_single_B", "hex/tree_single_A", "hex/trees_A_small", "city/bush", "city/bush", "hex/rock_single_C", "hex/rock_single_E"]
	var scales := [1.7, 1.7, 2.0, 1.2, 2.6, 2.6, 2.4, 2.4]
	var placed := 0
	var tries := 0
	while placed < 14 and tries < 120:
		tries += 1
		var a := rng.randf() * TAU
		var d := rng.randf_range(r * 0.55, r * 0.9)
		var p := center + Vector3(cos(a) * d, 0.5, sin(a) * d)
		var bad := false
		for k in keep_out:
			if Vector2(p.x - k[0].x, p.z - k[0].z).length() < k[1]:
				bad = true
				break
		if bad:
			continue
		var i := rng.randi() % items.size()
		var it := KIT.make(items[i], p, scales[i] * rng.randf_range(0.85, 1.2), rng.randf() * 360.0)
		if items[i].contains("rock"):
			KIT.tint(it, Color(0.72, 0.7, 0.66))
		parent.add_child(it)
		placed += 1


## Haalganaas iregt hurtel chuluun zam
static func path(parent: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var n := int(d.length() / 0.45)
	for i in n:
		var t := (i + 0.5) / n
		var p := a.lerp(b, t) + Vector3(sin(i * 2.3) * 0.12, 0, cos(i * 1.7) * 0.12)
		var s := LP.cyl(0.22, 0.24, 0.05, 7, Color("#9a9286").darkened(0.08 * (i % 3)), Vector3(p.x, 0.52, p.z))
		s.rotation.y = i * 0.9
		parent.add_child(s)


## Tsoojtoi aral deerh manan (tsagaan tungalag bumbuguud aajim hudulnu)
static func mist(pos: Vector3, r: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.9
	sm.height = 1.4
	sm.radial_segments = 10
	sm.rings = 5
	p.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.93, 0.95, 0.98, 0.35)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = mm
	p.amount = 26
	p.lifetime = 6.0
	p.preprocess = 6.0
	p.position = pos
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(r, 0.8, r)
	p.direction = Vector3(1, 0, 0)
	p.spread = 180
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.3
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.4
	return p
