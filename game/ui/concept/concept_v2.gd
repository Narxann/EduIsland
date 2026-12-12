class_name ConceptV2
extends RefCounted
## UI shinechlel v2 - CONCEPT (Glass + Adventure Journal). Togloomd holbogdoogvi, zovhon zurag.
## Batlagdsanii daraa ene builder-vvd jinhene delgets ruu shiljine (logic hondohgvi).

const S := preload("res://ui/theme/ui_style.gd")


static func _al(n: String) -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("/root/" + n)


# =====================================================================
# Niitlog: deed status bar, zuun icon rail, joystick, vildel
# =====================================================================
static func top_bar() -> Control:
	var h := UIB.hbox(10)
	# logo
	var logo := UIB.hbox(8)
	logo.add_child(UIB.icon("gi/sparkles", 26, S.GOLD))
	var lv := UIB.vbox(-4)
	lv.add_child(UIB.label("EduIsland", "H2"))
	var zone := UIB.label("Шинжлэх ухааны талбай", "Caption")
	zone.add_theme_color_override("font_color", S.IVORY)
	lv.add_child(zone)
	logo.add_child(lv)
	h.add_child(logo)
	return h


static func status_cluster() -> Control:
	var p := UIB.panel("GlassThin")
	var sb := (p.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.content_margin_left = 14
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.set_corner_radius_all(S.R_PILL)
	p.add_theme_stylebox_override("panel", sb)
	var h := UIB.hbox(18)
	p.add_child(h)
	for it in [["gi/two-coins", "240", S.GOLD, "Game Points"], ["gi/atom", "18", S.EMERALD, "Физикийн мэдлэг"], ["gi/abacus", "9", S.KNOW["math"]["col"], "Математикийн мэдлэг"]]:
		var x := UIB.hbox(6)
		x.tooltip_text = it[3]
		x.add_child(UIB.icon(it[0], 24, it[2]))
		x.add_child(UIB.label(it[1], "Number"))
		h.add_child(x)
	var sep := ColorRect.new()
	sep.color = S.LINE
	sep.custom_minimum_size = Vector2(1, 28)
	h.add_child(sep)
	var bell := Control.new()
	bell.custom_minimum_size = Vector2(30, 30)
	bell.add_child(UIB.icon("lucide/bell", 24, S.IVORY))
	var dot := ColorRect.new()
	dot.color = S.GOLD
	dot.size = Vector2(8, 8)
	dot.position = Vector2(19, 1)
	bell.add_child(dot)
	h.add_child(bell)
	# profile: dugui avatar
	var av := PanelContainer.new()
	av.add_theme_stylebox_override("panel", S.flat(S.TEAL, S.R_PILL, Color(S.GOLD, 0.7), 1, 4))
	av.add_child(UIB.icon("gi/wizard-face", 28, S.IVORY))
	h.add_child(av)
	return p


const RAIL := [["gi/treasure-map", "Газрын зураг · M"], ["gi/spell-book", "Даалгаврын тэмдэглэл · L"], ["gi/wizard-face", "Дүр · C"], ["gi/knapsack", "Цүнх · I"]]


static func rail(active := -1, tip_at := -1) -> Control:
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := UIB.panel("GlassThin")
	var sb := (p.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	var v := UIB.vbox(6)
	p.add_child(v)
	var items := RAIL.duplicate()
	for i in items.size():
		v.add_child(_rail_btn(items[i][0], items[i][1], i == active))
	var r := UIB.rule(S.LINE)
	v.add_child(r)
	v.add_child(_rail_btn("lucide/settings", "Тохиргоо", false))
	wrap.add_child(p)
	wrap.custom_minimum_size = Vector2(76, 360)
	if tip_at >= 0:
		var t := UIB.tip(items[tip_at][1])
		wrap.add_child(t)
		t.position = Vector2(84, 8 + tip_at * 70 + 14)
	return wrap


static func _rail_btn(ic: String, tip: String, active: bool) -> Button:
	var b := Button.new()
	b.theme_type_variation = "RailActive" if active else "Rail"
	b.custom_minimum_size = Vector2(60, 64)
	b.tooltip_text = tip
	var i := UIB.icon(ic, 32, S.GOLD if active else S.IVORY)
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	i.position -= Vector2(16, 16)
	b.add_child(i)
	UIB.press_anim(b)
	return b


static func joystick() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(180, 180)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var ctr := c.size / 2
		c.draw_circle(ctr, 80, Color(S.NAVY, 0.35))
		c.draw_arc(ctr, 80, 0, TAU, 72, Color(S.IVORY, 0.35), 1.5, true)
		c.draw_arc(ctr, 64, 0, TAU, 72, Color(S.GOLD, 0.25), 1.0, true)
		c.draw_circle(ctr, 34, Color(S.IVORY, 0.85))
		c.draw_arc(ctr, 34, 0, TAU, 48, S.GOLD, 2, true))
	return c


static func actions(text := "Станц нээх") -> Control:
	var v := UIB.vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_END
	var b := UIB.button(text, "Primary", "gi/magnifying-glass")
	b.custom_minimum_size = Vector2(240, 64)
	var key := UIB.panel("Chip")
	key.add_child(UIB.label("E", "Caption"))
	var row0 := UIB.hbox(8)
	row0.alignment = BoxContainer.ALIGNMENT_END
	row0.add_child(b)
	v.add_child(row0)
	var row := UIB.hbox(10)
	row.alignment = BoxContainer.ALIGNMENT_END
	for ic in ["lucide/camera", "lucide/arrow-up"]:
		var g := Button.new()
		g.theme_type_variation = "Ghost"
		g.custom_minimum_size = Vector2(64, 64)
		var i := UIB.icon(ic, 26, S.IVORY)
		i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		i.position -= Vector2(13, 13)
		g.add_child(i)
		row.add_child(g)
	v.add_child(row)
	return v


## Bogino zorilt (deed hesgiin dood tald, jijig)
static func objective() -> Control:
	var p := UIB.panel("GlassThin")
	var sb := (p.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	sb.content_margin_left = 12
	sb.content_margin_right = 16
	p.add_theme_stylebox_override("panel", sb)
	var h := UIB.hbox(10)
	p.add_child(h)
	h.add_child(UIB.icon("gi/compass", 26, S.GOLD))
	var v := UIB.vbox(0)
	v.add_child(UIB.label("ДАРААГИЙН ЭРЭЛ", "Overline"))
	v.add_child(UIB.label("Станц 1 · Дундаж хурд", "Title"))
	h.add_child(v)
	h.add_child(UIB.label("24 м", "Caption"))
	return p


# =====================================================================
# 1. HUB
# =====================================================================
static func hub(tip := 0) -> Control:
	var root := UIB.full(Control.new())
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# deed tald zoolon gradient (tekst unshigdah)
	var grad := _vgrad(Color(S.NAVY_DEEP, 0.55), Color(S.NAVY_DEEP, 0.0), 120)
	UIB.place(root, grad, Control.PRESET_TOP_WIDE)
	UIB.place(root, top_bar(), Control.PRESET_TOP_LEFT, Vector2(22, 16))
	UIB.place(root, status_cluster(), Control.PRESET_TOP_RIGHT, Vector2(-20, 14))
	UIB.place(root, rail(-1, tip), Control.PRESET_CENTER_LEFT, Vector2(16, -10))
	UIB.place(root, objective(), Control.PRESET_CENTER_TOP, Vector2(0, 14))
	UIB.place(root, joystick(), Control.PRESET_BOTTOM_LEFT, Vector2(110, -16))
	UIB.place(root, actions(), Control.PRESET_BOTTOM_RIGHT, Vector2(-22, -20))
	return root


static func _vgrad(a: Color, b: Color, h: int) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


# =====================================================================
# 2. WORLD MAP: 3D isometric (togtmol ontsog), chirj hodolgono, zoom, baruun sidebar
# =====================================================================
## map_view: IsoMap (3D render). markers: [[ner, icon, world_pos, tolov]]
static func world_map(map_view: Control, markers: Array, project: Callable, focus := Vector3(-30, 6, -60)) -> Control:
	var root := UIB.full(Control.new())
	root.add_child(UIB.full(map_view))
	# irmegeer baraan vignette
	var vg := _vgrad(Color(S.NAVY_DEEP, 0.7), Color(S.NAVY_DEEP, 0.0), 110)
	UIB.place(root, vg, Control.PRESET_TOP_WIDE)
	# markeruud
	var layer := UIB.full(Control.new())
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(layer)
	# markeruud: scene-d orson daraa (kamer tree-d baih yostoi) bairluulna, chirsen bvrt shinechlegdene
	var place_markers := func():
		for ch in layer.get_children():
			ch.queue_free()
		for m in markers:
			var pos: Vector2 = project.call(m[2])
			var chip := _map_marker(m[0], m[1], m[3])
			layer.add_child(chip)
			var ms := chip.get_combined_minimum_size()
			chip.position = pos - Vector2(ms.x / 2, ms.y + 4)
	layer.ready.connect(func(): place_markers.call_deferred())
	if map_view.has_signal("view_changed"):
		map_view.connect("view_changed", place_markers)
	# deed: butsah + garchig
	var top := UIB.hbox(12)
	var back := Button.new()
	back.theme_type_variation = "Ghost"
	back.custom_minimum_size = Vector2(56, 56)
	var bi := UIB.icon("lucide/chevron-left", 28)
	bi.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bi.position -= Vector2(14, 14)
	back.add_child(bi)
	top.add_child(back)
	var tv := UIB.vbox(0)
	tv.add_child(UIB.label("ЕРТӨНЦИЙН ГАЗРЫН ЗУРАГ", "Overline"))
	tv.add_child(UIB.label("Мэдлэгийн арлууд", "H1"))
	top.add_child(tv)
	UIB.place(root, top, Control.PRESET_TOP_LEFT, Vector2(22, 14))
	# zoom + zaavar
	var zc := UIB.hbox(8)
	for ic in ["lucide/plus", "lucide/minus"]:
		var g := Button.new()
		g.theme_type_variation = "Ghost"
		g.custom_minimum_size = Vector2(56, 56)
		var i := UIB.icon(ic, 24)
		i.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		i.position -= Vector2(12, 12)
		g.add_child(i)
		zc.add_child(g)
	zc.add_child(UIB.chip("lucide/move", "Чирж хөдөлгөх · хоёр хуруугаар томруулах", S.IVORY_DIM, "GlassThin", "Caption"))
	UIB.place(root, zc, Control.PRESET_BOTTOM_LEFT, Vector2(22, -20))
	# baruun sidebar
	var sbar := _island_sidebar(map_view)
	UIB.place(root, sbar, Control.PRESET_RIGHT_WIDE, Vector2(-18, 0))
	# preview zurgiig songoson araliin tov deer taslana
	layer.ready.connect(func():
		var at := sbar.find_child("Preview", true, false)
		if at:
			var c: Vector2 = project.call(focus)
			((at as TextureRect).texture as AtlasTexture).region = Rect2(c - Vector2(230, 90), Vector2(460, 180)))
	return root


static func _map_marker(name: String, ic: String, state: String) -> Control:
	var v := UIB.vbox(2)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := UIB.panel("Chip")
	if state == "selected":
		var ss := S.flat(S.GOLD, S.R_PILL, Color(S.IVORY, 0.6), 1, 7)
		ss.content_margin_left = 14
		ss.content_margin_right = 16
		ss.shadow_color = Color(S.GOLD, 0.45)
		ss.shadow_size = 12
		p.add_theme_stylebox_override("panel", ss)
	elif state == "locked":
		var sb := S.flat(Color(S.VIOLET, 0.42), S.R_PILL, Color(S.IVORY, 0.25), 1, 6)
		sb.content_margin_left = 12
		sb.content_margin_right = 14
		p.add_theme_stylebox_override("panel", sb)
	elif state != "selected":
		var sb2 := S.flat(Color(S.NAVY, 0.82), S.R_PILL, S.LINE, 1, 6)
		sb2.content_margin_left = 12
		sb2.content_margin_right = 14
		p.add_theme_stylebox_override("panel", sb2)
	var h := UIB.hbox(8)
	p.add_child(h)
	var col: Color = S.NAVY if state == "selected" else (S.IVORY if state == "open" else (S.EMERALD if state == "done" else Color("#cfc6ea")))
	h.add_child(UIB.icon(ic, 22, col))
	h.add_child(UIB.label(name, "Title" if state == "selected" else "Caption"))
	if state == "locked":
		h.add_child(UIB.icon("lucide/lock", 16, Color("#cfc6ea")))
	(h.get_child(1) as Label).add_theme_color_override("font_color", S.NAVY if state == "selected" else S.IVORY)
	v.add_child(p)
	# doorh tseg (pin)
	var pin := Control.new()
	pin.custom_minimum_size = Vector2(12, 12)
	pin.draw.connect(func():
		pin.draw_circle(Vector2(6, 6), 5, S.GOLD if state == "selected" else col)
		pin.draw_arc(Vector2(6, 6), 5, 0, TAU, 20, S.NAVY_DEEP, 1.5, true))
	pin.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pin)
	return v


static func _island_sidebar(map_view: Control) -> Control:
	var p := UIB.panel("Glass")
	p.custom_minimum_size = Vector2(400, 0)
	var v := UIB.vbox(12)
	p.add_child(v)
	# preview: map-iin render-ees taslasan heseg
	var prev := PanelContainer.new()
	prev.add_theme_stylebox_override("panel", S.flat(S.NAVY_DEEP, S.R_S, Color(S.GOLD, 0.45), 1, 0))
	prev.custom_minimum_size = Vector2(0, 150)
	prev.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	if map_view is SubViewportContainer:
		var at := AtlasTexture.new()
		at.atlas = (map_view.get_child(0) as SubViewport).get_texture()
		at.region = Rect2(470, 230, 420, 165)
		var tr := TextureRect.new()
		tr.name = "Preview"
		tr.texture = at
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		prev.add_child(tr)
	v.add_child(prev)
	var hd := UIB.hbox(8)
	hd.add_child(UIB.label("АРАЛ · НЭЭЛТТЭЙ", "Overline"))
	hd.add_child(UIB.spacer())
	hd.add_child(UIB.chip("gi/atom", "Физик", S.EMERALD, "Chip", "Caption"))
	v.add_child(hd)
	v.add_child(UIB.label("Шинжлэх ухааны арал", "H1"))
	v.add_child(UIB.label("Хөдөлгөөн, дулаан, цахилгааны нууцыг туршилтаар тайлдаг арал. Станц бүр шинэ мэдлэг нээнэ.", "Caption", true))
	var ex := UIB.hbox(14)
	ex.add_child(UIB.ring(0.2, S.GOLD, 68))
	var exv := UIB.vbox(2)
	exv.add_child(UIB.label("Судалсан", "Caption"))
	exv.add_child(UIB.label("2 / 10 станц", "Title"))
	ex.add_child(exv)
	v.add_child(ex)
	v.add_child(UIB.rule(S.LINE))
	v.add_child(UIB.label("БҮСҮҮД", "Overline"))
	for z in [["gi/lightning-helix", "Хөдөлгөөн & Хурд", "2 / 2", "done"], ["gi/lantern-flame", "Дулааны төв", "Удахгүй", "locked"], ["gi/rune-stone", "Цахилгааны лаб", "0 / 4", "open"], ["gi/pencil-ruler", "Геометрийн хэмжээс", "Удахгүй", "locked"]]:
		var r := UIB.hbox(10)
		var col: Color = S.EMERALD if z[3] == "done" else (S.IVORY if z[3] == "open" else Color(S.IVORY, 0.35))
		r.add_child(UIB.icon(z[0], 24, col))
		var l := UIB.label(z[1], "Body")
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if z[3] == "locked":
			l.add_theme_color_override("font_color", Color(S.IVORY, 0.45))
		r.add_child(l)
		if z[3] == "locked":
			r.add_child(UIB.icon("lucide/lock", 16, Color(S.IVORY, 0.4)))
		var st := UIB.label(z[2], "Caption")
		if z[3] == "done":
			st.add_theme_color_override("font_color", S.EMERALD)
		r.add_child(st)
		v.add_child(r)
	v.add_child(UIB.spacer())
	var bs := UIB.hbox(10)
	var a := UIB.button("Судлах", "Ghost", "gi/magnifying-glass")
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := UIB.button("Арал руу орох", "Primary", "lucide/chevron-right")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bs.add_child(a)
	bs.add_child(b)
	v.add_child(bs)
	return p


# =====================================================================
# 3. LESSONS: Adventure Quest Journal (neegdsen nom)
# =====================================================================
static func lessons() -> Control:
	var root := UIB.full(Control.new())
	var dim := ColorRect.new()
	dim.color = Color(S.NAVY_DEEP, 0.72)
	root.add_child(UIB.full(dim))
	var v := UIB.vbox(14)
	root.add_child(UIB.full(UIB.margin(v, 110, 18, 28, 22)))
	# deed: garchig + subject tab + status
	var top := UIB.hbox(16)
	var tv := UIB.vbox(0)
	tv.add_child(UIB.label("АДАЛ ЯВДЛЫН ТЭМДЭГЛЭЛ", "Overline"))
	tv.add_child(UIB.label("Даалгаврууд", "H1"))
	top.add_child(tv)
	top.add_child(UIB.spacer())
	var tabs := UIB.hbox(4)
	for t in [["Физик", true, "gi/atom"], ["Математик", false, "gi/abacus"]]:
		var b := Button.new()
		b.text = t[0]
		b.theme_type_variation = "TabActive" if t[1] else "Tab"
		b.icon = load("res://assets/ui/icons/%s.svg" % t[2])
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_color_override("icon_normal_color", S.EMERALD if t[1] else S.IVORY_DIM)
		tabs.add_child(b)
	top.add_child(tabs)
	top.add_child(status_cluster())
	v.add_child(top)
	# nom: 2 huudas
	var book := UIB.hbox(0)
	book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(book)
	var left := UIB.panel("Journal")
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lsb := S.paper(S.R_S)
	lsb.corner_radius_top_right = 0
	lsb.corner_radius_bottom_right = 0
	left.add_theme_stylebox_override("panel", lsb)
	book.add_child(left)
	var spine := ColorRect.new()
	spine.color = Color("#b9ab86")
	spine.custom_minimum_size = Vector2(3, 0)
	book.add_child(spine)
	var right := UIB.panel("Journal")
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rsb := S.paper(S.R_S)
	rsb.corner_radius_top_left = 0
	rsb.corner_radius_bottom_left = 0
	rsb.bg_color = Color("#EEE9DE")
	right.add_theme_stylebox_override("panel", rsb)
	book.add_child(right)
	# zuun huudas: bvleg -> daalgavar
	var lv := UIB.vbox(8)
	left.add_child(lv)
	var chs: Array = _al("ContentLoader").chapters("physics")
	var roman := ["I", "II", "III", "IV"]
	for ci in chs.size():
		var ch: Dictionary = chs[ci]
		var locked := ci > 0
		var hh := UIB.hbox(10)
		var hl := UIB.label("%s. %s" % [roman[ci], ch.get("name", "")], "InkH2")
		if locked:
			hl.add_theme_color_override("font_color", Color(S.INK, 0.4))
		hh.add_child(hl)
		hh.add_child(UIB.spacer())
		hh.add_child(UIB.label(ch.get("semester", ""), "InkCaption"))
		lv.add_child(hh)
		lv.add_child(UIB.rule(Color(S.GOLD, 0.55)))
		if locked:
			var lk := UIB.hbox(8)
			lk.add_child(UIB.icon("lucide/lock", 16, Color(S.INK, 0.45)))
			lk.add_child(UIB.label("Өмнөх бүлгийг дуусгавал нээгдэнэ", "InkCaption"))
			lv.add_child(lk)
			continue
		var rooms: Array = ch.get("rooms", [])
		for ri in rooms.size():
			var rm: Dictionary = _al("ContentLoader").get_room("physics", ci + 1, ri + 1)
			var st := "done" if ri == 0 else ("now" if ri == 1 else "lock")
			var row := PanelContainer.new()
			var rsb2 := S.flat(Color(S.GOLD, 0.18) if st == "now" else Color(0, 0, 0, 0), 6, Color(S.GOLD, 0.7) if st == "now" else Color(0, 0, 0, 0), 1, 8)
			row.add_theme_stylebox_override("panel", rsb2)
			var rh := UIB.hbox(10)
			row.add_child(rh)
			var ic: String = "gi/checked-shield" if st == "done" else ("gi/quill-ink" if st == "now" else "lucide/lock")
			var icol: Color = S.TEAL if st == "done" else (Color("#8A6A22") if st == "now" else Color(S.INK, 0.35))
			rh.add_child(UIB.icon(ic, 22, icol))
			var t := UIB.label("%d.%d  %s" % [ci + 1, ri + 1, rm.get("title", rm.get("name", "Өрөө %d" % (ri + 1)))], "InkBody")
			if st == "lock":
				t.add_theme_color_override("font_color", Color(S.INK, 0.4))
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rh.add_child(t)
			if st == "done":
				rh.add_child(UIB.label("Дууссан", "InkCaption"))
			lv.add_child(row)
	# baruun huudas: songoson daalgavar
	var rv := UIB.vbox(10)
	right.add_child(rv)
	rv.add_child(UIB.label("ДААЛГАВАР 1.2 · ХӨДӨЛГӨӨН", "InkOverline"))
	var room2: Dictionary = _al("ContentLoader").get_room("physics", 1, 2)
	rv.add_child(UIB.label(room2.get("title", room2.get("name", "Дундаж хурд")), "InkH2"))
	rv.add_child(UIB.label(room2.get("textbook_section", ""), "InkCaption", true))
	rv.add_child(UIB.label("Бөмбөгийн өнхрөх замыг хэмжиж, цаг хугацаатай нь харьцуулан дундаж хурдыг ол. Motion Park-ийн фотогейт танд туслана.", "InkBody", true))
	rv.add_child(UIB.rule(Color(S.GOLD, 0.55)))
	rv.add_child(UIB.label("ЗОРИЛГО", "InkOverline"))
	for o in [["Замын уртыг хэмжих", true], ["Хоёр фотогейтийн хугацааг тэмдэглэх", true], ["v = s / t-г ашиглан хурдыг олох", false]]:
		var oh := UIB.hbox(10)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", S.flat(S.TEAL if o[1] else Color(0, 0, 0, 0), 4, Color(S.INK, 0.45), 1, 2))
		box.custom_minimum_size = Vector2(22, 22)
		if o[1]:
			box.add_child(UIB.icon("lucide/check", 16, S.IVORY))
		oh.add_child(box)
		oh.add_child(UIB.label(o[0], "InkBody"))
		rv.add_child(oh)
	rv.add_child(UIB.rule(Color(S.GOLD, 0.55)))
	rv.add_child(UIB.label("ШАГНАЛ", "InkOverline"))
	var rw := UIB.hbox(10)
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", S.flat(Color(S.EMERALD, 0.16), S.R_PILL, Color(S.EMERALD, 0.6), 1, 6))
	var kh := UIB.hbox(6)
	kh.add_child(UIB.icon("gi/atom", 20, S.TEAL))
	kh.add_child(UIB.label("+1 Физикийн мэдлэг", "InkBody"))
	k.add_child(kh)
	rw.add_child(k)
	var g := PanelContainer.new()
	g.add_theme_stylebox_override("panel", S.flat(Color(S.GOLD, 0.2), S.R_PILL, Color(S.GOLD, 0.8), 1, 6))
	var gh := UIB.hbox(6)
	gh.add_child(UIB.icon("gi/two-coins", 20, Color("#8A6A22")))
	gh.add_child(UIB.label("+10 Game Points", "InkBody"))
	g.add_child(gh)
	rw.add_child(g)
	rv.add_child(rw)
	rv.add_child(UIB.spacer())
	var bs := UIB.hbox(10)
	var go3d := UIB.button("3D станц руу очих", "InkGhost", "gi/compass")
	go3d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go3d.add_theme_color_override("icon_normal_color", S.INK)
	var cont := UIB.button("Үргэлжлүүлэх", "Primary", "lucide/chevron-right")
	cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cont.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bs.add_child(go3d)
	bs.add_child(cont)
	rv.add_child(bs)
	UIB.place(root, rail(1), Control.PRESET_CENTER_LEFT, Vector2(16, 0))
	return root


# =====================================================================
# 4. CHARACTER: dvr tomoor + dvrvvdiin tsugluulga (Mage + shine dvr, premium)
# =====================================================================
const CHARS := [
	# [glb, ner, vvreg, icon, tolov, une]
	["Mage", "Шидтэн", "Таны үндсэн дүр", "gi/pointy-hat", "active", 0],
	["Rogue", "Мөрдөгч", "Түвшин 3-т нээгдсэн", "gi/hood", "owned", 0],
	["Knight", "Хамгаалагч", "Энгийн дүр", "gi/visored-helm", "buy", 300],
	["Barbarian", "Уулын баатар", "Ховор дүр", "gi/barbarian", "buy", 500],
	["Rogue_Hooded", "Сүүдрийн судлаач", "Домогт дүр", "gi/cowled", "premium", 1200],
]


static func character(preview: Control, sel := 2) -> Control:
	var root := UIB.full(Control.new())
	var bg := ColorRect.new()
	bg.color = Color(S.NAVY_DEEP, 0.9)
	root.add_child(UIB.full(bg))
	# gerliin tolbo (dvriin ard)
	var glow := Control.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func():
		var c := Vector2(glow.size.x * 0.33, glow.size.y * 0.55)
		for i in 8:
			glow.draw_circle(c, 300 - i * 34, Color(S.TEAL, 0.07)))
	root.add_child(UIB.full(glow))
	var h := UIB.hbox(18)
	root.add_child(UIB.full(UIB.margin(h, 110, 18, 24, 22)))
	# zuun: dvr
	var left := UIB.vbox(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c: Array = CHARS[sel]
	left.add_child(UIB.label("ДҮРИЙН ЦУГЛУУЛГА", "Overline"))
	left.add_child(UIB.label(c[1], "Display"))
	var tags := UIB.hbox(8)
	tags.add_child(UIB.chip("", S.RARITY_NAME["common"] if c[5] < 500 else S.RARITY_NAME["rare"], S.IVORY, "Chip", "Caption"))
	tags.add_child(UIB.chip("gi/sparkles", "Гоёлын дүр · тоглоомын давуу тал өгөхгүй", S.GOLD, "Chip", "Caption"))
	left.add_child(tags)
	left.add_child(preview)
	h.add_child(left)
	# baruun: tsugluulga
	var right := UIB.panel("Glass")
	right.custom_minimum_size = Vector2(470, 0)
	var rv := UIB.vbox(10)
	right.add_child(rv)
	var rt := UIB.hbox(10)
	rt.add_child(UIB.label("Дүрүүд", "H2"))
	rt.add_child(UIB.spacer())
	rt.add_child(UIB.chip("gi/two-coins", "240", S.GOLD, "ChipGold", "Title"))
	rv.add_child(rt)
	for i in CHARS.size():
		rv.add_child(_char_row(CHARS[i], i == sel))
	rv.add_child(UIB.spacer())
	var note := UIB.label("Game Points-ыг зөвхөн суралцаж цуглуулна. Бодит мөнгөөр юу ч худалдахгүй.", "Caption", true)
	rv.add_child(note)
	var buy := UIB.button("Нээх · 300 GP", "Gold", "gi/two-coins")
	buy.add_theme_color_override("icon_normal_color", S.NAVY)
	rv.add_child(buy)
	h.add_child(right)
	UIB.place(root, rail(2), Control.PRESET_CENTER_LEFT, Vector2(16, 0))
	return root


static func _char_row(c: Array, selected: bool) -> Control:
	var st: String = c[4]
	var premium := st == "premium"
	var p := PanelContainer.new()
	var border: Color = Color(S.GOLD, 0.9) if selected else (Color(S.GOLD, 0.45) if premium else S.LINE)
	var bgc: Color = Color(S.TEAL, 0.55) if selected else Color(S.NAVY_DEEP, 0.55)
	var sb := S.flat(bgc, S.R_S, border, 1, 10)
	if premium:
		sb.shadow_color = Color(S.GOLD, 0.25)
		sb.shadow_size = 8
	p.add_theme_stylebox_override("panel", sb)
	var h := UIB.hbox(12)
	p.add_child(h)
	var port := PanelContainer.new()
	port.add_theme_stylebox_override("panel", S.flat(Color(S.GOLD, 0.15) if premium else Color(S.IVORY, 0.06), S.R_S, Color(S.GOLD, 0.6) if premium else S.LINE, 1, 6))
	port.add_child(UIB.icon(c[3], 34, S.GOLD if premium else S.IVORY))
	h.add_child(port)
	var v := UIB.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(UIB.label(c[1], "Title"))
	v.add_child(UIB.label(c[2], "Caption"))
	h.add_child(v)
	match st:
		"active":
			h.add_child(UIB.chip("lucide/check", "Идэвхтэй", S.EMERALD, "Chip", "Caption"))
		"owned":
			h.add_child(UIB.label("Танд байгаа", "Caption"))
		_:
			h.add_child(UIB.chip("gi/two-coins", str(c[5]), S.GOLD, "ChipGold" if premium or selected else "Chip", "Title"))
	return p


# =====================================================================
# 5. INVENTORY: tseverhen fantasy RPG
# =====================================================================
const ITEMS := [
	["gi/wizard-staff", "Мэргэдийн таяг", "epic"], ["gi/cape", "Аянгын нөмрөг", "rare"], ["gi/pointy-hat", "Оддын малгай", "legendary"],
	["gi/lantern-flame", "Судлаачийн дэнлүү", "common"], ["gi/crystal-ball", "Болор бөмбөлөг", "epic"], ["gi/compass", "Зүг заагч", "common"],
	["gi/rune-stone", "Цахилгааны рун", "rare"], ["gi/magnifying-glass", "Томруулдаг шил", "common"], ["gi/quill-ink", "Судлаачийн үзэг", "common"],
	["gi/scroll-unfurled", "Ньютоны товхимол", "rare"], ["gi/trophy-cup", "Хурдны цом", "epic"],
]


static func inventory(sel := 0) -> Control:
	var root := UIB.full(Control.new())
	var bg := ColorRect.new()
	bg.color = Color(S.NAVY_DEEP, 0.74)
	root.add_child(UIB.full(bg))
	var h := UIB.hbox(18)
	root.add_child(UIB.full(UIB.margin(h, 110, 18, 24, 22)))
	var left := UIB.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UIB.hbox(12)
	var tv := UIB.vbox(0)
	tv.add_child(UIB.label("СУДЛААЧИЙН ЦҮНХ", "Overline"))
	tv.add_child(UIB.label("Цүнх", "H1"))
	top.add_child(tv)
	top.add_child(UIB.spacer())
	top.add_child(UIB.label("11 / 24", "Caption"))
	left.add_child(top)
	var tabs := UIB.hbox(4)
	for t in [["Бүгд", true], ["Хувцас", false], ["Багаж", false], ["Олдвор", false]]:
		var b := Button.new()
		b.text = t[0]
		b.theme_type_variation = "TabActive" if t[1] else "Tab"
		tabs.add_child(b)
	left.add_child(tabs)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	for i in 24:
		grid.add_child(_slot(ITEMS[i] if i < ITEMS.size() else [], i == sel))
	left.add_child(grid)
	h.add_child(left)
	# baruun: delgerengvi
	var it: Array = ITEMS[sel]
	var rc: Color = S.RARITY[it[2]]
	var d := UIB.panel("Glass")
	d.custom_minimum_size = Vector2(380, 0)
	var dv := UIB.vbox(12)
	d.add_child(dv)
	var big := PanelContainer.new()
	var bsb := S.flat(Color(rc, 0.12), S.R, Color(rc, 0.8), 1, 18)
	bsb.shadow_color = Color(rc, 0.3)
	bsb.shadow_size = 16
	big.add_theme_stylebox_override("panel", bsb)
	big.custom_minimum_size = Vector2(0, 170)
	var bi := UIB.icon(it[0], 110, rc.lightened(0.15))
	big.add_child(bi)
	dv.add_child(big)
	var rr := UIB.hbox(8)
	rr.add_child(UIB.chip("", S.RARITY_NAME[it[2]], rc, "Chip", "Caption"))
	rr.add_child(UIB.chip("", "Хувцас · Гар", S.IVORY_DIM, "Chip", "Caption"))
	dv.add_child(rr)
	dv.add_child(UIB.label(it[1], "H1"))
	dv.add_child(UIB.label("Эртний мэргэдийн шидэт таяг. Mage-ийн гарт гэрэлтэж харагдана.", "Caption", true))
	dv.add_child(UIB.rule(S.LINE))
	var src := UIB.hbox(10)
	src.add_child(UIB.icon("gi/rune-stone", 22, S.EMERALD))
	var sl := UIB.label("Цахилгааны лабын 4 станцыг дуусгаж олсон", "Caption", true)
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	src.add_child(sl)
	dv.add_child(src)
	var fx := UIB.hbox(10)
	fx.add_child(UIB.icon("lucide/info", 20, S.IVORY_DIM))
	fx.add_child(UIB.label("Гоёл. Оноо, hint-д нөлөөлөхгүй.", "Caption"))
	dv.add_child(fx)
	dv.add_child(UIB.spacer())
	var eq := UIB.button("Тоноглох", "Primary", "lucide/check")
	dv.add_child(eq)
	h.add_child(d)
	UIB.place(root, rail(3), Control.PRESET_CENTER_LEFT, Vector2(16, 0))
	return root


static func _slot(it: Array, selected: bool) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(92, 92)
	if it.is_empty():
		p.add_theme_stylebox_override("panel", S.flat(Color(S.NAVY_DEEP, 0.45), S.R_S, Color(S.IVORY, 0.07), 1, 8))
		return p
	var rc: Color = S.RARITY[it[2]]
	var sb := S.flat(Color(S.NAVY_DEEP, 0.7) if not selected else Color(S.TEAL, 0.6), S.R_S, Color(rc, 0.9 if selected else 0.55), 2 if selected else 1, 8)
	if it[2] == "legendary" or selected:
		sb.shadow_color = Color(rc, 0.35)
		sb.shadow_size = 10
	p.add_theme_stylebox_override("panel", sb)
	var c := Control.new()
	p.add_child(c)
	var ic := UIB.icon(it[0], 54, rc.lightened(0.2) if it[2] != "common" else S.IVORY)
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.position -= Vector2(27, 27)
	c.add_child(ic)
	# zereglel tseg (zuun deed)
	var dot := ColorRect.new()
	dot.color = rc
	dot.size = Vector2(6, 6)
	dot.position = Vector2(2, 2)
	c.add_child(dot)
	return p


# =====================================================================
# 0. DESIGN SYSTEM sambar
# =====================================================================
static func ds_board() -> Control:
	var root := ColorRect.new()
	root.color = S.NAVY_DEEP
	UIB.full(root)
	var v := UIB.vbox(16)
	root.add_child(UIB.full(UIB.margin(v, 36, 24, 36, 24)))
	var th := UIB.hbox(12)
	var tv := UIB.vbox(0)
	tv.add_child(UIB.label("EDUISLAND DESIGN SYSTEM v2", "Overline"))
	tv.add_child(UIB.label("Glass + Adventure Journal", "Display"))
	th.add_child(tv)
	th.add_child(UIB.spacer())
	th.add_child(UIB.label("Cormorant Garamond: гарчиг\nInter: UI, тоо, текст", "Caption"))
	v.add_child(th)
	var pal := UIB.hbox(12)
	for c in [["Deep Navy", S.NAVY, "Үндсэн · panel, фон"], ["Deep Teal", S.TEAL, "2-р · сонгосон"], ["Emerald", S.EMERALD, "Үйлдэл · Физик"], ["Antique Gold", S.GOLD, "Accent · GP, идэвх"], ["Warm Ivory", S.IVORY, "Текст · тэмдэглэл"], ["Mystic Violet", S.VIOLET, "Нууц · Математик"]]:
		var sv := UIB.vbox(4)
		var sw := Panel.new()
		sw.custom_minimum_size = Vector2(150, 64)
		sw.add_theme_stylebox_override("panel", S.flat(c[1], S.R_S, S.LINE, 1, 0))
		sv.add_child(sw)
		sv.add_child(UIB.label(c[0], "Title"))
		sv.add_child(UIB.label("#%s · %s" % [(c[1] as Color).to_html(false).to_upper(), c[2]], "Caption"))
		pal.add_child(sv)
	v.add_child(pal)
	var row := UIB.hbox(28)
	var tvv := UIB.vbox(4)
	tvv.add_child(UIB.label("Display 46 · Мэдлэгийн арал", "Display"))
	tvv.add_child(UIB.label("H1 34 · Шинжлэх ухааны арал", "H1"))
	tvv.add_child(UIB.label("Title 20 · Станц 1 · Дундаж хурд", "Title"))
	tvv.add_child(UIB.label("Body 18 · Бөмбөгийн хурдыг хэмжинэ.", "Body"))
	tvv.add_child(UIB.label("Caption 15 · Туслах тайлбар", "Caption"))
	tvv.add_child(UIB.label("OVERLINE 13 · ДАРААГИЙН ЭРЭЛ", "Overline"))
	row.add_child(tvv)
	var bv := UIB.vbox(12)
	var b1 := UIB.hbox(10)
	b1.add_child(UIB.button("Арал руу орох", "Primary", "lucide/chevron-right"))
	b1.add_child(UIB.button("Судлах", "Ghost", "gi/magnifying-glass"))
	bv.add_child(b1)
	var b2 := UIB.hbox(10)
	var gb := UIB.button("Нээх · 300 GP", "Gold", "gi/two-coins")
	gb.add_theme_color_override("icon_normal_color", S.NAVY)
	b2.add_child(gb)
	b2.add_child(UIB.chip("gi/two-coins", "240", S.GOLD, "ChipGold"))
	b2.add_child(UIB.chip("gi/atom", "18", S.EMERALD))
	b2.add_child(UIB.chip("gi/abacus", "9", S.KNOW["math"]["col"]))
	bv.add_child(b2)
	var b3 := UIB.hbox(10)
	b3.add_child(_rail_btn("gi/treasure-map", "", true))
	b3.add_child(_rail_btn("gi/spell-book", "", false))
	b3.add_child(UIB.tip("Газрын зураг · M"))
	b3.add_child(UIB.ring(0.2, S.GOLD, 64))
	var bars := UIB.vbox(8)
	bars.add_child(UIB.bar(0.6, S.EMERALD, 180))
	bars.add_child(UIB.bar(0.3, S.KNOW["math"]["col"], 180))
	b3.add_child(bars)
	bv.add_child(b3)
	row.add_child(bv)
	v.add_child(row)
	var ir := UIB.hbox(14)
	for n in ["gi/treasure-map", "gi/spell-book", "gi/wizard-face", "gi/knapsack", "lucide/settings", "gi/two-coins", "gi/atom", "gi/abacus", "gi/compass", "gi/magic-portal", "gi/padlock", "gi/light-bulb", "gi/teacher", "gi/checked-shield", "gi/quill-ink", "gi/crystal-ball", "lucide/bell", "lucide/wifi-off"]:
		ir.add_child(UIB.icon(n, 34, S.GOLD if n in ["gi/two-coins"] else S.IVORY))
	v.add_child(ir)
	v.add_child(UIB.label("Radius 8 / 12 · Хүрээ 1px · Сүүдэр зөөлөн · Blur shader байхгүй · Animation 0.06–0.25 с (scale, opacity) · Товч ≥ 64–72 px · Icon: game-icons.net (CC BY 3.0) + Lucide (ISC)", "Caption", true))
	return root
