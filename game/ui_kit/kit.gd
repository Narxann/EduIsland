class_name Kit
extends RefCounted
## EduIsland Design System v1 (2026-12 UI shinechlel)
## Buh ongo, hemjee, button, card end neg dor. Delgets bvr zovhon ene funktsuudiig duudna.
## Gameplay logic-oos tusdaa: ene faile zovhon haragdah baidal.
## Ehleed concept (ui_concept/) deer turshij baigaa, batlagdsanii daraa jinhene delgetsvvd ruu shiljvvlne.

# ---------- Ongo (tokens) ----------
const SKY := Color("#4fb6f5")          # vndsen (primary) - tengeriin tsenher
const SKY_DEEP := Color("#2581d6")     # button-ii dood "hondii" (lip)
const SKY_SOFT := Color("#dff2ff")
const MINT := Color("#36d399")         # amjilt, "Orokh", duussan
const MINT_DEEP := Color("#16a874")
const MINT_SOFT := Color("#dcfaec")
const SUN := Color("#ffc94a")          # coin, ankhaarah, odoo hiih zorilt
const SUN_DEEP := Color("#e8a317")
const SUN_SOFT := Color("#fff4d1")
const CORAL := Color("#ff7b6b")        # zoolon anhaaruulga (shiitgel bish)
const CORAL_SOFT := Color("#ffe6e2")
const CREAM := Color("#fffaf0")        # card-iin fon
const CREAM_2 := Color("#fdf0d8")
const INK := Color("#22304d")          # vndsen tekst
const INK_SOFT := Color("#62708f")     # tailbar tekst
const LINE := Color("#eadfca")
const WHITE := Color.WHITE
const LOCKED := Color("#c9cfdb")

# Aral / hicheel bvriin ongo (map, hicheeliin card, icon)
const SUBJECT := {
	"physics": {"name": "Физик", "col": Color("#ff9f43"), "deep": Color("#e07b16"), "soft": Color("#ffecd6"), "icon": "bolt"},
	"math": {"name": "Математик", "col": Color("#8c7bff"), "deep": Color("#6a55e8"), "soft": Color("#ebe7ff"), "icon": "ruler"},
	"science": {"name": "Шинжлэх ухаан", "col": SKY, "deep": SKY_DEEP, "soft": SKY_SOFT, "icon": "flask"},
	"magic": {"name": "Шидийн арал", "col": Color("#ff7bc2"), "deep": Color("#e0529f"), "soft": Color("#ffe3f2"), "icon": "star"},
	"adventure": {"name": "Адал явдал", "col": MINT, "deep": MINT_DEEP, "soft": MINT_SOFT, "icon": "compass"},
}

# ---------- Hemjee ----------
const R_S := 14
const R_M := 22
const R_L := 30
const R_PILL := 999
const SP := [0, 4, 8, 12, 16, 24, 32, 48]   # spacing shat: SP[4] = 16
const F_DISPLAY := 44
const F_H1 := 32
const F_H2 := 26
const F_BODY := 22
const F_SMALL := 18
const TOUCH := 84            # hamgiin baga darah talbai (~9 mm 6" utsan deer)
const LIP := 6               # chunky button-ii dood zuzaan

static var _fonts := {}


static func font(weight := 800) -> Font:
	if not _fonts.has(weight):
		var fv := FontVariation.new()
		fv.base_font = load("res://assets/fonts/Nunito.ttf")
		fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_fonts[weight] = fv
	return _fonts[weight]


# ---------- Stylebox ----------
## Card: cream fon, tsagaan hvree, zoolon suuder
static func card_style(bg := CREAM, radius := R_L, border := WHITE, bw := 4, shadow := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.shadow_color = Color(0.13, 0.19, 0.30, 0.18)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, shadow * 0.5)
	sb.set_content_margin_all(SP[5])
	sb.anti_aliasing_size = 1.2
	return sb


## Chunky button: deed tal = ongo, dood tal = baraan "hondii" (3D medremj)
static func chunky_style(face: Color, lip: Color, radius := R_M, lip_h := LIP) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = face
	sb.set_corner_radius_all(radius)
	sb.border_color = lip
	sb.border_width_bottom = lip_h
	sb.content_margin_left = SP[5]
	sb.content_margin_right = SP[5]
	sb.content_margin_top = SP[3]
	sb.content_margin_bottom = SP[3] + lip_h
	sb.shadow_color = Color(0.13, 0.19, 0.30, 0.16)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 4)
	sb.anti_aliasing_size = 1.2
	return sb


# ---------- Element-vvd ----------
static func label(text: String, size := F_BODY, color := INK, weight := 800, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Tom garchig: tsagaan tekst + baraan outline (3D ertonts deer ch unshigdana)
static func title(text: String, size := F_DISPLAY, outline := INK) -> Label:
	var l := label(text, size, WHITE, 900)
	l.add_theme_color_override("font_outline_color", outline)
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.25))
	l.add_theme_constant_override("shadow_offset_y", 4)
	return l


static func card(bg := CREAM, radius := R_L) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", card_style(bg, radius))
	return p


## Chunky button + darah animatsi (jijigrej, "boing" gej butsna). Icon songoltoi.
static func button(text: String, face := SKY, lip := SKY_DEEP, icon := "", size := F_H2, text_col := WHITE) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, TOUCH)
	b.add_theme_font_override("font", font(900))
	b.add_theme_font_size_override("font_size", size)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, text_col)
	b.add_theme_stylebox_override("normal", chunky_style(face, lip))
	b.add_theme_stylebox_override("hover", chunky_style(face.lightened(0.08), lip))
	b.add_theme_stylebox_override("focus", chunky_style(face, lip))
	var pr := chunky_style(face.darkened(0.04), lip, R_M, 2)
	pr.content_margin_top += LIP - 2
	b.add_theme_stylebox_override("pressed", pr)
	if icon != "":
		var ic := KitIcon.make(icon, 34, text_col)
		b.icon = ic.to_texture()
		b.add_theme_constant_override("h_separation", 12)
	add_press_anim(b)
	return b


## Darah animatsi: zovhon scale (performance-d hongon)
static func add_press_anim(c: Control) -> void:
	c.resized.connect(func(): c.pivot_offset = c.size / 2)
	c.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			var tw := c.create_tween()
			if ev.pressed:
				tw.tween_property(c, "scale", Vector2(0.94, 0.94), 0.06)
			else:
				tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))


## Dugui icon button + doorh label (hub-iin navigatsi)
static func round_button(icon: String, text: String, face := WHITE, icon_col := SKY_DEEP, lip := Color("#d9cdb4"), key := "") -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var b := Button.new()
	b.custom_minimum_size = Vector2(TOUCH, TOUCH)
	var st := chunky_style(face, lip, R_PILL)
	st.set_content_margin_all(0)
	b.add_theme_stylebox_override("normal", st)
	b.add_theme_stylebox_override("hover", st)
	b.add_theme_stylebox_override("pressed", st)
	b.add_theme_stylebox_override("focus", st)
	b.icon = KitIcon.make(icon, 44, icon_col).to_texture()
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = false
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_press_anim(b)
	v.add_child(b)
	var l := title(text, F_SMALL, INK)
	l.add_theme_constant_override("outline_size", 7)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	if key != "":
		var k := pill(key, Color(0.13, 0.19, 0.30, 0.55), WHITE, 14)
		k.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(k)
	return v


## Jijig "pill" shoshgo (coin, ongo, tolov)
static func pill(text: String, bg: Color, fg := INK, size := F_SMALL, icon := "", icon_col := Color.TRANSPARENT) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(R_PILL)
	sb.content_margin_left = 14
	sb.content_margin_right = 16
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.anti_aliasing_size = 1.2
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon != "":
		h.add_child(KitIcon.make(icon, size + 8, icon_col if icon_col.a > 0 else fg))
	var l := label(text, size, fg, 900)
	h.add_child(l)
	p.add_child(h)
	return p


## Yavtsiin zuraas (progress bar)
static func bar(value: float, col: Color, w := 200, h := 16, bg := Color(0, 0, 0, 0.08)) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.draw.connect(func():
		c.draw_style_box(_round(bg, h / 2), Rect2(Vector2.ZERO, c.size))
		if value > 0.0:
			c.draw_style_box(_round(col, h / 2), Rect2(Vector2.ZERO, Vector2(maxf(h, c.size.x * clampf(value, 0, 1)), c.size.y)))
			c.draw_rect(Rect2(Vector2(h * 0.5, 3), Vector2(maxf(0, c.size.x * clampf(value, 0, 1) - h), 3)), Color(1, 1, 1, 0.35)))
	return c


static func _round(col: Color, r: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(r)
	sb.anti_aliasing_size = 1.2
	return sb


## Odod (0..3) - level duussan vnelgee
static func stars(n: int, size := 30) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 2)
	for i in 3:
		h.add_child(KitIcon.make("star", size, SUN if i < n else Color(0, 0, 0, 0.15)))
	return h


static func hbox(sep := SP[3]) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep := SP[3]) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
