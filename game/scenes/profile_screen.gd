extends Control
## "Hen togloj baina?" - neg utsiig ah duu, angiinhan huvaaj ashigladag tul profile songono.
## Jinhene ner, utas asuuhgui: zuvhun togloomiin ner + bagshaas avsan angiin kod.
##
## 2026-12-20: hevtee utsand doosh guilgehgvi bolgoson -> 2 bagana.
##   zuun: profile-uud (olon bol zuvhun ene heseg guilne)
##   baruun: shine suragchiin form esvel nuuts kod
## Garyn tovchloor (keyboard) talbar daragdahaas sergiilj, songoson talbaryg garyn deer gargana.

var main: Node
var args := {}

var _root: Control           # garyn tovch garahad buheld ni deesh ergvvlne
var _lift := 0.0
var _hint: VBoxContainer     # baruun tal: yu ch songoogvi bol zaavar
var _form: VBoxContainer
var _name: LineEdit
var _code: LineEdit
var _pin: LineEdit
var _pin_box: VBoxContainer   # songoson profile-iin nuuts kod asuuh
var _pin_title: Label
var _pin_in: LineEdit
var _pin_for := ""


func _ready() -> void:
	main.set_top("EduIsland", "Хэн тоглож байна?",
		(func(): main.show_screen("world")) if GameState.has_profile() else Callable())

	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var m := UI.margin(0, 6, 0, 16)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(m)
	var row := UI.hbox(20)
	m.add_child(row)

	# ---------- zuun bagana: hen togloj baina ----------
	var left := UI.card()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.0
	row.add_child(left)
	var lv := UI.vbox(12)
	left.add_child(lv)
	lv.add_child(UI.label("Хэн тоглож байна?", 40, UI.INK, 900))
	lv.add_child(UI.label("Нэрээ сонго. Хүн бүрийн явц тусдаа хадгалагдана.", 22, UI.QUIET, 700))
	if GameState.has_profile():
		var cur := UI.hbox(10)
		cur.add_child(UI.label("Одоо: %s" % GameState.profile().get("nickname", ""), 22, UI.INK, 800))
		var back := UI.ghost("← Буцах", 22)
		back.custom_minimum_size = Vector2(150, 56)
		back.pressed.connect(func(): main.show_screen("world"))
		cur.add_child(back)
		lv.add_child(cur)

	# profile olon bol zuvhun ene heseg guilne (burtgel hiihed guilgeh shaardlagagvi)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	sc.add_child(grid)
	for p in GameState.profiles:
		var b := _avatar_button(p["nickname"], Color(p["color"]))
		if GameState.has_pin(p["id"]):
			# nuuts kodtoi profile: baruun deed buland tsooj (emoji font-d baihgvi)
			var lk := UIB.icon("lucide/lock", 20, UI.QUIET)
			lk.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			lk.position = Vector2(-30, 10)
			b.add_child(lk)
		b.pressed.connect(func(): _choose(p))
		grid.add_child(b)
	var nb := _avatar_button("Шинэ сурагч", Color("#8a9098"), true)
	nb.name = "NewStudent"
	nb.pressed.connect(_show_form)
	grid.add_child(nb)

	# ---------- baruun bagana: form / nuuts kod ----------
	var right := UI.card()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.1
	row.add_child(right)
	var rv := UI.vbox(10)
	right.add_child(rv)

	_hint = UI.vbox(12)
	_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hint.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_child(_hint)
	_hint.add_child(_center(UI.label("👈", 60, UI.INK, 800)))
	_hint.add_child(_center(UI.label("Зүүн талаас нэрээ сонго.", 30, UI.INK, 900)))
	_hint.add_child(_center(UI.label("Анх удаа тоглож байвал «Шинэ сурагч» дээр дар.", 22, UI.QUIET, 700)))

	_form = UI.vbox(8)
	_form.name = "Form"
	rv.add_child(_form)
	_form.add_child(UI.label("Шинэ сурагч", 34, UI.INK, 900))
	_form.add_child(UI.label("Тоглоомын нэр (жинхэнэ нэр биш)", 20, UI.QUIET, 700))
	_name = _make_input("жишээ нь: Од")
	_name.name = "Nickname"
	_name.max_length = 20
	_form.add_child(_name)
	_form.add_child(UI.label("Ангийн код (багшаасаа ав, дараа ч оруулж болно)", 20, UI.QUIET, 700))
	_code = _make_input("жишээ нь: 8А-4821")
	_code.name = "ClassCode"
	_form.add_child(_code)
	_form.add_child(UI.label("Нууц код, 4 тоо (заавал биш · утсаа хуваалцдаг бол)", 20, UI.QUIET, 700))
	_pin = _make_input("жишээ нь: 4821", true)
	_pin.name = "Pin"
	_form.add_child(_pin)
	var go := UI.primary("Эхлэх")
	go.name = "Start"
	go.pressed.connect(_on_create)
	_form.add_child(go)
	# Enter daraad daraagiin talbar ruu
	_name.text_submitted.connect(func(_t): _code.grab_focus())
	_code.text_submitted.connect(func(_t): _pin.grab_focus())
	_pin.text_submitted.connect(func(_t): _on_create())

	# nuuts kod asuuh heseg
	_pin_box = UI.vbox(12)
	_pin_box.name = "PinBox"
	rv.add_child(_pin_box)
	_pin_title = UI.label("", 34, UI.INK, 900)
	_pin_box.add_child(_pin_title)
	_pin_box.add_child(UI.label("4 оронтой нууц кодоо оруул.", 22, UI.QUIET, 700))
	_pin_in = _make_input("••••", true)
	_pin_in.text_submitted.connect(func(_t): _check_pin())
	_pin_box.add_child(_pin_in)
	var ok := UI.primary("Нэвтрэх")
	ok.pressed.connect(_check_pin)
	_pin_box.add_child(ok)

	_set_right("form" if GameState.profiles.is_empty() else "hint")


## baruun bagana: "hint" / "form" / "pin"
func _set_right(which: String) -> void:
	_hint.visible = which == "hint"
	_form.visible = which == "form"
	_pin_box.visible = which == "pin"


func _show_form() -> void:
	_set_right("form")
	_name.grab_focus()


func _choose(p: Dictionary) -> void:
	if p["id"] == GameState.current_id or not GameState.has_pin(p["id"]):
		_enter(p["id"])
		return
	_pin_for = p["id"]
	_set_right("pin")
	_pin_title.text = "Сайн уу, %s!" % p["nickname"]
	_pin_in.text = ""
	_pin_in.grab_focus()


func _check_pin() -> void:
	if GameState.check_pin(_pin_for, _pin_in.text.strip_edges()):
		_enter(_pin_for)
	else:
		_pin_in.text = ""
		main.toast("Код таарсангүй. Өөрийнхөө профайлыг сонгоорой.")


func _enter(id: String) -> void:
	GameState.switch_profile(id)
	main.toast("Сайн уу, %s!" % GameState.profile().get("nickname", ""))
	main.show_screen("world")


## Garyn tovch (Android) garahad songoson talbar daragdahgvi baihaar delgetsiig deesh ergvvlne.
## Guilgeh bish: zuvhun keyboard-iin undruur l deesh, haahad butsaad bairandaa.
func _process(delta: float) -> void:
	var kb := DisplayServer.virtual_keyboard_get_height()
	var want := 0.0
	var f := get_viewport().gui_get_focus_owner()
	if kb > 0 and f is LineEdit and _root.is_ancestor_of(f):
		# keyboard-iin undur pixel-eer irne -> canvas-iin negj ruu horvuulne
		var win_h := float(DisplayServer.window_get_size().y)
		var view_h := get_viewport_rect().size.y
		var kb_c := float(kb) * view_h / maxf(win_h, 1.0)
		var bottom := f.get_global_rect().end.y + _lift + 16.0   # ergvvleegvi uyeiin bairlal
		want = maxf(0.0, bottom - (view_h - kb_c))
	_lift = lerpf(_lift, want, minf(1.0, delta * 14.0))
	if absf(_lift - want) < 0.5:
		_lift = want
	_root.position.y = -_lift


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _avatar_button(text: String, color: Color, dashed := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 116)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text = "\n\n" + text
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_override("font", UI.font(900))
	b.add_theme_font_size_override("font_size", 18)
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(st, UI.QUIET if dashed else UI.INK)
	UI.set_ghost_style(b, Color("#F3EFE6"), UI.LINE)
	# avatar dugui (daraa ni zurgaar solino)
	var av := Panel.new()
	# v2: profile ongo = design system-iin teal/violet/emerald (A-iin ongo bish)
	var pal := [UIStyle.TEAL, UIStyle.VIOLET, UIStyle.EMERALD, Color("#8A6A22"), UIStyle.NAVY]
	var col: Color = pal[abs(hash(text)) % pal.size()]
	var sb := UI.box_style(col, 60, Color(UIStyle.GOLD, 0.7), 2)
	sb.set_corner_radius_all(999)
	if dashed:
		sb.bg_color = Color(0, 0, 0, 0)
		sb.border_color = UI.LINE
	av.add_theme_stylebox_override("panel", sb)
	av.custom_minimum_size = Vector2(52, 52)
	av.size = Vector2(52, 52)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.set_anchors_preset(Control.PRESET_CENTER_TOP)
	av.position = Vector2(-26, 12)
	b.add_child(av)
	var ini := UI.label("+" if dashed else text.left(1).to_upper(), 34, UI.QUIET if dashed else UIStyle.IVORY, 900, false)
	ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	av.add_child(ini)
	return b


func _make_input(ph: String, pin := false) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.custom_minimum_size = Vector2(0, 60)
	e.add_theme_font_size_override("font_size", 20)
	if pin:
		e.secret = true
		e.max_length = 4
		# utsan deer too-nii keyboard gargana
		e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	return e


func _on_create() -> void:
	var nick := _name.text.strip_edges()
	if nick.length() < 2:
		main.toast("Нэрээ 2-оос дээш үсгээр бичээрэй.")
		_name.grab_focus()
		return
	var pin := _pin.text.strip_edges()
	if pin != "" and (pin.length() != 4 or not pin.is_valid_int()):
		main.toast("Нууц код 4 тоо байна (эсвэл хоосон орхи).")
		return
	var id := GameState.add_profile(nick.left(20), _code.text.strip_edges().to_upper())
	if pin != "":
		GameState.set_pin(id, pin)
	main.toast("Сайн уу, %s! Арлаа сэргээж эхэлье." % nick)
	main.show_screen("world")
