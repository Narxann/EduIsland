class_name ConceptScreens
extends RefCounted
## UI shinechlel - CONCEPT (mockup). Togloomd holbogdoogvi, zovhon zurag avah zoriulalttai.
## Batlagdsanii daraa ene builder-vvdiig jinhene delgets ruu shiljvvlne (logic-iig hondohgvi).
## Ogogdol: GameState, ContentLoader, StationInfo-oos unshina (bichihgvi).

const K := preload("res://ui_kit/kit.gd")


## Autoload-iig ner-eer ni avna (-s script-ees duudahad identifier bolj amjaagvi baidag)
static func _al(n: String) -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("/root/" + n)


static func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c


static func _at(parent: Control, c: Control, preset: int, offset := Vector2.ZERO) -> Control:
	parent.add_child(c)
	# baruun/dood tald bairlah bol tom bolohdoo zvvn/deeshee ösne (delgetsees garahgvi)
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT, Control.PRESET_RIGHT_WIDE]:
		c.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER]:
		c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM]:
		c.grow_vertical = Control.GROW_DIRECTION_BEGIN
	elif preset in [Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER_RIGHT, Control.PRESET_CENTER]:
		c.grow_vertical = Control.GROW_DIRECTION_BOTH
	c.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	c.offset_left += offset.x
	c.offset_right += offset.x
	c.offset_top += offset.y
	c.offset_bottom += offset.y
	return c


static func _margin(c: Control, l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	m.add_child(c)
	return m


## Hagas tunglag cream "shil" panel (Hub A)
static func glass(radius := Kit.R_L) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := Kit.card_style(Color(1, 0.98, 0.94, 0.86), radius, Color(1, 1, 1, 0.9), 3, 8)
	sb.set_content_margin_all(Kit.SP[3])
	p.add_theme_stylebox_override("panel", sb)
	return p


static func _circle_icon(icon: String, bg: Color, fg := Kit.WHITE, d := 64) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(Kit.R_PILL)
	sb.border_color = Kit.WHITE
	sb.set_border_width_all(4)
	sb.anti_aliasing_size = 1.2
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(d, d)
	var ic := KitIcon.make(icon, int(d * 0.58), fg)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(ic)
	return p


# =====================================================================
# Hub-iin niitlog hesguud
# =====================================================================
static func player_badge() -> Control:
	var g := glass(Kit.R_PILL)
	var h := Kit.hbox(Kit.SP[3])
	g.add_child(h)
	h.add_child(_circle_icon("hat", Kit.SUBJECT["math"]["col"], Kit.WHITE, 64))
	var v := Kit.vbox(2)
	h.add_child(v)
	var name: String = _al("GameState").profile().get("nickname", "Сурагч")
	v.add_child(Kit.label(name, Kit.F_H2, Kit.INK, 900))
	var lv := Kit.hbox(8)
	lv.add_child(Kit.pill("Түвшин 3", Kit.SKY_SOFT, Kit.SKY_DEEP, 15))
	var b := Kit.bar(0.62, Kit.SKY, 110, 12)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lv.add_child(b)
	v.add_child(lv)
	h.add_child(Control.new())
	return g


static func resources(compact := false) -> Control:
	var h := Kit.hbox(Kit.SP[2])
	var coin := Kit.pill(str(max(_al("GameState").coins, 60)), Kit.CREAM, Kit.INK, Kit.F_H2, "coin", Kit.SUN)
	var know := Kit.pill("12", Kit.CREAM, Kit.INK, Kit.F_H2, "spark", Kit.SUBJECT["math"]["col"])
	for p in [coin, know]:
		(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Kit.WHITE
		(p.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(3)
		(p.get_theme_stylebox("panel") as StyleBoxFlat).shadow_color = Color(0.13, 0.19, 0.3, 0.18)
		(p.get_theme_stylebox("panel") as StyleBoxFlat).shadow_size = 6
		p.custom_minimum_size.y = 60
		h.add_child(p)
	h.add_child(_icon_btn("bell", Kit.CREAM, Kit.SKY_DEEP, 2))
	h.add_child(_icon_btn("menu", Kit.CREAM, Kit.INK))
	return h


## Jijig dugui icon button (+ ulaan toony badge)
static func _icon_btn(icon: String, face: Color, col: Color, badge := 0, d := 64) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(d, d)
	var b := Button.new()
	var st := Kit.chunky_style(face, Color("#d9cdb4"), Kit.R_PILL, 4)
	st.set_content_margin_all(0)
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	b.icon = KitIcon.tex(icon, int(d * 0.55), col)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.size = Vector2(d, d)
	Kit.add_press_anim(b)
	wrap.add_child(b)
	if badge > 0:
		var bd := Kit.pill(str(badge), Kit.CORAL, Kit.WHITE, 14)
		bd.position = Vector2(d - 24, -6)
		wrap.add_child(bd)
	return wrap


static func joystick() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(200, 200)
	c.draw.connect(func():
		var ctr := c.size / 2
		c.draw_circle(ctr, 96, Color(1, 0.98, 0.94, 0.35))
		c.draw_arc(ctr, 96, 0, TAU, 64, Color(1, 1, 1, 0.85), 5, true)
		for i in 4:
			var a := i * PI / 2
			c.draw_circle(ctr + Vector2(cos(a), sin(a)) * 74, 5, Color(1, 1, 1, 0.7))
		c.draw_circle(ctr + Vector2(0, 6), 42, Kit.SKY_DEEP)
		c.draw_circle(ctr, 42, Kit.WHITE)
		c.draw_circle(ctr, 30, Kit.SKY_SOFT))
	return c


static func action_cluster(text := "Нээх", icon := "play") -> Control:
	var v := Kit.vbox(Kit.SP[3])
	v.alignment = BoxContainer.ALIGNMENT_END
	var act := Kit.button("E · " + text, Kit.MINT, Kit.MINT_DEEP, icon, Kit.F_H1)
	act.custom_minimum_size = Vector2(250, 96)
	v.add_child(act)
	var row := Kit.hbox(Kit.SP[3])
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Kit.round_button("eye", "Камер", Kit.CREAM, Kit.INK))
	row.add_child(Kit.round_button("up", "Үсрэх", Kit.CREAM, Kit.INK))
	v.add_child(row)
	return v


# =====================================================================
# HUB A: "Tengeriin shil" - zuun talyn bosoo nav, deed tald zorilt
# =====================================================================
static func hub_a() -> Control:
	var root := _full(Control.new())
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(root, player_badge(), Control.PRESET_TOP_LEFT, Vector2(24, 20))
	_at(root, resources(), Control.PRESET_TOP_RIGHT, Vector2(-24, 22))
	# Zorilt (quest) - deed dund
	var q := quest_ribbon()
	_at(root, q, Control.PRESET_CENTER_TOP, Vector2(0, 22))
	# zuun talyn nav
	var nav := Kit.vbox(Kit.SP[3])
	nav.add_child(Kit.round_button("map", "Газрын зураг", Kit.SKY, Kit.WHITE, Kit.SKY_DEEP))
	nav.add_child(Kit.round_button("book", "Хичээлүүд", Kit.SUN, Kit.WHITE, Kit.SUN_DEEP))
	nav.add_child(Kit.round_button("hat", "Миний дүр", Kit.SUBJECT["math"]["col"], Kit.WHITE, Kit.SUBJECT["math"]["deep"]))
	# Delguur "Minii dvr" dotor (joystick-toi davhtsahgvi, 3 tovch hangalttai)
	_at(root, nav, Control.PRESET_TOP_LEFT, Vector2(30, 116))
	_at(root, joystick(), Control.PRESET_BOTTOM_LEFT, Vector2(16, -16))
	_at(root, action_cluster(), Control.PRESET_BOTTOM_RIGHT, Vector2(-24, -20))
	# bvsiin ner - zoolon
	var zone := Kit.title("Шинжлэх ухааны талбай", Kit.F_H2, Kit.SKY_DEEP)
	_at(root, zone, Control.PRESET_CENTER_BOTTOM, Vector2(0, -24))
	return root


static func quest_ribbon() -> Control:
	var p := PanelContainer.new()
	var sb := Kit.chunky_style(Kit.SUN, Kit.SUN_DEEP, Kit.R_PILL, 6)
	sb.content_margin_left = 10
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 14
	sb.border_color = Kit.SUN_DEEP
	p.add_theme_stylebox_override("panel", sb)
	var h := Kit.hbox(Kit.SP[3])
	p.add_child(h)
	h.add_child(_circle_icon("flask", Kit.SKY, Kit.WHITE, 58))
	var v := Kit.vbox(0)
	v.add_child(Kit.label("ДАРААГИЙН ЗОРИЛГО", 14, Color("#7a5200"), 900))
	v.add_child(Kit.label("Станц 1 · Дундаж хурд", Kit.F_H2, Kit.INK, 900))
	h.add_child(v)
	var d := Kit.pill("24 м", Kit.WHITE, Kit.INK, Kit.F_SMALL, "pin", Kit.CORAL)
	d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(d)
	return p


# =====================================================================
# HUB B: "Adal yavdlyn samber" - dood dock, zuun tald zorilgyn jagsaalt
# =====================================================================
static func hub_b() -> Control:
	var root := _full(Control.new())
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# bvsiin ner - tug (banner)
	var ban := Kit.vbox(0)
	ban.add_child(Kit.title("Шинжлэх ухааны талбай", 36, Kit.SKY_DEEP))
	var sub := Kit.hbox(8)
	sub.add_child(Kit.pill("Science District", Kit.WHITE, Kit.SKY_DEEP, 15, "flask", Kit.SKY))
	sub.add_child(Kit.pill("2 / 10 станц", Kit.MINT_SOFT, Kit.MINT_DEEP, 15, "check", Kit.MINT))
	ban.add_child(sub)
	_at(root, ban, Control.PRESET_TOP_LEFT, Vector2(28, 18))
	# baruun deed: neg capsule
	var cap := Kit.card(Color(1, 0.98, 0.94, 0.92), Kit.R_PILL)
	(cap.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(8)
	(cap.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 18
	var ch := Kit.hbox(Kit.SP[4])
	cap.add_child(ch)
	for it in [["coin", "60", Kit.SUN], ["spark", "12", Kit.SUBJECT["math"]["col"]]]:
		var x := Kit.hbox(6)
		x.add_child(KitIcon.make(it[0], 36, it[2]))
		x.add_child(Kit.label(it[1], Kit.F_H2, Kit.INK, 900))
		ch.add_child(x)
	ch.add_child(_icon_btn("bell", Kit.SKY_SOFT, Kit.SKY_DEEP, 2, 56))
	ch.add_child(_icon_btn("menu", Kit.SKY_SOFT, Kit.INK, 0, 56))
	_at(root, cap, Control.PRESET_TOP_RIGHT, Vector2(-24, 20))
	# zuun: daalgavryn jagsaalt
	_at(root, quest_list(), Control.PRESET_TOP_LEFT, Vector2(28, 126))
	# dood dock
	var dock := Kit.hbox(Kit.SP[4])
	for it in [["map", "Газрын зураг", Kit.SKY, Kit.SKY_DEEP], ["book", "Хичээл", Kit.SUN, Kit.SUN_DEEP],
			["hat", "Миний дүр", Kit.SUBJECT["math"]["col"], Kit.SUBJECT["math"]["deep"]], ["bag", "Дэлгүүр", Kit.MINT, Kit.MINT_DEEP]]:
		dock.add_child(_dock_btn(it[0], it[1], it[2], it[3]))
	_at(root, dock, Control.PRESET_CENTER_BOTTOM, Vector2(0, -18))
	_at(root, joystick(), Control.PRESET_BOTTOM_LEFT, Vector2(16, -16))
	var act := Kit.button("E · Нээх", Kit.MINT, Kit.MINT_DEEP, "play", Kit.F_H2)
	act.custom_minimum_size = Vector2(200, 88)
	var r := Kit.vbox(Kit.SP[3])
	r.add_child(act)
	var row := Kit.hbox(Kit.SP[3])
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(_icon_btn("eye", Kit.CREAM, Kit.INK, 0, 72))
	row.add_child(_icon_btn("up", Kit.CREAM, Kit.INK, 0, 72))
	r.add_child(row)
	_at(root, r, Control.PRESET_BOTTOM_RIGHT, Vector2(-24, -20))
	return root


static func _dock_btn(icon: String, text: String, face: Color, lip: Color) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(118, 104)
	var st := Kit.chunky_style(face, lip, Kit.R_M, 7)
	st.border_color = lip
	st.set_content_margin_all(6)
	st.content_margin_bottom = 12
	for s in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(s, st)
	var v := Kit.vbox(0)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -8
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := KitIcon.make(icon, 50, Kit.WHITE)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Kit.label(text, 17, Kit.WHITE, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_outline_color", lip.darkened(0.2))
	l.add_theme_constant_override("outline_size", 5)
	v.add_child(l)
	b.add_child(v)
	Kit.add_press_anim(b)
	return b


static func quest_list() -> Control:
	var c := glass(Kit.R_M)
	c.custom_minimum_size = Vector2(320, 0)
	var v := Kit.vbox(Kit.SP[2])
	c.add_child(v)
	var hd := Kit.hbox(8)
	hd.add_child(KitIcon.make("trophy", 28, Kit.SUN_DEEP))
	hd.add_child(Kit.label("Даалгавар", Kit.F_BODY, Kit.INK, 900))
	v.add_child(hd)
	var items := [["Станц 1 · Дундаж хурд", "24 м", "now"], ["Станц 2 · Хурд харьцуулах", "31 м", "open"], ["Станц 5 · Гүйдлийн хүч", "52 м", "open"]]
	for it in items:
		var row := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Kit.SUN_SOFT if it[2] == "now" else Color(1, 1, 1, 0.7)
		sb.border_color = Kit.SUN if it[2] == "now" else Color(0, 0, 0, 0)
		sb.set_border_width_all(3 if it[2] == "now" else 0)
		sb.set_corner_radius_all(Kit.R_S)
		sb.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", sb)
		var h := Kit.hbox(10)
		h.add_child(KitIcon.make("play" if it[2] == "now" else "pin", 26, Kit.SUN_DEEP if it[2] == "now" else Kit.INK_SOFT))
		var l := Kit.label(it[0], Kit.F_SMALL, Kit.INK, 800)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(Kit.label(it[1], 16, Kit.INK_SOFT, 800))
		row.add_child(h)
		v.add_child(row)
	return c


# =====================================================================
# WORLD MAP: adal yavdlyn map (saga-map). Stantsuud zamaar dugaarlagdana -> davhtsahgvi
# =====================================================================
static func world_map(selected := "circuit_1") -> Control:
	var root := _full(Control.new())
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.14, 0.26, 0.55)
	_full(dim)
	root.add_child(dim)
	var h := Kit.hbox(Kit.SP[4])
	var m := _margin(h, 24, 24, 24, 24)
	_full(m)
	root.add_child(m)
	# zuun: map canvas
	var frame := PanelContainer.new()
	var fsb := Kit.card_style(Color("#7fd0ff"), Kit.R_L, Kit.WHITE, 6, 14)
	fsb.set_content_margin_all(0)
	frame.add_theme_stylebox_override("panel", fsb)
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	h.add_child(frame)
	var canvas := Control.new()
	canvas.custom_minimum_size = Vector2(800, 0)
	frame.add_child(canvas)
	_draw_map(canvas, selected)
	# garchig + legend map deer
	var top := Kit.hbox(Kit.SP[3])
	top.add_child(_icon_btn("close", Kit.CREAM, Kit.INK, 0, 60))
	top.add_child(Kit.title("Адал явдлын газрын зураг", 30, Kit.SKY_DEEP))
	_at(canvas, top, Control.PRESET_TOP_LEFT, Vector2(18, 16))
	var leg := Kit.hbox(Kit.SP[2])
	leg.add_child(Kit.pill("Дууссан", Kit.WHITE, Kit.MINT_DEEP, 15, "check", Kit.MINT))
	leg.add_child(Kit.pill("Одоо", Kit.WHITE, Kit.SUN_DEEP, 15, "play", Kit.SUN))
	leg.add_child(Kit.pill("Нээлттэй", Kit.WHITE, Kit.SKY_DEEP, 15, "pin", Kit.SKY))
	leg.add_child(Kit.pill("Удахгүй", Kit.WHITE, Kit.INK_SOFT, 15, "lock", Kit.LOCKED))
	_at(canvas, leg, Control.PRESET_BOTTOM_LEFT, Vector2(18, -16))
	# baruun: songoson stantsiin card
	h.add_child(_station_detail(selected))
	return root


## Stants bvriin bairlal (0..1) - neg zamaar, hoorondoo ~70px -> davhtsahgvi
const ST_POS := {
	"motion_speed": Vector2(0.24, 0.70), "motion_compare": Vector2(0.34, 0.65),
	"thermal_heating": Vector2(0.25, 0.51), "thermal_cooling": Vector2(0.32, 0.40),
	"circuit_1": Vector2(0.41, 0.31), "circuit_2": Vector2(0.50, 0.27), "circuit_3": Vector2(0.59, 0.31), "circuit_4": Vector2(0.63, 0.42),
	"geo_cube": Vector2(0.56, 0.53), "geo_cone": Vector2(0.64, 0.62),
}
const ZONES := [
	["Хөдөлгөөн & Хурд", Vector2(0.29, 0.80)],
	["Дулааны төв", Vector2(0.16, 0.44)],
	["Цахилгааны лаб", Vector2(0.50, 0.20)],
	["Геометрийн хэмжээс", Vector2(0.64, 0.72)],
]


static func _draw_map(c: Control, selected: String) -> void:
	var stations := StationInfo.all()
	c.draw.connect(func():
		var S := c.size
		# tengis/tengeriin gradient + vvl
		c.draw_rect(Rect2(Vector2.ZERO, S), Color("#8fd8ff"))
		for i in 7:
			var y := S.y * (0.15 + i * 0.13)
			c.draw_rect(Rect2(0, y, S.x, 2), Color(1, 1, 1, 0.18))
		for cl in [[0.88, 0.18, 46], [0.08, 0.86, 40], [0.92, 0.80, 52], [0.55, 0.92, 36]]:
			var p := Vector2(cl[0], cl[1]) * S
			for k in 4:
				c.draw_circle(p + Vector2(k * 30 - 45, sin(k * 1.7) * 8), cl[2] - abs(k - 1.5) * 8, Color(1, 1, 1, 0.85))
		# busad aral (tvgjeetei) - jijig, saaral, ugaar tsoozh
		for isl in [["Математикийн арал", Vector2(0.86, 0.34), "math"], ["Шидийн арал", Vector2(0.84, 0.66), "magic"], ["Адал явдлын арал", Vector2(0.12, 0.16), "adventure"]]:
			var pc: Vector2 = isl[1] * S
			var col: Color = Kit.SUBJECT[isl[2]]["col"]
			_blob(c, pc, 70, col.lerp(Color("#c9cfdb"), 0.55), 0.0)
			c.draw_circle(pc + Vector2(0, -8), 26, Color(1, 1, 1, 0.9))
			c.draw_texture(KitIcon.tex("lock", 30, Kit.INK_SOFT), pc + Vector2(-15, -23))
			_text(c, isl[0], pc + Vector2(0, 58), 16, Kit.INK)
			_text(c, "удахгүй", pc + Vector2(0, 78), 14, Kit.INK_SOFT)
		# Akademi aral (jijig, neelttei)
		var ac := Vector2(0.50, 0.88) * S
		_blob(c, ac, 52, Color("#ffe9b8"), 0.3)
		c.draw_texture(KitIcon.tex("hat", 40, Kit.SUBJECT["math"]["col"]), ac + Vector2(-20, -30))
		_text(c, "Академи", ac + Vector2(0, 40), 16, Kit.INK)
		# vndsen aral - Science District
		var cc := Vector2(0.43, 0.52) * S
		_blob(c, cc, S.y * 0.33, Color("#bdf0b0"), 1.0)
		_text(c, "ШИНЖЛЭХ УХААНЫ ДҮҮРЭГ", cc + Vector2(0, S.y * 0.35), 18, Color("#2b7a3a"), Color(1, 1, 1, 0.7))
		# zam: stants 1 -> 10 tsegtei shugam
		var order := ["motion_speed", "motion_compare", "thermal_heating", "thermal_cooling", "circuit_1", "circuit_2", "circuit_3", "circuit_4", "geo_cube", "geo_cone"]
		var pts := []
		for id in order:
			pts.append([id, ST_POS[id] * S])
		for i in pts.size() - 1:
			var a: Vector2 = pts[i][1]
			var b: Vector2 = pts[i + 1][1]
			var n := int(a.distance_to(b) / 16)
			for k in n:
				c.draw_circle(a.lerp(b, (k + 0.5) / n), 4, Color(1, 1, 1, 0.95))
		for z in ZONES:
			_text(c, z[0], z[1] * S, 15, Kit.INK, Color(1, 1, 1, 0.92))
		# stants node-uud
		for p in pts:
			var id: String = p[0]
			var pos: Vector2 = p[1]
			var info: Dictionary = stations.get(id, {})
			var num := int(info.get("number", 0))
			var done := id in ["motion_compare"]
			var now := id == "motion_speed"
			var ready: bool = info.get("status", "") == "ready"
			var col: Color = Kit.MINT if done else (Kit.SUN if now else (Kit.WHITE if ready else Color("#e3e7ee")))
			var lip: Color = Kit.MINT_DEEP if done else (Kit.SUN_DEEP if now else (Kit.SKY_DEEP if ready else Color("#aab3c2")))
			var r := 30.0 if now else 24.0
			if id == selected:
				c.draw_circle(pos, r + 12, Color(1, 1, 1, 0.55))
				c.draw_arc(pos, r + 12, 0, TAU, 48, Kit.SKY_DEEP, 4, true)
			c.draw_circle(pos + Vector2(0, 5), r, lip)
			c.draw_circle(pos, r, col)
			c.draw_arc(pos, r, 0, TAU, 48, Kit.WHITE, 3, true)
			if done:
				c.draw_texture(KitIcon.tex("check", 30, Kit.MINT_DEEP), pos - Vector2(15, 15))
			elif not ready:
				c.draw_texture(KitIcon.tex("lock", 24, Color("#8f99ab")), pos - Vector2(12, 12))
			else:
				_text(c, str(num), pos + Vector2(0, 9), 24 if now else 20, Kit.WHITE if now else Kit.SKY_DEEP)
			if now:
				# "Chi end" - Mage-iin malgai pin
				var pin := pos + Vector2(-62, -10)
				c.draw_circle(pin, 24, Kit.SUBJECT["math"]["col"])
				c.draw_arc(pin, 24, 0, TAU, 40, Kit.WHITE, 4, true)
				c.draw_texture(KitIcon.tex("hat", 30, Kit.WHITE), pin - Vector2(15, 17))
				c.draw_colored_polygon(PackedVector2Array([pin + Vector2(18, -8), pin + Vector2(18, 8), pin + Vector2(30, 0)]), Kit.SUBJECT["math"]["col"])
				_text(c, "Чи энд", pin + Vector2(0, 46), 15, Kit.INK, Color(1, 1, 1, 0.95)))


## Aral: dugui ireeh "blob" + elsnii hvree + suuder
static func _blob(c: Control, p: Vector2, r: float, col: Color, detail: float) -> void:
	var pts := PackedVector2Array()
	var sand := PackedVector2Array()
	var sh := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		var k := 1.0 + 0.08 * sin(a * 3.0 + 0.7) + 0.05 * sin(a * 5.0 + 2.0)
		var v := Vector2(cos(a) * 1.25, sin(a) * 0.85) * r * k
		pts.append(p + v)
		sand.append(p + v * 1.07)
		sh.append(p + v * 1.07 + Vector2(0, r * 0.12))
	c.draw_colored_polygon(sh, Color(0.1, 0.3, 0.5, 0.18))
	c.draw_colored_polygon(sand, Color("#ffe7b0"))
	c.draw_colored_polygon(pts, col)
	if detail > 0.0:
		# jijig mod (low-poly gurvaljin)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for i in 26:
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * 0.95
			var q := p + Vector2(cos(a) * 1.25, sin(a) * 0.85) * r * d
			if (q - p).length() < r * 0.55:
				continue
			c.draw_colored_polygon(PackedVector2Array([q + Vector2(-9, 6), q + Vector2(9, 6), q + Vector2(0, -16)]), Color("#2fbf8a"))


static func _text(c: Control, t: String, center_baseline: Vector2, size: int, col: Color, bg := Color(0, 0, 0, 0)) -> void:
	var f := Kit.font(900)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if bg.a > 0:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.set_corner_radius_all(Kit.R_PILL)
		sb.anti_aliasing_size = 1.2
		c.draw_style_box(sb, Rect2(center_baseline + Vector2(-w / 2 - 10, -size - 2), Vector2(w + 20, size + 12)))
	c.draw_string(f, center_baseline - Vector2(w / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func _station_detail(id: String) -> Control:
	var info: Dictionary = StationInfo.all().get(id, {})
	var c := Kit.card()
	c.custom_minimum_size = Vector2(380, 0)
	var v := Kit.vbox(Kit.SP[3])
	c.add_child(v)
	var hd := Kit.hbox(Kit.SP[3])
	hd.add_child(_circle_icon("bolt", Kit.SKY, Kit.WHITE, 72))
	var hv := Kit.vbox(0)
	hv.add_child(Kit.pill("Цахилгааны лаб", Kit.SKY_SOFT, Kit.SKY_DEEP, 15))
	hv.add_child(Kit.label("Станц %d" % int(info.get("number", 5)), Kit.F_H2, Kit.INK_SOFT, 900))
	hd.add_child(hv)
	v.add_child(hd)
	var t := Kit.label(info.get("title", "Гүйдлийн хүч"), Kit.F_H1, Kit.INK, 900, true)
	v.add_child(t)
	v.add_child(Kit.stars(0, 34))
	var d := Kit.label("Хэлхээ угсарч, амперметрээр гүйдлийг хэмжинэ.", Kit.F_BODY, Kit.INK_SOFT, 700, true)
	v.add_child(d)
	var rw := Kit.hbox(Kit.SP[2])
	rw.add_child(Kit.pill("+10", Kit.SUN_SOFT, Color("#7a5200"), Kit.F_SMALL, "coin", Kit.SUN))
	rw.add_child(Kit.pill("+1 мэдлэг", Color("#ebe7ff"), Kit.SUBJECT["math"]["deep"], Kit.F_SMALL, "spark", Kit.SUBJECT["math"]["col"]))
	rw.add_child(Kit.pill("52 м", Kit.WHITE, Kit.INK_SOFT, Kit.F_SMALL, "pin", Kit.CORAL))
	v.add_child(rw)
	v.add_child(Kit.spacer())
	v.add_child(Kit.button("Зам заах", Kit.SKY, Kit.SKY_DEEP, "compass"))
	v.add_child(Kit.button("Шууд очих", Kit.WHITE, Color("#d9cdb4"), "play", Kit.F_H2, Kit.INK))
	return c


# =====================================================================
# LESSONS: card/grid, hicheel bvr ongo + icon, yavts
# =====================================================================
static func lessons(subject := "physics") -> Control:
	var root := _full(Control.new())
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.14, 0.26, 0.45)
	root.add_child(_full(dim))
	var v := Kit.vbox(Kit.SP[4])
	var m := _margin(v, 32, 22, 32, 24)
	root.add_child(_full(m))
	# deed: garchig + tab
	var top := Kit.hbox(Kit.SP[4])
	top.add_child(_icon_btn("back", Kit.CREAM, Kit.INK, 0, 64))
	top.add_child(Kit.title("Хичээлүүд", 40, Kit.SUN_DEEP))
	top.add_child(Kit.spacer())
	for s in ["physics", "math"]:
		var on: bool = s == subject
		var info: Dictionary = Kit.SUBJECT[s]
		var tb := Kit.button(info["name"], info["col"] if on else Kit.CREAM, info["deep"] if on else Color("#d9cdb4"), info["icon"], Kit.F_H2, Kit.WHITE if on else Kit.INK)
		tb.custom_minimum_size = Vector2(200, 72)
		top.add_child(tb)
	top.add_child(resources())
	v.add_child(top)
	# vrgeljlvvleh hero card
	v.add_child(_continue_card(subject))
	# grid
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", Kit.SP[4])
	var chs: Array = _al("ContentLoader").chapters(subject)
	for i in chs.size():
		g.add_child(_chapter_card(subject, i + 1, chs[i]))
	v.add_child(g)
	return root


static func _continue_card(subject: String) -> Control:
	var info: Dictionary = Kit.SUBJECT[subject]
	var p := PanelContainer.new()
	var sb := Kit.card_style(info["soft"], Kit.R_L, Kit.WHITE, 4, 10)
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", sb)
	var h := Kit.hbox(Kit.SP[4])
	p.add_child(h)
	h.add_child(_circle_icon("play", info["col"], Kit.WHITE, 76))
	var v := Kit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.label("ҮРГЭЛЖЛҮҮЛЭХ", 15, info["deep"], 900))
	v.add_child(Kit.label("Хөдөлгөөн · Өрөө 2 — Дундаж хурдыг тооцох", Kit.F_H2, Kit.INK, 900))
	var b := Kit.hbox(10)
	b.add_child(Kit.bar(0.33, info["col"], 260, 14))
	b.add_child(Kit.label("1 / 3 өрөө", 16, Kit.INK_SOFT, 800))
	v.add_child(b)
	h.add_child(v)
	var go := Kit.button("Орох", Kit.MINT, Kit.MINT_DEEP, "play", Kit.F_H1)
	go.custom_minimum_size = Vector2(190, 84)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(go)
	return p


const CH_ICON := {"physics": ["bolt", "thermo", "bulb"], "math": ["ruler", "spark", "compass"]}


static func _chapter_card(subject: String, c: int, ch: Dictionary) -> Control:
	var info: Dictionary = Kit.SUBJECT[subject]
	var rooms: int = ch.get("rooms", []).size()
	# concept-d haragdah tolov: 1 = yavts, 2 = tvgjee, 3 = tvgjee (jinhene GameState-ees avna)
	var done_n := 1 if c == 1 else 0
	var locked := c > 1
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", Kit.card_style(Kit.CREAM if not locked else Color("#f1f2f5"), Kit.R_L, Kit.WHITE, 4, 10))
	var v := Kit.vbox(Kit.SP[2])
	p.add_child(v)
	# deed ongot zurgiin talbai
	var art := Panel.new()
	art.custom_minimum_size = Vector2(0, 120)
	var asb := StyleBoxFlat.new()
	asb.bg_color = (info["col"] as Color) if not locked else Kit.LOCKED
	asb.set_corner_radius_all(Kit.R_M)
	asb.anti_aliasing_size = 1.2
	art.add_theme_stylebox_override("panel", asb)
	var ic_name: String = CH_ICON[subject][(c - 1) % 3]
	art.draw.connect(func():
		var s := art.size
		art.draw_circle(Vector2(s.x * 0.82, s.y * 0.2), 46, Color(1, 1, 1, 0.16))
		art.draw_circle(Vector2(s.x * 0.12, s.y * 0.9), 36, Color(1, 1, 1, 0.12))
		var t := KitIcon.tex(ic_name, 84, Color(1, 1, 1, 0.95))
		art.draw_texture(t, s / 2 - Vector2(42, 42)))
	if locked:
		var lk := _circle_icon("lock", Kit.INK_SOFT, Kit.WHITE, 52)
		art.add_child(lk)
		lk.position = Vector2(12, 12)
	v.add_child(art)
	var h := Kit.hbox(8)
	var tl := Kit.label("%d. %s" % [c, ch.get("name", "")], Kit.F_H2, Kit.INK if not locked else Kit.INK_SOFT, 900)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	h.add_child(Kit.stars(done_n, 22))
	v.add_child(h)
	v.add_child(Kit.label(ch.get("semester", ""), 16, Kit.INK_SOFT, 800))
	if locked:
		v.add_child(Kit.pill("Өмнөх бүлгийг дуусгавал нээгдэнэ", Color("#e6e9ef"), Kit.INK_SOFT, 15, "lock", Kit.INK_SOFT))
	else:
		var b := Kit.hbox(8)
		var bb := Kit.bar(float(done_n) / max(1, rooms), info["col"], 150, 14)
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_child(bb)
		b.add_child(Kit.label("%d / %d" % [done_n, rooms], 16, Kit.INK_SOFT, 900))
		v.add_child(b)
		# oroonii dugui
		var rr := Kit.hbox(8)
		for r in rooms:
			var st := "done" if r < done_n else ("now" if r == done_n else "lock")
			var col: Color = Kit.MINT if st == "done" else (Kit.SUN if st == "now" else Color("#e6e9ef"))
			var dot := _circle_icon("check" if st == "done" else ("play" if st == "now" else "lock"), col, Kit.WHITE if st != "lock" else Kit.INK_SOFT, 48)
			rr.add_child(dot)
		v.add_child(rr)
	return p


# =====================================================================
# PROFILE + SHOP: Mage tovd, songoход preview
# =====================================================================
static func profile_shop(preview: Control) -> Control:
	var root := _full(Control.new())
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.14, 0.26, 0.45)
	root.add_child(_full(bg))
	var h := Kit.hbox(Kit.SP[4])
	root.add_child(_full(_margin(h, 24, 22, 24, 22)))
	# zuun: dvr + statistik
	var left := Kit.vbox(Kit.SP[3])
	left.custom_minimum_size = Vector2(430, 0)
	var top := Kit.hbox(Kit.SP[3])
	top.add_child(_icon_btn("back", Kit.CREAM, Kit.INK, 0, 64))
	top.add_child(Kit.title("Миний дүр", 40, Kit.SUBJECT["math"]["deep"]))
	left.add_child(top)
	var stage := PanelContainer.new()
	var ssb := Kit.card_style(Color("#cfeeff"), Kit.R_L, Kit.WHITE, 5, 12)
	ssb.set_content_margin_all(0)
	stage.add_theme_stylebox_override("panel", ssb)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	stage.add_child(preview)
	var nm := Kit.vbox(0)
	nm.add_child(Kit.title("Тэмүүлэн", 30, Kit.SUBJECT["math"]["deep"]))
	nm.add_child(Kit.pill("Түвшин 3 · Шидтэн суралцагч", Kit.WHITE, Kit.SUBJECT["math"]["deep"], 15, "star", Kit.SUN))
	var nmm := _margin(nm, 18, 14, 18, 14)
	nm.size_flags_vertical = Control.SIZE_SHRINK_END
	stage.add_child(nmm)
	left.add_child(stage)
	# statistik
	var st := Kit.card()
	var sv := Kit.vbox(Kit.SP[2])
	st.add_child(sv)
	for row in [["Физик", 0.38, "physics"], ["Математик", 0.15, "math"]]:
		var r := Kit.hbox(10)
		r.add_child(KitIcon.make(Kit.SUBJECT[row[2]]["icon"], 30, Kit.SUBJECT[row[2]]["col"]))
		var l := Kit.label(row[0], Kit.F_SMALL, Kit.INK, 900)
		l.custom_minimum_size.x = 120
		r.add_child(l)
		var b := Kit.bar(row[1], Kit.SUBJECT[row[2]]["col"], 160, 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
		r.add_child(Kit.label("%d%%" % int(row[1] * 100), 16, Kit.INK_SOFT, 900))
		sv.add_child(r)
	left.add_child(st)
	h.add_child(left)
	# baruun: delguur
	var right := Kit.card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rv := Kit.vbox(Kit.SP[3])
	right.add_child(rv)
	var rt := Kit.hbox(Kit.SP[3])
	rt.add_child(KitIcon.make("bag", 40, Kit.MINT_DEEP))
	rt.add_child(Kit.label("Хувцасны шүүгээ", Kit.F_H1, Kit.INK, 900))
	rt.add_child(Kit.spacer())
	rt.add_child(Kit.pill("60", Kit.SUN_SOFT, Kit.INK, Kit.F_H2, "coin", Kit.SUN))
	rv.add_child(rt)
	var tabs := Kit.hbox(Kit.SP[2])
	for t in [["hat", "Малгай", true], ["cloak", "Нөмрөг", false], ["glove", "Бээлий", false], ["wand", "Таяг", false]]:
		var on: bool = t[2]
		var b := Kit.button(t[1], Kit.SUBJECT["math"]["col"] if on else Kit.WHITE, Kit.SUBJECT["math"]["deep"] if on else Color("#e2d8c4"), t[0], Kit.F_SMALL + 2, Kit.WHITE if on else Kit.INK)
		b.custom_minimum_size = Vector2(0, 68)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(b)
	rv.add_child(tabs)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", Kit.SP[3])
	grid.add_theme_constant_override("v_separation", Kit.SP[3])
	var items := [
		["Хөх шидтэн", Color("#5b7cfa"), "own"], ["Нил ягаан", Color("#9b6bff"), "sel"], ["Наран шар", Color("#ffc94a"), 30],
		["Ногоон ой", Color("#36d399"), 30], ["Шөнийн од", Color("#2b3a67"), 50], ["Галт улаан", Color("#ff6b6b"), "lv"],
	]
	for it in items:
		grid.add_child(_item_card(it[0], it[1], it[2]))
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(grid)
	var bot := Kit.hbox(Kit.SP[3])
	var note := Kit.label("Coin-ыг зөвхөн хичээл, туршилтаар олно. Мөнгөөр худалдан авах зүйл байхгүй.", 16, Kit.INK_SOFT, 700, true)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot.add_child(note)
	var buy := Kit.button("Өмсөх", Kit.MINT, Kit.MINT_DEEP, "check", Kit.F_H2)
	buy.custom_minimum_size = Vector2(200, 80)
	bot.add_child(buy)
	rv.add_child(Kit.spacer())
	rv.add_child(bot)
	h.add_child(right)
	return root


static func _item_card(name: String, col: Color, state) -> Control:
	var sel: bool = str(state) == "sel"
	var p := PanelContainer.new()
	var sb := Kit.card_style(Kit.WHITE if not sel else Color("#f3efff"), Kit.R_M, Kit.SUBJECT["math"]["col"] if sel else Color("#efe6d3"), 4 if sel else 3, 6)
	sb.set_content_margin_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := Kit.vbox(4)
	p.add_child(v)
	var sw := _circle_icon("hat", col, Kit.WHITE, 72)
	sw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(sw)
	var l := Kit.label(name, 17, Kit.INK, 900)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var tag: Control
	if str(state) == "own":
		tag = Kit.pill("Танд байгаа", Kit.MINT_SOFT, Kit.MINT_DEEP, 14, "check", Kit.MINT)
	elif sel:
		tag = Kit.pill("Сонгосон", Kit.SUBJECT["math"]["col"], Kit.WHITE, 14, "eye", Kit.WHITE)
	elif str(state) == "lv":
		tag = Kit.pill("Түвшин 5", Color("#e6e9ef"), Kit.INK_SOFT, 14, "lock", Kit.INK_SOFT)
	else:
		tag = Kit.pill(str(state), Kit.SUN_SOFT, Kit.INK, 15, "coin", Kit.SUN)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tag)
	return p


# =====================================================================
# LAB card: asuult + hemjilt + hint (3D lab deer, baruun tald)
# =====================================================================
static func lab_card() -> Control:
	var root := _full(Control.new())
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Kit.card()
	c.custom_minimum_size = Vector2(500, 0)
	var v := Kit.vbox(Kit.SP[3])
	c.add_child(v)
	var hd := Kit.hbox(Kit.SP[2])
	hd.add_child(Kit.pill("Станц 5 · Цахилгааны лаб", Kit.SKY_SOFT, Kit.SKY_DEEP, 15, "bolt", Kit.SKY))
	hd.add_child(Kit.spacer())
	hd.add_child(_icon_btn("close", Kit.WHITE, Kit.INK_SOFT, 0, 48))
	v.add_child(hd)
	v.add_child(Kit.label("Хэлхээгээр гүйх гүйдэл хэд вэ?", Kit.F_H1 - 2, Kit.INK, 900, true))
	# hemjiltiin hvsnegt
	var tb := PanelContainer.new()
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Kit.SKY_SOFT
	tsb.set_corner_radius_all(Kit.R_M)
	tsb.set_content_margin_all(12)
	tb.add_theme_stylebox_override("panel", tsb)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 18)
	for row in [["bolt", "Хүчдэл", "U = 4.5 В"], ["ruler", "Эсэргүүцэл", "R = 9 Ом"], ["eye", "Амперметр", "I = ?"]]:
		g.add_child(KitIcon.make(row[0], 28, Kit.SKY_DEEP))
		var l := Kit.label(row[1], Kit.F_SMALL, Kit.INK_SOFT, 800)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(l)
		g.add_child(Kit.label(row[2], Kit.F_BODY, Kit.INK, 900))
	tb.add_child(g)
	v.add_child(tb)
	var fh := Kit.hbox(8)
	fh.add_child(Kit.pill("I = U / R", Kit.WHITE, Kit.SKY_DEEP, Kit.F_SMALL, "spark", Kit.SUBJECT["math"]["col"]))
	v.add_child(fh)
	var opts := GridContainer.new()
	opts.columns = 2
	opts.add_theme_constant_override("h_separation", 12)
	opts.add_theme_constant_override("v_separation", 12)
	for o in [["0.25 А", false], ["0.50 А", true], ["2.0 А", false], ["40.5 А", false]]:
		var on: bool = o[1]
		var b := Kit.button(o[0], Kit.SUN if on else Kit.WHITE, Kit.SUN_DEEP if on else Color("#e2d8c4"), "", Kit.F_H2, Kit.INK)
		b.custom_minimum_size = Vector2(0, 76)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opts.add_child(b)
	v.add_child(opts)
	var hr := Kit.hbox(Kit.SP[2])
	var hint := Kit.button("Зөвлөмж · үнэгүй", Kit.SUN_SOFT, Color("#f0d68c"), "bulb", Kit.F_SMALL, Color("#7a5200"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(hint)
	var help := Kit.button("Багшаас асуух", Kit.WHITE, Color("#e2d8c4"), "hand", Kit.F_SMALL, Kit.INK)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hr.add_child(help)
	v.add_child(hr)
	var ok := Kit.button("Шалгах", Kit.MINT, Kit.MINT_DEEP, "check", Kit.F_H1)
	v.add_child(ok)
	_at(root, c, Control.PRESET_CENTER_RIGHT, Vector2(-24, 0))
	return root


# =====================================================================
# POPUP: shagnal (level duussan) + toast + medegdel
# =====================================================================
static func reward_popup() -> Control:
	var root := _full(Control.new())
	var dim := ColorRect.new()
	dim.color = Color(0.08, 0.14, 0.26, 0.6)
	root.add_child(_full(dim))
	# gerel tsatsrah fon
	var rays := Control.new()
	rays.custom_minimum_size = Vector2(700, 700)
	rays.draw.connect(func():
		var ctr := rays.size / 2
		for i in 16:
			var a := TAU * i / 16.0
			rays.draw_colored_polygon(PackedVector2Array([ctr, ctr + Vector2(cos(a - 0.09), sin(a - 0.09)) * 360, ctr + Vector2(cos(a + 0.09), sin(a + 0.09)) * 360]), Color(1, 0.86, 0.4, 0.18))
		rays.draw_circle(ctr, 170, Color(1, 0.9, 0.5, 0.18)))
	_at(root, rays, Control.PRESET_CENTER, Vector2(0, -40))
	var c := Kit.card()
	c.custom_minimum_size = Vector2(520, 0)
	var v := Kit.vbox(Kit.SP[3])
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(v)
	var st := Kit.stars(3, 76)
	st.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(st)
	var t := Kit.title("Гайхалтай!", Kit.F_DISPLAY, Kit.MINT_DEEP)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var d := Kit.label("Станц 5 · Гүйдлийн хүчийг анхны оролдлогоор зөв хэмжлээ.", Kit.F_BODY, Kit.INK_SOFT, 700, true)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	var rw := Kit.hbox(Kit.SP[3])
	rw.alignment = BoxContainer.ALIGNMENT_CENTER
	rw.add_child(Kit.pill("+10", Kit.SUN_SOFT, Kit.INK, Kit.F_H2, "coin", Kit.SUN))
	rw.add_child(Kit.pill("+1 физик", Color("#ffecd6"), Color("#a85a00"), Kit.F_H2, "bolt", Kit.SUBJECT["physics"]["col"]))
	v.add_child(rw)
	var nx := Kit.hbox(8)
	nx.alignment = BoxContainer.ALIGNMENT_CENTER
	nx.add_child(Kit.label("Дараагийнх:", Kit.F_SMALL, Kit.INK_SOFT, 800))
	nx.add_child(Kit.pill("Станц 6 · Эсэргүүцэл ба гүйдэл", Kit.SKY_SOFT, Kit.SKY_DEEP, 16, "pin", Kit.SKY))
	v.add_child(nx)
	var bs := Kit.hbox(Kit.SP[3])
	var a := Kit.button("Үлдэх", Kit.WHITE, Color("#e2d8c4"), "", Kit.F_H2, Kit.INK)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := Kit.button("Үргэлжлүүлэх", Kit.MINT, Kit.MINT_DEEP, "play", Kit.F_H2)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bs.add_child(a)
	bs.add_child(b)
	v.add_child(bs)
	_at(root, c, Control.PRESET_CENTER, Vector2(0, 20))
	# toast + medegdel (offline)
	var toast := Kit.pill("Сайн уу, Тэмүүлэн! Өнөөдөр 2 станц хүлээж байна", Kit.INK, Kit.WHITE, Kit.F_SMALL, "hat", Kit.SUN)
	_at(root, toast, Control.PRESET_CENTER_TOP, Vector2(0, 76))
	var off := Kit.pill("Интернэтгүй · 3 үйлдэл хадгалагдсан", Kit.CREAM, Kit.INK_SOFT, 15, "wifi_off", Kit.CORAL)
	_at(root, off, Control.PRESET_TOP_LEFT, Vector2(24, 24))
	return root


# =====================================================================
# DESIGN SYSTEM sambar
# =====================================================================
static func ds_board() -> Control:
	var root := _full(ColorRect.new())
	(root as ColorRect).color = Color("#fff6e6")
	var v := Kit.vbox(Kit.SP[4])
	root.add_child(_full(_margin(v, 36, 26, 36, 26)))
	var th := Kit.hbox(Kit.SP[4])
	th.add_child(Kit.title("EduIsland Design System v1", 38, Kit.SKY_DEEP))
	th.add_child(Kit.spacer())
	th.add_child(Kit.label("Nunito 700/800/900 · кирилл бүрэн", Kit.F_SMALL, Kit.INK_SOFT, 800))
	v.add_child(th)
	# ongo
	var pal := Kit.hbox(Kit.SP[3])
	for c in [["Тэнгэр", Kit.SKY, Kit.SKY_DEEP], ["Мятн", Kit.MINT, Kit.MINT_DEEP], ["Нар", Kit.SUN, Kit.SUN_DEEP], ["Шүр", Kit.CORAL, Color("#e0564a")],
			["Цөцгий", Kit.CREAM, Color("#e2d8c4")], ["Бэх", Kit.INK, Color("#11182b")], ["Физик", Kit.SUBJECT["physics"]["col"], Kit.SUBJECT["physics"]["deep"]], ["Математик", Kit.SUBJECT["math"]["col"], Kit.SUBJECT["math"]["deep"]], ["Шид", Kit.SUBJECT["magic"]["col"], Kit.SUBJECT["magic"]["deep"]]]:
		var sv := Kit.vbox(4)
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(104, 72)
		sw.add_theme_stylebox_override("panel", Kit.chunky_style(c[1], c[2], Kit.R_M, 8))
		sv.add_child(sw)
		sv.add_child(Kit.label(c[0], 16, Kit.INK, 900))
		sv.add_child(Kit.label("#" + (c[1] as Color).to_html(false), 13, Kit.INK_SOFT, 700))
		pal.add_child(sv)
	v.add_child(pal)
	var row := Kit.hbox(Kit.SP[5])
	# tekst
	var tv := Kit.vbox(2)
	tv.add_child(Kit.title("Display 44", Kit.F_DISPLAY, Kit.SKY_DEEP))
	tv.add_child(Kit.label("H1 32 · Гарчиг", Kit.F_H1, Kit.INK, 900))
	tv.add_child(Kit.label("H2 26 · Дэд гарчиг", Kit.F_H2, Kit.INK, 900))
	tv.add_child(Kit.label("Body 22 · Энгийн текст", Kit.F_BODY, Kit.INK, 800))
	tv.add_child(Kit.label("Small 18 · Тайлбар", Kit.F_SMALL, Kit.INK_SOFT, 800))
	row.add_child(tv)
	# button-uud
	var bv := Kit.vbox(Kit.SP[3])
	var b1 := Kit.hbox(Kit.SP[3])
	b1.add_child(Kit.button("Үргэлжлүүлэх", Kit.MINT, Kit.MINT_DEEP, "play"))
	b1.add_child(Kit.button("Зам заах", Kit.SKY, Kit.SKY_DEEP, "compass"))
	bv.add_child(b1)
	var b2 := Kit.hbox(Kit.SP[3])
	b2.add_child(Kit.button("Зөвлөмж", Kit.SUN, Kit.SUN_DEEP, "bulb", Kit.F_H2, Kit.INK))
	b2.add_child(Kit.button("Хаах", Kit.WHITE, Color("#e2d8c4"), "close", Kit.F_H2, Kit.INK))
	bv.add_child(b2)
	var b3 := Kit.hbox(Kit.SP[3])
	b3.add_child(Kit.pill("60", Kit.SUN_SOFT, Kit.INK, Kit.F_H2, "coin", Kit.SUN))
	b3.add_child(Kit.pill("Дууссан", Kit.MINT_SOFT, Kit.MINT_DEEP, Kit.F_SMALL, "check", Kit.MINT))
	b3.add_child(Kit.pill("Удахгүй", Color("#e6e9ef"), Kit.INK_SOFT, Kit.F_SMALL, "lock", Kit.INK_SOFT))
	b3.add_child(Kit.stars(2, 30))
	bv.add_child(b3)
	row.add_child(bv)
	# nav
	var nv := Kit.hbox(Kit.SP[3])
	nv.add_child(Kit.round_button("map", "Зураг", Kit.SKY, Kit.WHITE, Kit.SKY_DEEP))
	nv.add_child(Kit.round_button("book", "Хичээл", Kit.SUN, Kit.WHITE, Kit.SUN_DEEP))
	nv.add_child(Kit.round_button("hat", "Дүр", Kit.SUBJECT["math"]["col"], Kit.WHITE, Kit.SUBJECT["math"]["deep"]))
	row.add_child(nv)
	v.add_child(row)
	# icon-uud
	var ir := Kit.hbox(Kit.SP[3])
	for n in ["map", "book", "hat", "bag", "bell", "coin", "spark", "star", "lock", "check", "bolt", "ruler", "flask", "thermo", "compass", "bulb", "hand", "trophy", "pin", "cloak", "glove", "wand", "wifi_off"]:
		ir.add_child(KitIcon.make(n, 40, Kit.SKY_DEEP if n not in ["coin", "star"] else Kit.SUN))
	v.add_child(ir)
	var sp := Kit.label("Spacing 4·8·12·16·24·32 · Radius 14 / 22 / 30 / pill · Хамгийн бага товч 84 px (~9 мм) · Animation: дарахад 0.94 → 1.0 (0.2 с), panel 0.25 с · Эффект зөвхөн scale/opacity (хуучин утсанд хөнгөн)", Kit.F_SMALL, Kit.INK_SOFT, 800, true)
	v.add_child(sp)
	return root
