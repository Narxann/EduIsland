class_name Graphics
## Grafikiin chanar: "auto" (utas/tablet -> hongon), "low" (hongon), "high" (saihan).
## Huuchin Android utsand gatsahgvi baih zorilgotoi. Utas bvrt neg tohirgoo (profile bish):
## user://device.cfg. Tohirgoo -> "Графикийн чанар"-aas solino.
##
## Hongon gorimd:
##   - bvh delgetsiig 1280x720 suuri hemjeegeer zurna (utasny bvten nyagtral bish) -> GPU pixel 3-5 dahin tsoorno
##   - narny suuder, glow untarna, oirhon gerluud (omni) holoos untarna
##   - jijig yumsiig oirhon zurna, kamer holyg zurahgvi
##   - 30 FPS hyazgaar: utas haluun bolj udaashirahgvi, batarei hemnene

const CFG := "user://device.cfg"
const MODES := ["auto", "low", "high"]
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


## Delgets + FPS (togloom ehlehed, tohirgoo solihod)
## ANHAAR: Compatibility renderer-t scaling_3d_scale AJILLADAGGVI (shalgasan, 4.7.2).
## Orond ni hongon gorimd bvh delgetsiig (UI-tai) 1280x720 suuri hemjeend zuraad utasny
## delgets ruu tomruulna (content_scale_mode = VIEWPORT). 2400x1080 utsand pixel ~3-5 dahin tsoorno.
static func apply_viewport(vp: Viewport) -> void:
	var low := is_low()
	var win := vp.get_window()
	if win:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if low else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	Engine.max_fps = 30 if low else 0
	Engine.physics_ticks_per_second = 30 if low else 60   # 30 FPS-tei taarna, CPU hemnene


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
	# vvl: 40 vvl (tungalag -> davhar zurna) + frame bvrt hodolgono -> hongon gorimd bvr mon nuuna
	var cl := root.find_child("Clouds", true, false)
	if cl:
		(cl as Node3D).visible = false
		cl.process_mode = Node.PROCESS_MODE_DISABLED
		st["clouds_hidden"] = cl.get_child_count()
	# hovdog bolor (15): frame bvrt ergedeg -> zogsooj CPU hemnene
	for n in root.find_children("*", "", true, false):
		var sc: Script = n.get_script()
		if sc and sc.resource_path.ends_with("floating_crystal.gd"):
			n.set_process(false)
	# 3D bichig (182 Label3D): zovhon oirhon
	for n in root.find_children("*", "Label3D", true, false):
		var l := n as Label3D
		l.visibility_range_end = minf(l.visibility_range_end if l.visibility_range_end > 0.0 else 999.0, 28.0)
	for c in root.find_children("*", "Camera3D", true, false):
		(c as Camera3D).far = minf((c as Camera3D).far, LOW_FAR)
	return st
