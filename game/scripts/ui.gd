class_name UI
extends RefCounted
## Neg ijil stil: "EduIsland 4 aral.html" prototype-iin ungu, font, kartiig dagana.
## Ungu, hemjee uurchluh bol zuvhun end uurchilnu.

const SKY_TOP := Color("#5aa3e0")
const SKY_MID := Color("#d3ebf7")
const SKY_BOT := Color("#f3efe2")
const INK := Color("#1d2733")
const QUIET := Color("#4a525c")
const BLUE := Color("#2f6fde")
const BLUE2 := Color("#1f4fa8")
const GOLD := Color("#f2b705")
const GOLD_BG := Color("#fff3c4")
const KNOW_BG := Color("#e7f0ff")
const LINE := Color("#dde0e3")
const GREEN := Color("#2c8a4f")
const LOCK := Color("#e4e7ea")
const CARD := Color.WHITE
const GLASS := Color(0.06, 0.10, 0.17, 0.70)      # v2: hagas tunglag baraan shil
const GLASS_LINE := Color(1, 1, 1, 0.16)
const ON_GLASS_SUB := Color("#b8c6d9")
const MIN_TOUCH := 96   # 48dp (720px delgets deer x2)

static var _fonts := {}


## Nunito variable font-iig jin (weight)-eer ni avna: 700, 800, 900
static func font(weight := 800) -> Font:
	if not _fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load("res://assets/fonts/Nunito.ttf")
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = fv
	return _fonts[weight]


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(800)
	t.default_font_size = 30
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color("#8a9098"))
	var le := box_style(CARD, 18, LINE, 3)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", box_style(CARD, 18, BLUE, 3))
	return t


static func box_style(bg: Color, radius := 20, border := Color.TRANSPARENT, bw := 0, shadow := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	if shadow > 0:
		# prototype-iin "box-shadow: 0 4px 0" doosh chiglesen suuder
		sb.shadow_color = Color(0, 0, 0, 0.12)
		sb.shadow_size = 1
		sb.shadow_offset = Vector2(0, shadow)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


static func label(text: String, size := 30, color := INK, weight := 800, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## Undsen tsenher tovch (dood taldaa baraan suudertei)
static func primary(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 104)
	b.add_theme_font_override("font", font(900))
	b.add_theme_font_size_override("font_size", 36)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	var n := box_style(BLUE, 32)
	n.shadow_color = BLUE2
	n.shadow_size = 1
	n.shadow_offset = Vector2(0, 8)
	var p: StyleBoxFlat = n.duplicate()
	p.shadow_offset = Vector2(0, 3)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("focus", n)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", box_style(Color("#9aa7bd"), 32))
	return b


## Tsagaan hureetei tovch (songolt, zuvlumj, bagshaas asuuh)
static func ghost(text: String, size := 30) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, MIN_TOUCH)
	b.add_theme_font_override("font", font(800))
	b.add_theme_font_size_override("font_size", size)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, INK)
	b.add_theme_color_override("font_disabled_color", Color("#8a9098"))
	set_ghost_style(b, CARD, LINE)
	return b


static func set_ghost_style(b: Button, bg: Color, border: Color) -> void:
	var n := box_style(bg, 28, border, 4)
	for st in ["normal", "hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, n)
	b.add_theme_stylebox_override("disabled", box_style(Color("#f2f3f5"), 28, LINE, 4))


static func round_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(92, 92)
	b.add_theme_font_override("font", font(900))
	b.add_theme_font_size_override("font_size", 40)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	var sb := box_style(GLASS, 46, GLASS_LINE, 2)
	sb.content_margin_left = 0
	sb.content_margin_right = 0
	for st in ["normal", "hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, sb)
	return b


static func card(bg := CARD, radius := 40) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(bg, radius, Color.TRANSPARENT, 0, 8)
	sb.set_content_margin_all(28)
	p.add_theme_stylebox_override("panel", sb)
	return p


## v2 HUD: hagas tunglag baraan shilen panel
static func glass(radius := 28) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(GLASS, radius, GLASS_LINE, 2)
	sb.set_content_margin_all(22)
	p.add_theme_stylebox_override("panel", sb)
	return p


static func glass_button(text: String, size := 26) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, MIN_TOUCH)
	b.add_theme_font_override("font", font(800))
	b.add_theme_font_size_override("font_size", size)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.4))
	var n := box_style(Color(0.06, 0.10, 0.17, 0.62), 26, Color(0.55, 0.75, 1.0, 0.45), 2)
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, n)
	return b


static func pill(bg: Color, radius := 32) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box_style(bg, radius, Color.TRANSPARENT, 0, 4)
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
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
		fg = Color("#3a2a00")
	var p := PanelContainer.new()
	var sb := box_style(bg, 26)
	sb.set_content_margin_all(0)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(52, 52)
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
