class_name VJoystick
extends Control
## Utsand zoriulsan virtual joystick (zuun dood bulan). value = -1..1 hoorondoh chiglel.
## Komp'yuter deer WASD/sumnii tovchoor ch yavna (world_screen.gd-d).

const R := 100.0   # bariuliin yavah radius (px)

var value := Vector2.ZERO
var _touch := -1   # yamar huruu barij baigaa ve (-2 = hulgana)


func _ready() -> void:
	custom_minimum_size = Vector2(250, 250)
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
	draw_circle(c, R + 22, Color(1, 1, 1, 0.35))
	draw_arc(c, R + 22, 0, TAU, 48, Color(1, 1, 1, 0.8), 4)
	draw_circle(c + value * R, 46, Color(1, 1, 1, 0.92))
	draw_arc(c + value * R, 46, 0, TAU, 32, Color("#2f6fde"), 5)
