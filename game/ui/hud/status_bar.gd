class_name StatusBar
extends PanelContainer
## Deed status: Game Points · Fizik · Matematik | medegdel (sync) | profile.
## GameState-ees unshina (bichihgvi). Delgerengvi yavts "progress" delgetsend.

const S := preload("res://ui/theme/ui_style.gd")

signal profile_pressed
signal bell_pressed

var _gp: Label
var _ph: Label
var _ma: Label
var _dot: Control


func _ready() -> void:
	theme_type_variation = "GlassThin"
	var sb := (get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.content_margin_left = 16
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.set_corner_radius_all(S.R_PILL)
	add_theme_stylebox_override("panel", sb)
	var h := UIB.hbox(16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(h)
	_gp = _stat(h, "gi/two-coins", S.GOLD, "Game Points")
	_ph = _stat(h, "gi/atom", S.EMERALD, "Физикийн мэдлэг")
	_ma = _stat(h, "gi/abacus", S.KNOW["math"]["col"], "Математикийн мэдлэг")
	var sep := ColorRect.new()
	sep.color = S.LINE
	sep.custom_minimum_size = Vector2(1, 26)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sep)
	var bell := _icon_button("lucide/bell", "Мэдэгдэл · синк")
	bell.pressed.connect(func(): bell_pressed.emit())
	h.add_child(bell)
	_dot = ColorRect.new()
	(_dot as ColorRect).color = S.GOLD
	_dot.size = Vector2(8, 8)
	_dot.position = Vector2(28, 8)
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bell.add_child(_dot)
	var av := Button.new()
	av.custom_minimum_size = Vector2(48, 48)
	av.tooltip_text = "Профайл"
	var st := S.flat(S.TEAL, S.R_PILL, Color(S.GOLD, 0.7), 1, 0)
	for k in ["normal", "hover", "pressed"]:
		av.add_theme_stylebox_override(k, st)
	av.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := UIB.icon("gi/wizard-face", 30, S.IVORY)
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.position -= Vector2(15, 15)
	av.add_child(ic)
	av.pressed.connect(func(): profile_pressed.emit())
	h.add_child(av)
	GameState.changed.connect(refresh)
	SyncManager.status_changed.connect(func(_p, _o): refresh())
	refresh()


func _stat(h: HBoxContainer, ic: String, col: Color, tip: String) -> Label:
	var x := UIB.hbox(6)
	x.tooltip_text = tip
	x.mouse_filter = Control.MOUSE_FILTER_PASS
	x.add_child(UIB.icon(ic, 24, col))
	var l := UIB.label("0", "Number")
	x.add_child(l)
	h.add_child(x)
	return l


func _icon_button(ic: String, tip: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = "Rail"
	b.custom_minimum_size = Vector2(48, 48)
	b.tooltip_text = tip
	var i := UIB.icon(ic, 24, S.IVORY)
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	i.position -= Vector2(12, 12)
	b.add_child(i)
	return b


func refresh() -> void:
	_gp.text = str(GameState.coins)
	_ph.text = str(int(GameState.knowledge_by.get("physics", 0)))
	_ma.text = str(int(GameState.knowledge_by.get("math", 0)))
	_dot.visible = SyncManager.pending() > 0
