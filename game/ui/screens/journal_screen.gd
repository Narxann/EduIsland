extends Control
## Daalgavryn temdeglel (Lessons, UI v2): neegdsen nom. Zuun huudas = bvleg/daalgavar, baruun = songoson.
## Ogogdol: ContentLoader + GameState-ees unshina. Oroo neeh: main.show_screen("room", ...) (huuchin zam).

const S := preload("res://ui/theme/ui_style.gd")

var main: Node
var args := {}
var subject := "physics"
var sel := {}          # {"c", "r"}
var _left: VBoxContainer
var _right: VBoxContainer
var _tabs: HBoxContainer


func _ready() -> void:
	subject = str(args.get("subject", GameState.last_subject))
	if not subject in ["physics", "math"]:
		subject = "physics"
	if main:
		main.set_top("Даалгаврын тэмдэглэл", "Адал явдлын тэмдэглэл · " + S.KNOW[subject]["name"], func(): main.show_screen("world3d"))
	var v := UIB.vbox(12)
	add_child(UIB.full(v))
	_tabs = UIB.hbox(4)
	v.add_child(_tabs)
	var book := UIB.hbox(0)
	book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(book)
	var lp := PanelContainer.new()
	var lsb := S.paper(S.R_S)
	lsb.corner_radius_top_right = 0
	lsb.corner_radius_bottom_right = 0
	lp.add_theme_stylebox_override("panel", lsb)
	lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book.add_child(lp)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lp.add_child(sc)
	_left = UIB.vbox(8)
	_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_left)
	var spine := ColorRect.new()
	spine.color = Color("#b9ab86")
	spine.custom_minimum_size = Vector2(3, 0)
	book.add_child(spine)
	var rp := PanelContainer.new()
	var rsb := S.paper(S.R_S)
	rsb.corner_radius_top_left = 0
	rsb.corner_radius_bottom_left = 0
	rsb.bg_color = Color("#EEE9DE")
	rp.add_theme_stylebox_override("panel", rsb)
	rp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book.add_child(rp)
	_right = UIB.vbox(10)
	rp.add_child(_right)
	sel = GameState.next_room(subject)
	if sel.is_empty():
		sel = {"c": 1, "r": 1}
	_rebuild()


func _rebuild() -> void:
	for ch in _tabs.get_children():
		ch.queue_free()
	for s in ["physics", "math"]:
		var b := Button.new()
		b.name = "Tab_" + s
		b.text = S.KNOW[s]["name"]
		b.theme_type_variation = "TabActive" if s == subject else "Tab"
		b.icon = load("res://assets/ui/icons/%s.svg" % S.KNOW[s]["icon"])
		b.add_theme_constant_override("icon_max_width", 22)
		b.add_theme_color_override("icon_normal_color", S.KNOW[s]["col"] if s == subject else S.IVORY_DIM)
		b.pressed.connect(func():
			subject = s
			GameState.last_subject = s
			sel = GameState.next_room(s)
			if sel.is_empty():
				sel = {"c": 1, "r": 1}
			if main:
				main.set_top("Даалгаврын тэмдэглэл", "Адал явдлын тэмдэглэл · " + S.KNOW[s]["name"], func(): main.show_screen("world3d"))
			_rebuild())
		_tabs.add_child(b)
	_build_left()
	_build_right()


const ROMAN := ["I", "II", "III", "IV", "V", "VI"]


func _build_left() -> void:
	for ch in _left.get_children():
		ch.queue_free()
	var chs: Array = ContentLoader.chapters(subject)
	for ci in chs.size():
		var c := ci + 1
		var chd: Dictionary = chs[ci]
		var open := GameState.chapter_unlocked(subject, c)
		var hh := UIB.hbox(10)
		var hl := UIB.label("%s. %s" % [ROMAN[ci % ROMAN.size()], chd.get("name", "")], "InkH2")
		if not open:
			hl.add_theme_color_override("font_color", Color(S.INK, 0.4))
		hh.add_child(hl)
		hh.add_child(UIB.spacer())
		var done_n := GameState.chapter_done_rooms(subject, c)
		var total := ContentLoader.room_count(subject, c)
		hh.add_child(UIB.label("%d / %d · %s" % [done_n, total, chd.get("semester", "")], "InkCaption"))
		_left.add_child(hh)
		_left.add_child(UIB.rule(Color(S.GOLD, 0.55)))
		if not open:
			var lk := UIB.hbox(8)
			lk.add_child(UIB.icon("lucide/lock", 16, Color(S.INK, 0.45)))
			lk.add_child(UIB.label("Өмнөх бүлгийг дуусгавал нээгдэнэ", "InkCaption"))
			_left.add_child(lk)
			continue
		for r in range(1, total + 1):
			_left.add_child(_room_row(c, r))


func _room_row(c: int, r: int) -> Control:
	var rm := ContentLoader.get_room(subject, c, r)
	var st := GameState.room_state(subject, c, r)
	var unlocked := GameState.room_unlocked(subject, c, r)
	var is_sel: bool = sel.get("c", 0) == c and sel.get("r", 0) == r
	var b := Button.new()
	b.name = "Room_%d_%d" % [c, r]
	b.custom_minimum_size.y = 48
	var bg := Color(S.GOLD, 0.2) if is_sel else Color(0, 0, 0, 0)
	var nb := S.flat(bg, 6, Color(S.GOLD, 0.75) if is_sel else Color(0, 0, 0, 0), 1, 8)
	b.add_theme_stylebox_override("normal", nb)
	b.add_theme_stylebox_override("hover", S.flat(Color(S.GOLD, 0.12), 6, Color(S.GOLD, 0.4), 1, 8))
	b.add_theme_stylebox_override("pressed", nb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var h := UIB.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	b.add_child(h)
	var ic := "gi/checked-shield" if st["done"] else ("gi/quill-ink" if unlocked else "lucide/lock")
	var icol: Color = S.TEAL if st["done"] else (Color("#8A6A22") if unlocked else Color(S.INK, 0.35))
	var i := UIB.icon(ic, 22, icol)
	i.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(i)
	var t := UIB.label("%d.%d  %s" % [c, r, rm.get("title", "Өрөө %d" % r)], "InkBody")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not unlocked:
		t.add_theme_color_override("font_color", Color(S.INK, 0.4))
	h.add_child(t)
	if rm.has("world3d_station"):
		var s3 := UIB.icon("gi/compass", 18, Color(S.INK, 0.5))
		s3.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(s3)
	if st["done"]:
		var dl := UIB.label("Дууссан", "InkCaption")
		dl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(dl)
	b.pressed.connect(func():
		sel = {"c": c, "r": r}
		_build_left()
		_build_right())
	return b


func _build_right() -> void:
	for ch in _right.get_children():
		ch.queue_free()
	var c: int = sel.get("c", 1)
	var r: int = sel.get("r", 1)
	var rm := ContentLoader.get_room(subject, c, r)
	var chd: Dictionary = ContentLoader.chapters(subject)[c - 1] if ContentLoader.chapters(subject).size() >= c else {}
	var unlocked := GameState.room_unlocked(subject, c, r)
	var st := GameState.room_state(subject, c, r)
	_right.add_child(UIB.label("ДААЛГАВАР %d.%d · %s" % [c, r, str(chd.get("name", "")).to_upper()], "InkOverline"))
	_right.add_child(UIB.label(rm.get("title", ""), "InkH2"))
	# tolov + torol: huuhed yu hvleej baigaag shuud medne
	var meta := UIB.hbox(8)
	var kind := "3D станц" if rm.has("world3d_station") else ("Лабораторийн дасгал" if str(rm.get("game", "")) != "" else "Асуулт хариулт")
	meta.add_child(_tag("gi/compass" if rm.has("world3d_station") else "gi/quill-ink", kind))
	if st["done"]:
		meta.add_child(_tag("lucide/check", "Дууссан · %d од" % int(st.get("stars", 0))))
	elif not unlocked:
		meta.add_child(_tag("lucide/lock", "Өмнөхөө дуусга"))
	else:
		meta.add_child(_tag("gi/quill-ink", "Одоо хийх"))
	_right.add_child(meta)
	var sec := str(rm.get("textbook_section", ""))
	if sec != "" and not sec.begins_with("TODO"):
		_right.add_child(UIB.label(sec, "InkCaption", true))
	var gd: Dictionary = rm.get("game_data", {})
	var task := str(gd.get("task", gd.get("intro", "")))
	if task != "":
		_right.add_child(UIB.label(task, "InkBody", true))
	_right.add_child(UIB.rule(Color(S.GOLD, 0.55)))
	# zorilgo: game_data.steps-iin "goal" (baival), ugvi bol yeronhii
	_right.add_child(UIB.label("ЗОРИЛГО", "InkOverline"))
	var goals: Array = []
	for s in gd.get("steps", []):
		if typeof(s) == TYPE_DICTIONARY and s.has("goal"):
			goals.append(str(s["goal"]))
	if goals.is_empty():
		goals = ["Асуултуудад хариулж, тайлбарыг унш", "Алдаа гаргавал зөвлөмж ашигла"]
	for gi in mini(goals.size(), 4):
		var oh := UIB.hbox(10)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", S.flat(S.TEAL if st["done"] else Color(0, 0, 0, 0), 4, Color(S.INK, 0.45), 1, 2))
		box.custom_minimum_size = Vector2(22, 22)
		box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if st["done"]:
			box.add_child(UIB.icon("lucide/check", 16, S.IVORY))
		oh.add_child(box)
		var gl := UIB.label(goals[gi], "InkBody", true)
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		oh.add_child(gl)
		_right.add_child(oh)
	_right.add_child(UIB.rule(Color(S.GOLD, 0.55)))
	_right.add_child(UIB.label("ШАГНАЛ", "InkOverline"))
	var rw := UIB.hbox(10)
	rw.add_child(_reward(S.KNOW[subject]["icon"], "+1 %s мэдлэг" % S.KNOW[subject]["name"], S.EMERALD if subject == "physics" else S.VIOLET))
	rw.add_child(_reward("gi/two-coins", "+%d Game Points" % GameState.COIN_PER_ROOM, S.GOLD))
	_right.add_child(rw)
	_right.add_child(UIB.spacer())
	var bs := UIB.hbox(10)
	# review: umnu "3D станц руу очих" ba "Эхлэх" hoyr tovch bsan, hoyulaa ijil gazar ochdog.
	# huuhed alin ni toologdohiig medehgui bsan tul NEG undsen tovch uldeev.
	var is3d := rm.has("world3d_station")
	var label := "Дахин хийх" if st["done"] else ("Эхлэх" if unlocked else "Түгжээтэй")
	if is3d and unlocked and not st["done"]:
		label = "Эхлэх · 3D станц руу очих"
	var start := UIB.button(label, "Primary", ("gi/compass" if is3d else "lucide/chevron-right") if unlocked else "lucide/lock")
	start.name = "Start"
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	start.disabled = not unlocked
	start.pressed.connect(func():
		GameState.last_subject = subject
		if is3d:
			main.show_screen("world3d", {"goto": rm["world3d_station"]})
		else:
			main.show_screen("room", {"subject": subject, "c": c, "r": r}))
	bs.add_child(start)
	_right.add_child(bs)


func _tag(ic: String, text: String) -> Control:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", S.flat(Color(S.INK, 0.06), S.R_PILL, Color(S.INK, 0.18), 1, 4))
	(k.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_left = 10
	(k.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_right = 12
	var kh := UIB.hbox(6)
	kh.add_child(UIB.icon(ic, 16, Color(S.INK, 0.7)))
	kh.add_child(UIB.label(text, "InkCaption"))
	k.add_child(kh)
	return k


func _reward(ic: String, text: String, col: Color) -> Control:
	var k := PanelContainer.new()
	k.add_theme_stylebox_override("panel", S.flat(Color(col, 0.16), S.R_PILL, Color(col, 0.7), 1, 6))
	var kh := UIB.hbox(6)
	kh.add_child(UIB.icon(ic, 20, col.darkened(0.25)))
	kh.add_child(UIB.label(text, "InkBody"))
	k.add_child(kh)
	return k
