class_name CoachTour
extends Control
## Anhnii udaa hub-d orohod 3 alhamt zaavar (onboarding). Neg l udaa (avatar.tour_done).
## Zoriltot elementiig altan huree-eer todruulna, busad ni baraan.

const S := preload("res://ui/theme/ui_style.gd")

var steps: Array = []      # [[Control, garchig, tailbar]]
var i := 0
var _box: PanelContainer
var _title: Label
var _text: Label
var _count: Label
var _next: Button


static func should_show() -> bool:
	return not bool(GameState.avatar().get("tour_done", false))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_box = UIB.panel("Glass")
	_box.custom_minimum_size = Vector2(440, 0)
	var v := UIB.vbox(8)
	_box.add_child(v)
	_count = UIB.label("", "Overline")
	v.add_child(_count)
	_title = UIB.label("", "H2")
	v.add_child(_title)
	_text = UIB.label("", "Body", true)
	v.add_child(_text)
	var h := UIB.hbox(10)
	var skip := UIB.button("Алгасах", "Tab")
	skip.name = "Skip"
	skip.pressed.connect(finish)
	h.add_child(skip)
	h.add_child(UIB.spacer())
	_next = UIB.button("Дараах", "Primary", "lucide/chevron-right")
	_next.name = "Next"
	_next.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next.pressed.connect(next)
	h.add_child(_next)
	v.add_child(h)
	add_child(_box)
	_show()


func _target_rect() -> Rect2:
	var t = steps[i][0]
	if t == null or not is_instance_valid(t) or not (t as Control).is_visible_in_tree():
		return Rect2()
	return Rect2(t.global_position - global_position, t.size).grow(8)


func _draw() -> void:
	var r := _target_rect()
	var full := Rect2(Vector2.ZERO, size)
	var dim := Color(S.NAVY_DEEP, 0.55)
	if r.size == Vector2.ZERO:
		draw_rect(full, dim)
		return
	# 4 tegsh ontsogtoor baraan (tov ni neeltei)
	draw_rect(Rect2(0, 0, size.x, r.position.y), dim)
	draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), dim)
	draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), dim)
	draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), dim)
	draw_style_box(S.flat(Color(0, 0, 0, 0), S.R, S.GOLD, 2, 0), r)


func _show() -> void:
	_count.text = "ЗААВАР %d / %d" % [i + 1, steps.size()]
	_title.text = steps[i][1]
	_text.text = steps[i][2]
	_next.text = "Эхэлцгээе" if i == steps.size() - 1 else "Дараах"
	await get_tree().process_frame
	var r := _target_rect()
	_box.reset_size()
	var pos := Vector2((size.x - _box.size.x) / 2, size.y - _box.size.y - 130)
	if r.size != Vector2.ZERO:
		# zoriltot elementiin hajuud (delgetsees garahgvi)
		pos = Vector2(r.end.x + 20, r.position.y) if r.position.x < size.x * 0.3 else Vector2((size.x - _box.size.x) / 2, r.end.y + 20)
		pos.x = clampf(pos.x, 16, size.x - _box.size.x - 16)
		pos.y = clampf(pos.y, 16, size.y - _box.size.y - 16)
	_box.position = pos
	queue_redraw()


func next() -> void:
	AudioManager.play("click", -10.0)
	i += 1
	if i >= steps.size():
		finish()
	else:
		_show()


func finish() -> void:
	GameState.avatar()["tour_done"] = true
	SaveManager.save_profiles()
	queue_free()
