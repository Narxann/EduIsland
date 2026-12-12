class_name UIStyle
extends RefCounted
## EduIsland Design System v2: "Glass + Adventure Journal" (teen, nuutslag, tseverhen)
## Ongo, font, button, panel-iin bvh dvrem ene faile-d. tools/build_theme.gd ene-eer
## res://ui/theme/eduisland_theme.tres-iig vvsgene -> delgets bvr theme_type_variation-aar ashiglana.
## Gameplay logic-d hamaarahgvi.

# ---------- Ongo: 1 vndsen, 1 hoyordogch, 1 accent + 3 tuslah ----------
const NAVY := Color("#172B3A")      # VNDSEN: glass panel, fon
const TEAL := Color("#245B62")      # HOYORDOGCH: songoson, idevhtei gadarguu
const EMERALD := Color("#4C9B91")   # Fizik medlege, amjilt (icon, accent)
## Primary tovchnii fon: emerald-iin baraan shat -> ivory tekst WCAG AA (4.9:1). Emerald deer 2.6:1 baisan.
const ACTION := Color("#276B62")
const GOLD := Color("#D5B66B")      # ACCENT: coin, idevhtei gerel, chuhal tovch (bag ashiglana)
const IVORY := Color("#E9E4D8")     # Tekst (baraan deer), journal tsaas
const VIOLET := Color("#796C9C")    # Matematik medlege, nuuts / tvgjeetei bvs

const NAVY_DEEP := Color("#0E1C27")
## Tsesnii (panel) ongo: navy-aas arai tsaivar, tengis-tsenher tolgoi (hereglegch: "heterhii baraan")
const PANEL := Color("#2A4E5C")
const PANEL_DEEP := Color("#1F3E4B")
const INK := Color("#1C2A33")       # journal tsaasan deerh tekst
const IVORY_DIM := Color(0.914, 0.894, 0.847, 0.82)   # 0.66 bol 4.1:1 -> 0.82 = 5.2:1
const LINE := Color(0.914, 0.894, 0.847, 0.2)   # glass-iin nimgen hvree
const DANGER := Color("#C8685A")    # aldaa (zoolon, shiitgel bish)

# Zereglel (inventory)
const RARITY := {
	"common": IVORY_DIM, "rare": EMERALD, "epic": VIOLET, "legendary": GOLD,
}
const RARITY_NAME := {"common": "Энгийн", "rare": "Ховор", "epic": "Онцгой", "legendary": "Домогт"}

# Medlegiin tusdaa ongo (Fizik / Matematik holihgvi)
const KNOW := {
	"physics": {"name": "Физик", "col": EMERALD, "icon": "gi/atom"},
	"math": {"name": "Математик", "col": Color("#9C8FC4"), "icon": "gi/abacus"},
}

# ---------- Hemjee ----------
const R := 12            # vndsen radius (heterhii dugui bish)
const R_S := 8
const R_PILL := 999
const PAD := 16
const TOUCH := 72        # min darah talbai (landscape 720p ~8 mm)
const F_DISPLAY := 46    # Cormorant
const F_H1 := 34         # Cormorant
const F_H2 := 26         # Cormorant
const F_TITLE := 20      # Inter 700
const F_BODY := 18       # Inter 400/600
const F_SMALL := 15
const F_OVER := 13       # OVERLINE (tom useg)

static var _f := {}


static func font(kind := "ui", weight := 600) -> Font:
	var key := "%s%d" % [kind, weight]
	if not _f.has(key):
		var path := "res://assets/ui/fonts/Inter-%d.ttf" % weight if kind == "ui" else "res://assets/ui/fonts/CormorantGaramond-%d.ttf" % weight
		_f[key] = load(path)
	return _f[key]


# ---------- StyleBox ----------
## Glass: hagas tunglag navy + nimgen tsaivar hvree + zoolon suuder (blur shader-gvi)
static func glass(alpha := 0.78, radius := R, border := LINE, shadow := 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PANEL, alpha)
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0, 0, 0, 0.32)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, 4)
	sb.set_content_margin_all(PAD)
	sb.anti_aliasing_size = 1.0
	return sb


## Journal: huudasny tsaas (ivory) + altan nimgen hvree
static func paper(radius := R_S) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = IVORY
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(GOLD, 0.7)
	sb.set_border_width_all(1)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 6)
	sb.set_content_margin_all(PAD + 8)
	return sb


static func flat(bg: Color, radius := R, border := Color(0, 0, 0, 0), bw := 0, pad := PAD) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_content_margin_all(pad)
	sb.anti_aliasing_size = 1.0
	return sb


static func _btn(bg: Color, border: Color, bw := 1) -> StyleBoxFlat:
	var sb := flat(bg, R_S, border, bw, 0)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


# ---------- Theme ----------
static func build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font("ui", 600)
	t.default_font_size = F_BODY
	# Label
	t.set_color("font_color", "Label", IVORY)
	for v in [["H1", "head", 700, F_H1, IVORY], ["H2", "ui", 700, 24, IVORY], ["Display", "head", 700, F_DISPLAY, IVORY],
			["Title", "ui", 700, F_TITLE, IVORY], ["Body", "ui", 400, F_BODY, IVORY], ["Caption", "ui", 600, F_SMALL, IVORY_DIM],
			["Overline", "ui", 700, F_OVER, GOLD], ["InkH2", "head", 700, F_H2, INK], ["InkBody", "ui", 400, F_BODY, INK],
			["InkCaption", "ui", 600, F_SMALL, Color(INK, 0.78)], ["InkOverline", "ui", 700, F_OVER, Color("#8A6A22")], ["Number", "ui", 700, F_TITLE, IVORY]]:
		t.set_type_variation(v[0], "Label")
		t.set_font("font", v[0], font(v[1], v[2]))
		t.set_font_size("font_size", v[0], v[3])
		t.set_color("font_color", v[0], v[4])
	# Panel-uud
	t.set_stylebox("panel", "PanelContainer", glass())
	for v in [["Glass", glass()], ["GlassThin", glass(0.62, R, LINE, 8)], ["Journal", paper()],
			["Slot", flat(Color(PANEL_DEEP, 0.75), R_S, LINE, 1, 8)], ["Chip", flat(Color(IVORY, 0.08), R_PILL, LINE, 1, 6)],
			["ChipGold", flat(Color(GOLD, 0.16), R_PILL, Color(GOLD, 0.55), 1, 6)], ["Tooltip", flat(Color(PANEL_DEEP, 0.95), R_S, Color(GOLD, 0.5), 1, 10)]]:
		t.set_type_variation(v[0], "PanelContainer")
		t.set_stylebox("panel", v[0], v[1])
	(t.get_stylebox("panel", "Chip") as StyleBoxFlat).content_margin_left = 12
	(t.get_stylebox("panel", "Chip") as StyleBoxFlat).content_margin_right = 14
	(t.get_stylebox("panel", "ChipGold") as StyleBoxFlat).content_margin_left = 12
	(t.get_stylebox("panel", "ChipGold") as StyleBoxFlat).content_margin_right = 14
	# Button: Primary (emerald), Ghost, Gold (hudaldan avah), Rail (icon rail)
	var kinds := {
		"Button": [ACTION, Color(IVORY, 0.0), IVORY],
		"Primary": [ACTION, Color(IVORY, 0.0), IVORY],
		"Ghost": [Color(PANEL, 0.7), Color(IVORY, 0.26), IVORY],
		"Gold": [GOLD, Color(GOLD, 0.0), NAVY],
		"InkGhost": [Color(INK, 0.06), Color(INK, 0.2), INK],
	}
	for k in kinds:
		var c: Array = kinds[k]
		if k != "Button":
			t.set_type_variation(k, "Button")
		t.set_stylebox("normal", k, _btn(c[0], c[1]))
		t.set_stylebox("hover", k, _btn((c[0] as Color).lightened(0.08), c[1]))
		t.set_stylebox("pressed", k, _btn((c[0] as Color).darkened(0.12), c[1]))
		t.set_stylebox("focus", k, _btn(c[0], Color(GOLD, 0.8), 2))
		t.set_stylebox("disabled", k, _btn(Color(c[0], 0.35), c[1]))
		t.set_font("font", k, font("ui", 700))
		t.set_font_size("font_size", k, F_TITLE)
		for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			t.set_color(st, k, c[2])
		t.set_color("font_disabled_color", k, Color(c[2], 0.5))
		t.set_constant("h_separation", k, 10)
		t.set_color("icon_normal_color", k, c[2])
		t.set_color("icon_hover_color", k, c[2])
		t.set_color("icon_pressed_color", k, c[2])
	# Rail: zovhon icon, idevhtei bol teal fon + altan hvree
	t.set_type_variation("Rail", "Button")
	t.set_stylebox("normal", "Rail", flat(Color(0, 0, 0, 0), R_S, Color(0, 0, 0, 0), 0, 0))
	t.set_stylebox("hover", "Rail", flat(Color(IVORY, 0.08), R_S, Color(0, 0, 0, 0), 0, 0))
	t.set_stylebox("pressed", "Rail", flat(Color("#2f6a72"), R_S, Color(GOLD, 0.7), 1, 0))
	t.set_stylebox("focus", "Rail", StyleBoxEmpty.new())
	t.set_type_variation("RailActive", "Button")
	var act := flat(Color("#2f6a72", 0.95), R_S, Color(GOLD, 0.8), 1, 0)
	act.shadow_color = Color(GOLD, 0.35)
	act.shadow_size = 10
	for s in ["normal", "hover", "pressed"]:
		t.set_stylebox(s, "RailActive", act)
	t.set_stylebox("focus", "RailActive", StyleBoxEmpty.new())
	# Tab (segment)
	t.set_type_variation("Tab", "Button")
	t.set_stylebox("normal", "Tab", _btn(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	t.set_stylebox("hover", "Tab", _btn(Color(IVORY, 0.06), Color(0, 0, 0, 0), 0))
	t.set_stylebox("pressed", "Tab", _btn(Color(IVORY, 0.1), Color(0, 0, 0, 0), 0))
	t.set_stylebox("focus", "Tab", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Tab", _btn(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	t.set_color("font_disabled_color", "Tab", Color(IVORY, 0.4))
	t.set_color("font_color", "Tab", IVORY_DIM)
	t.set_color("font_hover_color", "Tab", IVORY)
	t.set_font("font", "Tab", font("ui", 700))
	t.set_font_size("font_size", "Tab", F_BODY)
	t.set_type_variation("TabActive", "Button")
	var ta := _btn(Color(IVORY, 0.1), Color(0, 0, 0, 0), 0)
	ta.border_color = GOLD
	ta.border_width_bottom = 2
	for s in ["normal", "hover", "pressed"]:
		t.set_stylebox(s, "TabActive", ta)
	t.set_stylebox("focus", "TabActive", StyleBoxEmpty.new())
	t.set_color("font_color", "TabActive", IVORY)
	t.set_color("font_hover_color", "TabActive", IVORY)
	t.set_font("font", "TabActive", font("ui", 700))
	t.set_font_size("font_size", "TabActive", F_BODY)
	# ProgressBar (nimgen)
	var pbg := flat(Color(IVORY, 0.12), R_PILL, Color(0, 0, 0, 0), 0, 0)
	pbg.content_margin_top = 3
	pbg.content_margin_bottom = 3
	t.set_stylebox("background", "ProgressBar", pbg)
	t.set_stylebox("fill", "ProgressBar", flat(EMERALD, R_PILL, Color(0, 0, 0, 0), 0, 0))
	t.set_constant("outline_size", "ProgressBar", 0)
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))
	# Tooltip
	t.set_stylebox("panel", "TooltipPanel", flat(Color(PANEL_DEEP, 0.95), R_S, Color(GOLD, 0.5), 1, 10))
	t.set_color("font_color", "TooltipLabel", IVORY)
	t.set_font("font", "TooltipLabel", font("ui", 600))
	t.set_font_size("font_size", "TooltipLabel", F_SMALL)
	# LineEdit (nerer oruulah g.m.) - tsaasan deer
	var le := flat(Color("#F3EFE6"), R_S, Color("#d6c9a6"), 1, 12)
	t.set_stylebox("normal", "LineEdit", le)
	var lf := flat(Color("#F3EFE6"), R_S, GOLD, 2, 12)
	t.set_stylebox("focus", "LineEdit", lf)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.45))
	t.set_font_size("font_size", "LineEdit", F_TITLE)
	t.set_color("caret_color", "LineEdit", INK)
	# ScrollBar nimgen
	t.set_stylebox("scroll", "VScrollBar", flat(Color(IVORY, 0.05), R_PILL, Color(0, 0, 0, 0), 0, 2))
	t.set_stylebox("grabber", "VScrollBar", flat(Color(IVORY, 0.3), R_PILL, Color(0, 0, 0, 0), 0, 2))
	return t
