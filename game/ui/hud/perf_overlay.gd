class_name PerfOverlay
extends VBoxContainer
## perf/lite: utsan deer hemjilt + asaah/untraah tovch (yamar zuil GPU-g gatsaaj bgaag oloh).
## Hvvhdiin huvilbart oroh yostoi bish. Tovch bvr FPS-iig haritsuulahad zoriulsan.
## FPS | frame ms | CPU (process+physics) ms | draw call | gurvaljin | RAM

var _t := 0.0
var _lbl: Label
var _state := {}   # toggle ner -> untraasan eseh
var _saved := {}   # sergeehed heregtei utga


func _ready() -> void:
	name = "PerfOverlay"
	position = Vector2(8, 88)
	z_index = 100
	_lbl = Label.new()
	_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl.add_theme_font_size_override("font_size", 14)
	_lbl.add_theme_color_override("font_color", Color(1, 1, 0.6))
	_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_lbl.add_theme_constant_override("outline_size", 4)
	add_child(_lbl)
	var row := HBoxContainer.new()
	add_child(row)
	for k in [["light", "Гэрэл"], ["fog", "Манан"], ["sky", "Тэнгэр"], ["alpha", "Тунгалаг"], ["far", "Зай 40м"], ["tex", "Текстур"], ["world", "3D"]]:
		var b := Button.new()
		b.text = k[1]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 44)
		b.add_theme_font_size_override("font_size", 14)
		b.toggled.connect(func(on: bool): _toggle(k[0], on))
		row.add_child(b)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var off := []
	for k in _state:
		if _state[k]:
			off.append(k)
	_lbl.text = "FPS %d | frame %.0f ms | CPU %.1f+%.1f ms\ndraw %d | tri %dk | obj %d | RAM %d MB | %s | унтраасан: %s" % [
		fps, 1000.0 / maxf(fps, 1.0), proc, phys,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576,
		"low" if Graphics.is_low() else "high", ", ".join(off) if off else "-"]


func _all(cls: String) -> Array:
	return get_tree().root.find_children("*", cls, true, false)


## on = UNTRAANA (true) / sergeene (false)
func _toggle(what: String, on: bool) -> void:
	_state[what] = on
	match what:
		"light":
			for l in _all("OmniLight3D") + _all("SpotLight3D"):
				(l as Node3D).visible = not on
		"fog", "sky":
			for we in _all("WorldEnvironment"):
				var env: Environment = (we as WorldEnvironment).environment
				if env == null:
					continue
				if what == "fog":
					var key := "fog%d" % env.get_instance_id()
					if on:
						_saved[key] = env.fog_enabled
						env.fog_enabled = false
					else:
						env.fog_enabled = bool(_saved.get(key, env.fog_enabled))
				else:
					# tenger: neg ongotoi fon (procedural sky shader-gvi)
					if on:
						_saved["bg%d" % env.get_instance_id()] = env.background_mode
						env.background_mode = Environment.BG_COLOR
						env.background_color = Color("#9fc6e8")
						env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
						env.ambient_light_color = Color("#c8d8e8")
					else:
						env.background_mode = _saved.get("bg%d" % env.get_instance_id(), Environment.BG_SKY)
						env.ambient_light_source = Environment.AMBIENT_SOURCE_BG
		"alpha":
			# tungalag material-tai (usan orgiluur, shil, vvl, hvrhree) obiektuudiig nuuna
			for g in _all("GeometryInstance3D"):
				if _is_alpha(g):
					(g as Node3D).visible = not on
		"far":
			for c in _all("Camera3D"):
				var cam := c as Camera3D
				if on:
					_saved["far%d" % cam.get_instance_id()] = cam.far
					cam.far = 40.0
				else:
					cam.far = _saved.get("far%d" % cam.get_instance_id(), 260.0)
		"tex":
			# bvh 3D obiektod neg engiin material -> tekstur/normal map-iin achaalal
			for g in _all("GeometryInstance3D"):
				var gi := g as GeometryInstance3D
				if on:
					_saved["mo%d" % gi.get_instance_id()] = gi.material_override
					var m := StandardMaterial3D.new()
					m.albedo_color = Color(0.75, 0.75, 0.7)
					gi.material_override = m
				else:
					gi.material_override = _saved.get("mo%d" % gi.get_instance_id(), null)
		"world":
			# 3D ertontsiig bvhlid ni nuuna (zovhon UI-iin achaalal vldene)
			for w in get_tree().root.find_children("*", "Control", true, false):
				if w.get("scene") is Node3D and w.get("player") != null:
					(w.get("scene") as Node3D).visible = not on


func _is_alpha(g: GeometryInstance3D) -> bool:
	var mats: Array = [g.material_override]
	if g is MeshInstance3D and (g as MeshInstance3D).mesh:
		var mi := g as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			mats.append(mi.get_active_material(i))
	elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh and (g as MultiMeshInstance3D).multimesh.mesh:
		var mm := (g as MultiMeshInstance3D).multimesh.mesh
		for i in mm.get_surface_count():
			mats.append(mm.surface_get_material(i))
	for m in mats:
		if m is BaseMaterial3D and (m as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			return true
		if m is ShaderMaterial:
			return true   # usan orgiluur, vvl zereg shader-uud ihenhdee tungalag
	return false
