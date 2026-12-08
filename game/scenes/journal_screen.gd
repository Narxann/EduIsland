extends Control
## Sudlaachiin temdeglel (v3). Suragch YU CH BICHIHGUI - togloom uuruu bugluunu:
##   Хэмжилт - turshilt buriin hemjiltiin husnegt (+ 2 too-tei bol jijig grafik)
##   Олдвор  - olson oldvoruud (barimt + eh survalj), oldoogui ni "?"
##   Томьёо  - duusgasan dasgaluudiin tomyo (uruunii JSON "journal")

var main: Node
var args := {}

var subject := ""
var _tabs: Array = []
var _body: VBoxContainer
var _tab := 0


func _ready() -> void:
	subject = args.get("subject", "physics")
	var isl := ContentLoader.get_island(subject)
	main.set_top("Судлаачийн тэмдэглэл", isl.get("title", ""), _back)
	_bg()
	var m := UI.margin(24, 12, 24, 24)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(m)
	var v := UI.vbox(16)
	m.add_child(v)
	var row := UI.hbox(10)
	v.add_child(row)
	for t in ["Хэмжилт", "Олдвор", "Томьёо"]:
		var b := UI.glass_button(t, 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		var i := _tabs.size()
		b.pressed.connect(func(): _show(i))
		row.add_child(b)
		_tabs.append(b)
	v.add_child(UI.label("Энд юу ч бичих хэрэггүй: туршилт, олдвор бүр автоматаар бүртгэгдэнэ.", 22, UI.ON_GLASS_SUB, 700))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_body = UI.vbox(16)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_body)
	_show(int(args.get("tab", 0)))


func _back() -> void:
	if args.get("back", "") == "outdoor":
		main.show_screen("outdoor", {"subject": subject, "c": args.get("c", 1)})
	else:
		main.open_island(subject)


func _show(i: int) -> void:
	_tab = i
	for k in _tabs.size():
		var b: Button = _tabs[k]
		if k == i:
			UI.set_ghost_style(b, Color(0.18, 0.44, 0.87, 0.85), Color(0.6, 0.8, 1.0, 0.9))
		else:
			var n := UI.box_style(Color(0.06, 0.10, 0.17, 0.62), 26, Color(0.55, 0.75, 1.0, 0.35), 2)
			for st in ["normal", "hover", "focus", "pressed"]:
				b.add_theme_stylebox_override(st, n)
		b.add_theme_color_override("font_color", Color.WHITE)
	for ch in _body.get_children():
		ch.queue_free()
	match i:
		0: _measurements()
		1: _artifacts()
		2: _formulas()


# ---------- Хэмжилт ----------

func _measurements() -> void:
	var any := false
	for c in range(1, ContentLoader.chapters(subject).size() + 1):
		for r in range(1, ContentLoader.room_count(subject, c) + 1):
			var rec := GameState.records(subject, c, r)
			if rec.is_empty():
				continue
			any = true
			var room := ContentLoader.get_room(subject, c, r)
			var card := UI.glass(28)
			var v := UI.vbox(10)
			card.add_child(v)
			v.add_child(UI.label("%s · %s" % [ContentLoader.chapter(subject, c).get("name", ""), room.get("title", "")], 28, Color.WHITE, 900))
			var cols: Array = rec.get("cols", [])
			var rows: Array = rec.get("rows", [])
			var g := GridContainer.new()
			g.columns = maxi(1, cols.size() if not cols.is_empty() else (rows[0].size() if not rows.is_empty() else 1))
			g.add_theme_constant_override("h_separation", 28)
			g.add_theme_constant_override("v_separation", 6)
			for col in cols:
				g.add_child(UI.label(str(col), 22, UI.ON_GLASS_SUB, 900, false))
			for row in rows:
				for cell in row:
					g.add_child(UI.label(str(cell), 26, Color.WHITE, 800, false))
			v.add_child(g)
			var pts := _numeric(rows)
			if pts.size() >= 2:
				v.add_child(_chart(pts, str(cols[0]) if cols.size() > 0 else "", str(cols[1]) if cols.size() > 1 else ""))
			_body.add_child(card)
	if not any:
		_empty("Туршилт хийхэд хэмжилтүүд энд автоматаар бичигдэнэ.")


## Mur bur-iin ehnii 2 baganiig too bolgono ("20°" -> 20, "1.23 с" -> 1.23)
func _numeric(rows: Array) -> Array:
	var pts: Array = []
	for row in rows:
		if row.size() < 2:
			return []
		var x := _num(str(row[0]))
		var y := _num(str(row[1]))
		if is_nan(x) or is_nan(y):
			return []
		pts.append(Vector2(x, y))
	pts.sort_custom(func(a, b): return a.x < b.x)
	return pts


func _num(s: String) -> float:
	var t := ""
	for ch in s:
		if ch in "0123456789.-":
			t += ch
		elif t != "":
			break
	return float(t) if t.is_valid_float() else NAN


## Jijig shugaman grafik (_draw), nemelt nom-iin san hereggui
func _chart(pts: Array, xl: String, yl: String) -> Control:
	var ch := Control.new()
	ch.custom_minimum_size = Vector2(0, 240)
	ch.draw.connect(func():
		var w := ch.size.x
		var h := ch.size.y
		var pad := Vector2(70, 40)
		var minx: float = pts[0].x
		var maxx: float = pts[-1].x
		var maxy := 0.0
		for p in pts:
			maxy = maxf(maxy, p.y)
		maxy *= 1.2
		var f := UI.font(800)
		var to := func(p: Vector2) -> Vector2:
			var tx := 0.5 if maxx == minx else (p.x - minx) / (maxx - minx)
			return Vector2(pad.x + tx * (w - pad.x - 30), h - pad.y - p.y / maxy * (h - pad.y - 20))
		ch.draw_line(Vector2(pad.x, h - pad.y), Vector2(w - 20, h - pad.y), Color(1, 1, 1, 0.4), 2)
		ch.draw_line(Vector2(pad.x, 10), Vector2(pad.x, h - pad.y), Color(1, 1, 1, 0.4), 2)
		var prev := Vector2.ZERO
		for i in pts.size():
			var q: Vector2 = to.call(pts[i])
			if i > 0:
				ch.draw_line(prev, q, Color("#6fb2ff"), 4, true)
			ch.draw_circle(q, 8, Color("#ffd75a"))
			ch.draw_string(f, Vector2(q.x - 24, h - 8), _fmt(pts[i].x), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, UI.ON_GLASS_SUB)
			ch.draw_string(f, Vector2(q.x - 20, q.y - 14), _fmt(pts[i].y), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
			prev = q
		ch.draw_string(f, Vector2(4, 24), yl, HORIZONTAL_ALIGNMENT_LEFT, pad.x + 120, 20, UI.ON_GLASS_SUB)
		ch.draw_string(f, Vector2(w - 160, h - pad.y - 10), xl, HORIZONTAL_ALIGNMENT_RIGHT, 140, 20, UI.ON_GLASS_SUB))
	return ch


## 20.0 -> "20", 1.2300001 -> "1.23"
func _fmt(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else "%.2f" % x


# ---------- Олдвор ----------

func _artifacts() -> void:
	var all := ContentLoader.artifacts(subject)
	var found := 0
	for a in all:
		if GameState.has_artifact(subject, a["id"]):
			found += 1
	_body.add_child(UI.label("Олсон: %d / %d" % [found, all.size()], 28, Color("#ffd75a"), 900))
	for a in all:
		var card := UI.glass(28)
		var v := UI.vbox(8)
		card.add_child(v)
		var c := int(a.get("chapter", 1))
		var zone: String = ContentLoader.chapter(subject, c).get("zone", {}).get("name", "")
		if GameState.has_artifact(subject, a["id"]):
			v.add_child(UI.label(str(a.get("title", "")), 30, Color("#ffd75a"), 900))
			v.add_child(UI.label(str(a.get("text", "")), 24, Color.WHITE, 700))
			if a.has("link"):
				v.add_child(UI.label(str(a["link"]), 24, Color("#8fd0ff"), 800))
			v.add_child(UI.label("Эх сурвалж: " + str(a.get("source", "")), 20, UI.ON_GLASS_SUB, 700))
		else:
			v.add_child(UI.label("? Олдоогүй олдвор", 28, Color("#c3ccd8"), 900))
			v.add_child(UI.label("%s бүст нуугдсан. Алтан оч гарч буй газрыг хай." % zone, 22, UI.ON_GLASS_SUB, 700))
		_body.add_child(card)


# ---------- Томьёо ----------

func _formulas() -> void:
	var any := false
	for c in range(1, ContentLoader.chapters(subject).size() + 1):
		for r in range(1, ContentLoader.room_count(subject, c) + 1):
			var room := ContentLoader.get_room(subject, c, r)
			var jf: Dictionary = room.get("journal", {})
			if not jf.has("formula"):
				continue
			any = true
			var card := UI.glass(28)
			var v := UI.vbox(6)
			card.add_child(v)
			if GameState.room_state(subject, c, r)["done"]:
				v.add_child(UI.label(str(jf["formula"]), 44, Color.WHITE, 900))
				v.add_child(UI.label(str(jf.get("name", "")), 24, Color("#8fd0ff"), 800))
				v.add_child(UI.label("%s · %s" % [ContentLoader.chapter(subject, c).get("name", ""), room.get("title", "")], 20, UI.ON_GLASS_SUB, 700))
			else:
				v.add_child(UI.label("? ? ?", 40, Color("#6b7686"), 900))
				v.add_child(UI.label("«%s» дасгалыг хийхэд нээгдэнэ" % room.get("title", ""), 22, UI.ON_GLASS_SUB, 700))
			_body.add_child(card)
	if not any:
		_empty("Дасгал дуусгахад нээсэн томьёо энд бичигдэнэ.")


func _empty(t: String) -> void:
	var card := UI.glass(28)
	card.add_child(UI.label(t, 26, UI.ON_GLASS_SUB, 800))
	_body.add_child(card)


func _bg() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color("#1d2b44"), Color("#0b111b")])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.offset_top = -128
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
