class_name UIB
extends RefCounted
## Jijig UI barih tuslah funktsuud (theme variation ashiglana, ongo hardcode hiihgvi).
## Icon: res://assets/ui/icons/<gi|lucide>/<ner>.svg (tsagaan) -> self_modulate-aar budna.

const S := preload("res://ui/theme/ui_style.gd")


static func icon(name: String, px := 28, col := S.IVORY) -> TextureRect:
	var r := TextureRect.new()
	var path := "res://assets/ui/icons/%s.svg" % name
	r.texture = load(path) if ResourceLoader.exists(path) else null
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.self_modulate = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func label(text: String, variation := "Body", wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func panel(variation := "Glass") -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	return p


static func hbox(sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep := 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Shoshgo: icon + too/tekst (coin, medlege, tolov)
static func chip(ic: String, text: String, col := S.IVORY, variation := "Chip", label_var := "Title") -> PanelContainer:
	var p := panel(variation)
	var h := hbox(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(h)
	if ic != "":
		h.add_child(icon(ic, 22, col))
	var l := label(text, label_var)
	h.add_child(l)
	return p


static func button(text: String, variation := "Primary", ic := "", ic_col := Color(0, 0, 0, 0)) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size.y = S.TOUCH - 8
	if ic != "":
		var path := "res://assets/ui/icons/%s.svg" % ic
		if ResourceLoader.exists(path):
			b.icon = load(path)
			b.expand_icon = false
			b.add_theme_constant_override("icon_max_width", 26)
	press_anim(b)
	return b


## Darah animatsi: bogino scale (0.12 s), 3D-d noloohgvi
static func press_anim(b: BaseButton) -> void:
	b.resized.connect(func(): b.pivot_offset = b.size / 2)
	b.button_down.connect(func(): b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.06))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE))


static func bar(value: float, col := S.EMERALD, w := 160) -> ProgressBar:
	var p := ProgressBar.new()
	p.max_value = 1.0
	p.value = value
	p.show_percentage = false
	p.custom_minimum_size = Vector2(w, 6)
	var fill := S.flat(col, S.R_PILL, Color(0, 0, 0, 0), 0, 0)
	p.add_theme_stylebox_override("fill", fill)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


## Dugui yavts (exploration %)
static func ring(value: float, col := S.GOLD, d := 72, text := "") -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(d, d)
	c.draw.connect(func():
		var ctr := c.size / 2
		var r := d / 2.0 - 5
		c.draw_arc(ctr, r, 0, TAU, 64, Color(S.IVORY, 0.12), 5, true)
		c.draw_arc(ctr, r, -PI / 2, -PI / 2 + TAU * clampf(value, 0, 1), 64, col, 5, true)
		var f := S.font("ui", 700)
		var t := text if text != "" else "%d%%" % int(value * 100)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		c.draw_string(f, ctr + Vector2(-w / 2, 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, S.IVORY))
	return c


## Nimgen altan zuraas (journal tusgaarlagch)
static func rule(col := Color(S.GOLD, 0.5)) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Tooltip shig haragdah jijig glass shoshgo (rail-iin baruun tald)
static func tip(text: String) -> PanelContainer:
	var p := panel("Tooltip")
	p.add_child(label(text, "Caption"))
	(p.get_child(0) as Label).add_theme_color_override("font_color", S.IVORY)
	return p


static func margin(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(c)
	return m


## Ankor-oor bairluulah: baruun/dood tald bol dotogshoo ösne
static func place(parent: Control, c: Control, preset: int, off := Vector2.ZERO) -> Control:
	parent.add_child(c)
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT, Control.PRESET_RIGHT_WIDE]:
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER]:
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM, Control.PRESET_BOTTOM_WIDE]:
		c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER_RIGHT, Control.PRESET_CENTER, Control.PRESET_LEFT_WIDE, Control.PRESET_RIGHT_WIDE]:
		c.grow_vertical = Control.GROW_DIRECTION_BOTH
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	c.offset_left += off.x
	c.offset_right += off.x
	c.offset_top += off.y
	c.offset_bottom += off.y
	return c


static func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c
