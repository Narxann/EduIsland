class_name UI
extends RefCounted
## Huuchin (A) delgetsvvdiin tuslah. UI v2 (2026-12-12): API hevereeree, haragdah baidal ni
## Design System v2 (UIStyle: navy shil + journal tsaas) ruu shiljsen -> minigame, quiz, lab kart
## logic-iig hondoltgvigeer shine stiltei bolno. Ongo zoovhon UIStyle-ees.

const SKY_TOP := Color("#16303d")      # fon: navy-tengis gradient (arai tsaivar)
const SKY_MID := Color("#21475a")
const SKY_BOT := Color("#2d5d68")
const INK := UIStyle.INK               # tsaasan deerh tekst
const QUIET := Color("#5b6a73")
const BLUE := UIStyle.ACTION           # vndsen vildel (AA contrast)
const BLUE2 := UIStyle.TEAL
const GOLD := UIStyle.GOLD
const GOLD_BG := Color("#f1e6c6")
const KNOW_BG := Color("#dcebe7")
const LINE := Color("#d6c9a6")
const GREEN := Color("#2f7d72")
const LOCK := Color("#d9d3c4")
const CARD := UIStyle.IVORY            # kart = journal tsaas
const GLASS := Color(UIStyle.PANEL, 0.82)
const GLASS_LINE := UIStyle.LINE
const ON_GLASS_SUB := UIStyle.IVORY_DIM
const MIN_TOUCH := 72
const SIZE_K := 0.76   # 0.68 bol kartiin tekst 16px - huuhded jijig bsan   # huuchin (2x) font hemjeeg shine (1x) hemjee ruu

static var _fonts := {}


## Inter (huuchin 700/800/900 -> 600/700/800)
static func font(weight := 800) -> Font:
	var w := 600 if weight <= 700 else (700 if weight <= 800 else 800)
	return UIStyle.font("ui", w)


static func sz(size: int) -> int:
	return maxi(15, int(round(size * SIZE_K)))


static func make_theme() -> Theme:
	return load("res://ui/theme/eduisland_theme.tres")


static func box_style(bg: Color, radius := 20, border := Color.TRANSPARENT, bw := 0, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	# v2: heterhii dugui bish (radius 6..12), hvree 1px
	sb.set_corner_radius_all(clampi(int(radius * 0.4), 6, 12))
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(1)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.22)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.anti_aliasing_size = 1.0
	return sb


static func label(text: String, size := 30, color := INK, weight := 800, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", sz(size))
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Undsen tsenher tovch (dood taldaa baraan suudertei)
static func primary(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "Primary"
	b.custom_minimum_size = Vector2(0, 68)
	b.add_theme_font_size_override("font_size", 22)
	return b


## Tsagaan hureetei tovch (songolt, zuvlumj, bagshaas asuuh)
static func ghost(text: String, size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, MIN_TOUCH - 8)
	b.add_theme_font_override("font", font(800))
	b.add_theme_font_size_override("font_size", sz(size))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.45))
	set_ghost_style(b, Color("#F3EFE6"), LINE)
	return b


static func set_ghost_style(b: Button, bg: Color, border: Color) -> void:
	var n := box_style(bg, 28, border, 4)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("focus", n)
	var hv := n.duplicate() as StyleBoxFlat
	hv.border_color = UIStyle.GOLD
	b.add_theme_stylebox_override("hover", hv)
	var pr := n.duplicate() as StyleBoxFlat
	pr.bg_color = bg.darkened(0.06)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("disabled", box_style(Color(bg, 0.5), 28, LINE, 4))


static func round_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(60, 60)
	b.add_theme_font_override("font", font(900))
	b.add_theme_font_size_override("font_size", 28)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	var sb := box_style(GLASS, 46, GLASS_LINE, 2)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	sb.set_corner_radius_all(30)
	for st in ["normal", "hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, sb)
	return b


static func card(bg := CARD, radius := 40) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(bg, radius, Color(UIStyle.GOLD, 0.6) if bg == CARD else Color.TRANSPARENT, 1 if bg == CARD else 0, 8)
	sb.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", sb)
	return p


## v2 HUD: hagas tunglag baraan shilen panel
static func glass(radius := 28) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(GLASS, radius, GLASS_LINE, 2)
	sb.set_content_margin_all(16)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 12
	p.add_theme_stylebox_override("panel", sb)
	return p


static func glass_button(text: String, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, MIN_TOUCH - 8)
	b.add_theme_font_override("font", font(800))
	b.add_theme_font_size_override("font_size", sz(size))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, UIStyle.IVORY)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	var n := box_style(Color(UIStyle.PANEL, 0.72), 26, Color(UIStyle.IVORY, 0.26), 2)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, n)
	return b


static func pill(bg: Color, radius := 32) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(bg, radius, Color.TRANSPARENT, 0, 0)
	sb.set_corner_radius_all(999)
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	return p


## Uruunii dugaartai dugui (✓ = duussan, shar = odoo, saaral = tsoojtoi)
static func dot(text: String, state: String) -> PanelContainer:
	var bg := LOCK
	var fg := QUIET
	if state == "done":
		bg = GREEN
		fg = Color.WHITE
	elif state == "cur":
		bg = GOLD
		fg = UIStyle.NAVY
	var p := PanelContainer.new()
	var sb := box_style(bg, 26)
	sb.set_content_margin_all(0)
	p.add_theme_stylebox_override("panel", sb)
	sb.set_corner_radius_all(999)
	p.custom_minimum_size = Vector2(40, 40)
	var l := label(text, 26, fg, 900, false)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func vbox(sep := 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func margin(left := 24, top := 0, right := 24, bottom := 24) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.add_theme_constant_override("margin_left", left)
	mc.add_theme_constant_override("margin_top", top)
	mc.add_theme_constant_override("margin_right", right)
	mc.add_theme_constant_override("margin_bottom", bottom)
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return mc


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c
