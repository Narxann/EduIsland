extends Control
## Arlyn 2D zurmal map (v3). Zurag deer TEXT baihgui: pin, ner, manan-g end zurna.
##   islands.json -> "map": zurgiin zam, chapter.zone: {"name", "pin": [x, y], "fog": [x, y, w, h], "outdoor": uruu}
##   Tsoojtoi bus = manan dotor. Umnuh bulgee duusgahad manan arilna (animation).
##   Pin deer darval: gadaa uruutei bol gadaa 3D uzegdel ruu, ugui bol laboratori (stants) ruu.

var main: Node
var args := {}

var subject := ""
var _canvas: Control          # zurgiin pixel koordinattai (864x1536), _layout() masshtablana
var _tex: Texture2D
var _fogs := {}               # c -> Control (manan blob-uud)
var _pins := {}               # c -> Control
var _t := 0.0
var _next_c := 0


func _ready() -> void:
	subject = args.get("subject", "physics")
	var isl := ContentLoader.get_island(subject)
	var chs := ContentLoader.chapters(subject)
	main.set_top(isl.get("title", subject), "%d бүлэг · %d/%d дасгал" % [chs.size(), GameState.done_count(subject), ContentLoader.total_rooms(subject)],
		func(): main.show_screen("world"))
	clip_contents = true

	_tex = load(str(isl.get("map", "")))
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	var bg := TextureRect.new()
	bg.texture = _tex
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = _tex.get_size()
	_canvas.add_child(bg)

	var restore: Dictionary = GameState.last_restore if GameState.last_restore.get("subject", "") == subject else {}
	GameState.last_restore = {}
	var nx := GameState.next_room(subject)
	_next_c = int(nx.get("c", 0))

	for c in range(1, chs.size() + 1):
		var z: Dictionary = chs[c - 1].get("zone", {})
		if z.is_empty():
			continue
		var unlocked := GameState.chapter_unlocked(subject, c) and ContentLoader.room_count(subject, c) > 0
		# saya neegdsen bus: manan ehleed haragdaj baigaad arilna
		var just_opened: bool = restore.get("chapter_done", false) and int(restore.get("c", 0)) == c - 1
		if not unlocked or just_opened:
			var f := _make_fog(z.get("fog", [0, 0, 0, 0]), c)
			_fogs[c] = f
			_canvas.add_child(f)
			if just_opened:
				_clear_fog(c)
	for c in range(1, chs.size() + 1):
		var z: Dictionary = chs[c - 1].get("zone", {})
		if not z.is_empty():
			var p := _make_pin(c, z)
			_pins[c] = p
			_canvas.add_child(p)
			p.resized.connect(_layout)

	_build_bottom(nx)
	resized.connect(_layout)
	_layout.call_deferred()
	if restore.get("chapter_done", false):
		var done_name: String = ContentLoader.chapter(subject, int(restore["c"])).get("name", "")
		main.toast("%s бүлэг дууслаа! Манан арилж шинэ бүс нээгдлээ." % done_name, 3.5)


## Zurgiig delgetsend "cover" baidlaar bagtaana (utas bur uur hemjeetei)
func _layout() -> void:
	if _tex == null or size.x <= 0:
		return
	var ts := _tex.get_size()
	var k: float = max(size.x / ts.x, size.y / ts.y)
	_canvas.scale = Vector2(k, k)
	_canvas.position = (size - ts * k) / 2.0
	# pin-uud masshtabaas ul hamaaran ijil hemjeetei haragdah
	for c in _pins:
		var p: Control = _pins[c]
		p.scale = Vector2.ONE / k * 0.82
		p.position = p.get_meta("at") - Vector2(p.size.x / 2.0, p.size.y) * p.scale


func _process(delta: float) -> void:
	_t += delta
	# manan udaanaar hulgunu
	for c in _fogs:
		var f: Control = _fogs[c]
		for i in f.get_child_count():
			var b: Control = f.get_child(i)
			var base: Vector2 = b.get_meta("base")
			b.position = base + Vector2(sin(_t * 0.25 + i * 1.7) * 14.0, cos(_t * 0.2 + i) * 6.0)
	# daraagiin zorilgiin pin deesh doosh hudulnu
	if _pins.has(_next_c):
		var p: Control = _pins[_next_c]
		var gem: Control = p.get_meta("gem", null)
		if gem:
			gem.position.y = gem.get_meta("y") + sin(_t * 3.5) * 6.0


# ---------- manan ----------

func _fog_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	# hagas tunglag: bus-iin durs buudgar haragdana (nuuts, gehdee yu baigaa ni sonirholtoi)
	g.colors = PackedColorArray([Color(1, 1, 1, 0.62), Color(0.93, 0.95, 0.98, 0.38), Color(0.9, 0.93, 0.97, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


## fog = [x, y, w, h] (0..1) dotor olon zuulun uul (blob) tarana
func _make_fog(r: Array, c: int) -> Control:
	var ts := _tex.get_size()
	var box := Rect2(float(r[0]) * ts.x, float(r[1]) * ts.y, float(r[2]) * ts.x, float(r[3]) * ts.y)
	var f := Control.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + c
	var tex := _fog_tex()
	var n := int(clampf(box.size.x * box.size.y / 11000.0, 12, 44))
	for i in n:
		var b := TextureRect.new()
		b.texture = tex
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		b.stretch_mode = TextureRect.STRETCH_SCALE
		var s := rng.randf_range(170, 300)
		b.size = Vector2(s * 1.5, s)
		var p := box.position + Vector2(rng.randf() * box.size.x, rng.randf() * box.size.y) - b.size / 2.0
		b.position = p
		b.set_meta("base", p)
		f.add_child(b)
	return f


## Manan arilah animation (bulgee duusgasan bol)
func _clear_fog(c: int) -> void:
	var f: Control = _fogs[c]
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_property(f, "modulate:a", 0.0, 2.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		_fogs.erase(c)
		f.queue_free())


# ---------- pin ----------

func _make_pin(c: int, z: Dictionary) -> Control:
	var ts := _tex.get_size()
	var pin: Array = z.get("pin", [0.5, 0.5])
	var ch := ContentLoader.chapter(subject, c)
	var n := ContentLoader.room_count(subject, c)
	var unlocked := GameState.chapter_unlocked(subject, c) and n > 0
	var done := GameState.chapter_done(subject, c)
	var k := GameState.chapter_done_rooms(subject, c)

	var root := VBoxContainer.new()
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 6)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_meta("at", Vector2(float(pin[0]) * ts.x, float(pin[1]) * ts.y))

	# PanelContainer = hemjee ni dotorh bichgeeree tohirno; darahiig gui_input-aar barina
	var b := PanelContainer.new()
	var bg := Color(0.07, 0.11, 0.18, 0.80) if unlocked else Color(0.22, 0.25, 0.30, 0.72)
	var border := UI.GOLD if c == _next_c else (Color("#6fe39b") if done else Color(1, 1, 1, 0.35))
	var st := UI.box_style(bg, 34, border, 4 if c == _next_c else 2)
	st.content_margin_left = 16
	st.content_margin_right = 26
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	b.add_theme_stylebox_override("panel", st)
	b.custom_minimum_size = Vector2(0, UI.MIN_TOUCH + 8)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := UI.hbox(14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var num := UI.pill(UI.GOLD if unlocked else Color("#8a929c"), 28)
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nl := UI.label("✓" if done else str(c), 30, UI.INK if unlocked else Color.WHITE, 900, false)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.custom_minimum_size = Vector2(30, 0)
	num.add_child(nl)
	h.add_child(num)
	var tv := UI.vbox(0)
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(UI.label("%s · %s" % [ch.get("name", ""), z.get("name", "")], 28, Color.WHITE, 900, false))
	var sub := "бүрэн сэргэсэн" if done else ("%d / %d дасгал" % [k, n] if unlocked else "манан дотор · түгжээтэй")
	tv.add_child(UI.label(sub, 22, UI.ON_GLASS_SUB, 800, false))
	h.add_child(tv)
	b.add_child(h)
	b.gui_input.connect(func(ev: InputEvent):
		var up: bool = (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed) or (ev is InputEventScreenTouch and not ev.pressed)
		if up:
			open_zone(c))
	root.add_child(b)

	# dood tald romb (daraagiin zorilgo = altan, busad = tsagaan)
	var gw := Control.new()
	gw.custom_minimum_size = Vector2(26, 44)
	gw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var gem := ColorRect.new()
	gem.color = UI.GOLD if c == _next_c else (Color.WHITE if unlocked else Color("#a7adb5"))
	gem.size = Vector2(26, 26)
	gem.pivot_offset = Vector2(13, 13)
	gem.rotation = PI / 4
	gem.position = Vector2(0, 8)
	gem.set_meta("y", 8.0)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gw.add_child(gem)
	root.add_child(gw)
	root.set_meta("gem", gem)
	root.reset_size()
	return root


## Bus ruu orno: gadaa uruu duusaagui bol gadaa, ugui bol stants (laboratori)
func open_zone(c: int) -> void:
	var n := ContentLoader.room_count(subject, c)
	if n == 0:
		main.toast("Энэ бүсийн дасгалууд бэлдэгдэж байна.")
		return
	if not GameState.chapter_unlocked(subject, c):
		main.toast("Өмнөх бүлгээ дуусгахад манан арилж энэ бүс нээгдэнэ.")
		_shake(c)
		return
	if ContentLoader.outdoor_room(subject, c) > 0:
		main.show_screen("outdoor", {"subject": subject, "c": c})
	else:
		main.show_screen("lab", {"subject": subject, "c": c})


func _shake(c: int) -> void:
	if not _pins.has(c):
		return
	var p: Control = _pins[c]
	var x := p.position.x
	var tw := create_tween()
	for i in 4:
		tw.tween_property(p, "position:x", x + (10 if i % 2 == 0 else -10), 0.05)
	tw.tween_property(p, "position:x", x, 0.05)


# ---------- dood kart ----------

func _build_bottom(nx: Dictionary) -> void:
	var m := UI.margin(24, 0, 24, 28)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var v := UI.vbox(12)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var sp := UI.spacer()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)

	# temdeglel tovch (olson oldvor / niit)
	var row := UI.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var found: int = GameState.artifacts.get(subject, []).size()
	var jb := UI.glass_button("Тэмдэглэл · олдвор %d/%d" % [found, ContentLoader.artifacts(subject).size()], 24)
	jb.custom_minimum_size = Vector2(0, 76)
	jb.pressed.connect(func(): main.show_screen("journal", {"subject": subject, "back": "map"}))
	row.add_child(jb)
	v.add_child(row)

	var card := UI.glass(32)
	v.add_child(card)
	var h := UI.hbox(18)
	card.add_child(h)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if nx.is_empty():
		t.add_child(UI.label("Бэлэн дасгалууд дууслаа", 24, UI.ON_GLASS_SUB, 800))
		t.add_child(UI.label("Шинэ бүс удахгүй нэмэгдэнэ", 28, Color.WHITE, 900))
		return
	var c: int = nx["c"]
	var ch := ContentLoader.chapter(subject, c)
	var room := ContentLoader.get_room(subject, c, nx["r"])
	var where := "гадаа" if ContentLoader.outdoor_room(subject, c) == nx["r"] else "станцад"
	t.add_child(UI.label("Дараагийнх · %s · %s" % [ch.get("zone", {}).get("name", ""), where], 22, UI.ON_GLASS_SUB, 800))
	t.add_child(UI.label("%s · %s" % [ch.get("name", ""), room.get("title", "")], 28, Color.WHITE, 900))
	var go := UI.primary("Очих")
	go.custom_minimum_size.x = 180
	go.pressed.connect(func(): open_zone(c))
	h.add_child(go)
