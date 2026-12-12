class_name VJoystick
extends Control
## Utsand zoriulsan virtual joystick (zuun dood bulan). value = -1..1 hoorondoh chiglel.
## Komp'yuter deer WASD/sumnii tovchoor ch yavna (world_screen.gd-d).

const R := 72.0   # bariuliin yavah radius (px)

var value := Vector2.ZERO
var _touch := -1   # yamar huruu barij baigaa ve (-2 = hulgana)


func _ready() -> void:
	custom_minimum_size = Vector2(200, 200)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _touch == -1:
			_touch = ev.index
			_move(ev.position)
		elif not ev.pressed and ev.index == _touch:
			_release()
	elif ev is InputEventScreenDrag and ev.index == _touch:
		_move(ev.position)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed and _touch == -1:
			_touch = -2
			_move(ev.position)
		elif not ev.pressed and _touch == -2:
			_release()
	elif ev is InputEventMouseMotion and _touch == -2:
		_move(ev.position)
	accept_event()


func _move(p: Vector2) -> void:
	var d := p - size / 2
	if d.length() > R:
		d = d.normalized() * R
	value = d / R
	queue_redraw()


func _release() -> void:
	_touch = -1
	value = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var c := size / 2
	# v2: nimgen navy tsagirag + ivory bariul, altan hvree
	draw_circle(c, R + 10, Color(UIStyle.NAVY, 0.38))
	draw_arc(c, R + 10, 0, TAU, 72, Color(UIStyle.IVORY, 0.4), 1.5, true)
	draw_arc(c, R - 6, 0, TAU, 72, Color(UIStyle.GOLD, 0.28), 1.0, true)
	draw_circle(c + value * R, 36, Color(UIStyle.IVORY, 0.9))
	draw_arc(c + value * R, 36, 0, TAU, 48, UIStyle.GOLD, 2.0, true)
