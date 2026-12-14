class_name NavRail
extends Control
## Zuun nariin icon rail: gazryn zurag, daalgavar, dvr, tsvnh | tohirgoo.
## Hover / urt darah / songohod neriin tooltip (glass) garna. Idevhtei icon altan gereltei.

const S := preload("res://ui/theme/ui_style.gd")

signal navigate(id: String)

const ITEMS := [
	["map", "gi/treasure-map", "Газрын зураг", "M"],
	["journal", "gi/spell-book", "Даалгаврын тэмдэглэл", "L"],
	["assignments", "gi/scroll-unfurled", "Багшийн даалгавар", ""],
	["character", "gi/wizard-face", "Дүр", "C"],
	["inventory", "gi/knapsack", "Цүнх ба дэлгүүр", "I"],
	["progress", "gi/trophy-cup", "Миний явц", ""],
]

var active := ""
var buttons := {}
var tip: PanelContainer
var _tip_label: Label
var _hide_at := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(80, 0)
	var p := UIB.panel("GlassThin")
	var sb := (p.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)
	var v := UIB.vbox(6)
	p.add_child(v)
	for it in ITEMS:
		v.add_child(_btn(it[0], it[1], it[2] + (" · " + it[3] if it[3] != "" else "")))
	v.add_child(UIB.rule(S.LINE))
	v.add_child(_btn("settings", "lucide/settings", "Тохиргоо"))
	tip = UIB.tip("")
	_tip_label = tip.get_child(0)
	tip.visible = false
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)
	set_active(active)


func _btn(id: String, ic: String, name: String) -> Button:
	var b := Button.new()
	b.name = "Rail_" + id
	b.theme_type_variation = "Rail"
	b.custom_minimum_size = Vector2(60, 60)
	b.tooltip_text = ""   # oorsdiin tooltip (Godot-iin default delgetsiin buland gardag)
	b.focus_mode = Control.FOCUS_NONE
	var i := UIB.icon(ic, 32, S.IVORY)
	i.name = "Icon"
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	i.position -= Vector2(16, 16)
	b.add_child(i)
	b.set_meta("tip", name)
	b.mouse_entered.connect(func(): show_tip(b))
	b.mouse_exited.connect(func(): tip.visible = false)
	b.pressed.connect(func():
		show_tip(b, 1.2)
		AudioManager.play("click", -10.0)
		navigate.emit(id))
	UIB.press_anim(b)
	buttons[id] = b
	return b


func set_active(id: String) -> void:
	active = id
	for k in buttons:
		var b: Button = buttons[k]
		var on: bool = k == id
		b.theme_type_variation = "RailActive" if on else "Rail"
		(b.get_node("Icon") as TextureRect).self_modulate = S.GOLD if on else S.IVORY


## Tooltip: tovchnii baruun tald. sec > 0 bol tsag duusahad alga bolno (huruugaar darsan ved)
func show_tip(b: Button, sec := 0.0) -> void:
	_tip_label.text = b.get_meta("tip")
	tip.visible = true
	tip.reset_size()
	tip.position = Vector2(b.global_position.x - global_position.x + b.size.x + 16, b.global_position.y - global_position.y + (b.size.y - tip.size.y) / 2)
	_hide_at = Time.get_ticks_msec() / 1000.0 + sec if sec > 0 else 0.0


func _process(_d: float) -> void:
	if _hide_at > 0 and Time.get_ticks_msec() / 1000.0 > _hide_at:
		tip.visible = false
		_hide_at = 0.0
