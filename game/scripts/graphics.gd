class_name Graphics
## Grafikiin chanar: "auto" (utas/tablet -> hongon), "low" (hongon), "high" (saihan).
## Huuchin Android utsand gatsahgvi baih zorilgotoi. Utas bvrt neg tohirgoo (profile bish):
## user://device.cfg. Tohirgoo -> "Графикийн чанар"-aas solino.
##
## Hongon gorimd:
##   - 3D-g delgetsiin 70% nyagtralaar zurna (UI hurts hevereeree)   -> GPU achaalal ~2 dahin buurna
##   - narny suuder, glow untarna, oirhon gerluud (omni) holoos untarna
##   - jijig yumsiig oirhon zurna, kamer holyg zurahgvi
##   - 30 FPS hyazgaar: utas haluun bolj udaashirahgvi, batarei hemnene

const CFG := "user://device.cfg"
const MODES := ["auto", "low", "high"]
const LOW_SCALE := 0.7
const LOW_FAR := 260.0


static func mode() -> String:
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		var m := str(c.get_value("graphics", "mode", "auto"))
		if m in MODES:
			return m
	return "auto"


static func set_mode(m: String) -> void:
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("graphics", "mode", m)
	c.save(CFG)


## Utas, tablet (Android app esvel utasny hotoch deerh web) bol hongon
static func is_mobile() -> bool:
	return OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")


static func is_low() -> bool:
	var m := mode()
	return m == "low" or (m == "auto" and is_mobile())


## Viewport + FPS (togloom ehlehed, tohirgoo solihod)
static func apply_viewport(vp: Viewport) -> void:
	var low := is_low()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = LOW_SCALE if low else 1.0
	Engine.max_fps = 30 if low else 0


## 3D ertonts achaalagdsany daraa (WorldOptimizer-ees duudna)
static func apply_world(root: Node) -> Dictionary:
	var st := {"low": is_low(), "shadows_off": 0, "lights_faded": 0}
	if not st["low"]:
		return st
	for l in root.find_children("*", "DirectionalLight3D", true, false):
		(l as DirectionalLight3D).shadow_enabled = false
		st["shadows_off"] += 1
	for l in root.find_children("*", "OmniLight3D", true, false) + root.find_children("*", "SpotLight3D", true, false):
		var lt := l as Light3D
		lt.shadow_enabled = false
		# hol baigaa dotor gerel zurahgvi (Akademiin 16 lav, chiidengvvd)
		lt.distance_fade_enabled = true
		lt.distance_fade_begin = 18.0
		lt.distance_fade_length = 6.0
		st["lights_faded"] += 1
	for we in root.find_children("*", "WorldEnvironment", true, false):
		var env: Environment = (we as WorldEnvironment).environment
		if env:
			env.glow_enabled = false
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if g.visibility_range_end > 0.0:
			g.visibility_range_end *= 0.65   # jijig yumsiig ilvv oirhon zurna
	# vvl: 32 tom vvl (21k gurvaljin, tungalag -> davhar zurna). Hongon gorimd tal ni.
	var cl := root.find_child("Clouds", true, false)
	if cl:
		var k := 0
		for c in cl.get_children():
			if c is Node3D and k % 2 == 1:
				(c as Node3D).visible = false
				st["clouds_hidden"] = int(st.get("clouds_hidden", 0)) + 1
			k += 1
	for c in root.find_children("*", "Camera3D", true, false):
		(c as Camera3D).far = minf((c as Camera3D).far, LOW_FAR)
	return st
