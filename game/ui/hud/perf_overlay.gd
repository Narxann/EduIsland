class_name PerfOverlay
extends Label
## perf/lite: utsan deer hemjilt haruulna (zuun deed bulan). Hvvhdiin huvilbart oroh yostoi bish.
## FPS | frame ms | CPU (process+physics) ms | draw call | gurvaljin | RAM

var _t := 0.0


func _ready() -> void:
	name = "PerfOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_size_override("font_size", 14)
	add_theme_color_override("font_color", Color(1, 1, 0.6))
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 4)
	position = Vector2(8, 88)
	z_index = 100


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var phys := Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	text = "FPS %d | frame %.0f ms | CPU %.1f+%.1f ms\ndraw %d | tri %dk | obj %d | RAM %d MB | %s" % [
		fps, 1000.0 / maxf(fps, 1.0), proc, phys,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000,
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576,
		"low" if Graphics.is_low() else "high"]
