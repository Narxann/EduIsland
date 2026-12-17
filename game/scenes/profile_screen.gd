extends Control
## "Hen togloj baina?" - neg utsiig ah duu, angiinhan huvaaj ashigladag tul profile songono.
## Jinhene ner, utas asuuhgui: zuvhun togloomiin ner + bagshaas avsan angiin kod.

var main: Node
var args := {}

var _form: VBoxContainer
var _name: LineEdit
var _code: LineEdit
var _pin: LineEdit
var _pin_box: VBoxContainer   # songoson profile-iin nuuts kod asuuh
var _pin_in: LineEdit
var _pin_for := ""


func _ready() -> void:
	main.set_top("EduIsland", "Хэн тоглож байна?",
		(func(): main.show_screen("world")) if GameState.has_profile() else Callable())

	# nuuts kodyn talbar nemegdsenii daraa "Эхлэх" tovch 720 undurt bagtahgui bolson ->
	# buh kartyg ScrollContainer dotor hiine (jijig/hevtee utsand doosh guilgej bolno)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true   # talbar songohod (garyn tovchloor) haragdah bairlaliin ruu guilgene
	add_child(sc)
	var m := UI.margin(24, 8, 24, 24)
	m.set_anchors_preset(Control.PRESET_TOP_LEFT)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(m)
	var col := UI.vbox(20)
	m.add_child(col)

	var c := UI.card()
	col.add_child(c)
	var v := UI.vbox(18)
	c.add_child(v)
	v.add_child(_center(UI.label("Хэн тоглож байна?", 44, UI.INK, 900)))
	v.add_child(_center(UI.label("Нэрээ сонго. Хүн бүрийн явц тусдаа хадгалагдана.", 26, UI.QUIET, 700)))
	if GameState.has_profile():
		# deed tal-iin butsah tovch haragdahgvi bsan tul kart dotor ch bas tavina
		v.add_child(_center(UI.label("Одоо тоглож буй: %s" % GameState.profile().get("nickname", ""), 24, UI.INK, 800)))
		var back := UI.ghost("← Буцах", 24)
		back.pressed.connect(func(): main.show_screen("world"))
		v.add_child(back)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	v.add_child(grid)
	for p in GameState.profiles:
		var b := _avatar_button(p["nickname"], Color(p["color"]))
		if GameState.has_pin(p["id"]):
			b.text = "🔒 " + b.text
		b.pressed.connect(func(): _choose(p))
		grid.add_child(b)
	var nb := _avatar_button("Шинэ сурагч", Color("#8a9098"), true)
	nb.pressed.connect(func(): _form.visible = true; _name.grab_focus())
	grid.add_child(nb)

	_form = UI.vbox(14)
	_form.visible = GameState.profiles.is_empty()
	v.add_child(_form)
	_form.add_child(UI.label("Тоглоомын нэр (жинхэнэ нэрээ бичих шаардлагагүй)", 24, UI.QUIET, 700))
	_name = _make_input("жишээ нь: Од")
	_form.add_child(_name)
	_form.add_child(UI.label("Ангийн код (багшаасаа авна, дараа нь оруулж болно)", 24, UI.QUIET, 700))
	_code = _make_input("жишээ нь: 8А-4821")
	_form.add_child(_code)
	_form.add_child(UI.label("Нууц код, 4 тоо (заавал биш - утсаа хуваалцдаг бол тавиарай)", 24, UI.QUIET, 700))
	_pin = _make_input("жишээ нь: 4821")
	_pin.secret = true
	_pin.max_length = 4
	_form.add_child(_pin)
	var go := UI.primary("Эхлэх")
	go.pressed.connect(_on_create)
	_form.add_child(go)

	# nuuts kod asuuh heseg
	_pin_box = UI.vbox(12)
	_pin_box.visible = false
	v.add_child(_pin_box)
	_pin_in = _make_input("4 оронтой нууц код")
	_pin_in.secret = true
	_pin_in.max_length = 4
	_pin_in.text_submitted.connect(func(_t): _check_pin())
	_pin_box.add_child(_pin_in)
	var ok := UI.primary("Нэвтрэх")
	ok.pressed.connect(_check_pin)
	_pin_box.add_child(ok)


func _choose(p: Dictionary) -> void:
	if p["id"] == GameState.current_id or not GameState.has_pin(p["id"]):
		_enter(p["id"])
		return
	_pin_for = p["id"]
	_form.visible = false
	_pin_box.visible = true
	_pin_in.text = ""
	_pin_in.placeholder_text = "%s-ийн нууц код" % p["nickname"]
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


func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _avatar_button(text: String, color: Color, dashed := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 150)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.text = "\n\n\n" + text
	b.add_theme_font_override("font", UI.font(900))
	b.add_theme_font_size_override("font_size", 20)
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
	av.custom_minimum_size = Vector2(64, 64)
	av.size = Vector2(64, 64)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.set_anchors_preset(Control.PRESET_CENTER_TOP)
	av.position = Vector2(-32, 18)
	b.add_child(av)
	var ini := UI.label("+" if dashed else text.left(1).to_upper(), 40, UI.QUIET if dashed else UIStyle.IVORY, 900, false)
	ini.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ini.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ini.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	av.add_child(ini)
	return b


func _make_input(ph: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.custom_minimum_size = Vector2(0, UI.MIN_TOUCH)
	e.add_theme_font_size_override("font_size", 20)
	return e


func _on_create() -> void:
	var nick := _name.text.strip_edges()
	if nick.length() < 2:
		main.toast("Нэрээ 2-оос дээш үсгээр бичээрэй.")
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
