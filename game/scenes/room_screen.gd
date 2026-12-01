extends Control
## Uruu (level) togloh delgets. Prototype-iin durem:
##  - 3 udaa aldsanii daraa "Zuvlumj" tovch shar ungutei gereltene (ugui bol "ehleed uuruu oroldood uz")
##  - "Bagshaas asuuh" ni urgelj baina -> bagshid medegdel (offline bol queue)
##  - Algasah, avtomataar davah BAIHGUI. Aldaa ni shiitgel bish: zuuluun ug, buruu songoltiig l haana.
##  - Duusahad: coin ba medlegiig TUSDAA haruulna, araliin neg heseg sergene.

var main: Node
var args := {}

const HINT_AFTER := 3
const CHEER := ["Дахиад нэг оролдоод үз.", "Бараг л болчихлоо!", "Алдах бол сурахын нэг хэсэг.", "Тайван бодоод үзээрэй."]

var subject := ""
var c := 1
var r := 1
var data := {}
var qi := 0
var wrong := 0
var hints_used := 0
var room_wrong := 0
var room_knowledge := 0
var help_sent := false
var q_start := 0.0
var order_pick: Array = []

var _col: VBoxContainer
var _opts: Container
var _feedback: Label
var _hint_btn: Button
var _help_btn: Button


func _ready() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	r = args.get("r", 1)
	data = ContentLoader.get_room(subject, c, r)
	var ch := ContentLoader.chapter(subject, c)
	main.set_top(ch.get("name", ""), "Өрөө %d · %s" % [r, data.get("title", "")],
		func(): main.show_screen("island", {"subject": subject}))

	var m := UI.margin(24, 8, 24, 24)
	add_child(m)
	_col = UI.vbox(18)
	m.add_child(_col)
	if data.get("questions", []).is_empty():
		_col.add_child(UI.label("Энэ өрөөний асуулт олдсонгүй.", 30))
		return
	_show_question()


func _q() -> Dictionary:
	return data["questions"][qi]


func _clear() -> void:
	for ch in _col.get_children():
		ch.queue_free()


func _show_question() -> void:
	_clear()
	wrong = 0
	hints_used = 0
	help_sent = false
	order_pick = []
	q_start = Time.get_ticks_msec() / 1000.0
	var q := _q()
	var total: int = data["questions"].size()

	# yavtsiin dugui (prototype-iin .dots)
	var dots := UI.hbox(10)
	for i in total:
		dots.add_child(UI.dot("✓" if i < qi else str(i + 1), "done" if i < qi else ("cur" if i == qi else "lock")))
	_col.add_child(dots)

	# daalgavar (tsenher kart)
	var task := UI.card(UI.KNOW_BG, 32)
	task.add_child(UI.label(q["text"], 34, UI.INK, 800))
	_col.add_child(task)

	_col.add_child(UI.spacer())

	# hariultiin heseg + zuvlumj/bagsh (prototype-iin .tray)
	var tray := UI.card()
	var tv := UI.vbox(16)
	tray.add_child(tv)
	_feedback = UI.label("", 28, UI.QUIET, 800)
	_feedback.visible = false
	tv.add_child(_feedback)
	match q["type"]:
		"mcq":
			_build_mcq(q, tv)
		"number":
			_build_number(q, tv)
		"order":
			_build_order(q, tv)

	var row := UI.hbox(14)
	_hint_btn = UI.ghost("Зөвлөмж", 28)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(_on_hint)
	_help_btn = UI.ghost("Багшаас асуух", 28)
	_help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_help_btn.pressed.connect(_on_help)
	row.add_child(_hint_btn)
	row.add_child(_help_btn)
	tv.add_child(row)
	_col.add_child(tray)
	_update_hint_glow()


# ---------- asuultiin turluud ----------

func _build_mcq(q: Dictionary, parent: Control) -> void:
	var grid := GridContainer.new()
	var n: int = q["choices"].size()
	grid.columns = 2 if n == 4 or n == 2 else min(n, 3)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	parent.add_child(grid)
	_opts = grid
	for i in n:
		var b := UI.ghost(str(q["choices"][i]), 34)
		b.add_theme_font_override("font", UI.font(900))
		b.custom_minimum_size.y = 112
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _check(i == int(q["answer"]), b))
		grid.add_child(b)


func _build_number(q: Dictionary, parent: Control) -> void:
	var h := UI.hbox(14)
	parent.add_child(h)
	_opts = h
	var e := LineEdit.new()
	e.placeholder_text = "Хариугаа бичээрэй"
	e.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	e.custom_minimum_size = Vector2(0, 104)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 36)
	h.add_child(e)
	var b := UI.primary("Шалгах")
	b.custom_minimum_size.x = 200
	b.pressed.connect(func():
		var txt := e.text.strip_edges().replace(",", ".").replace(" ", "")
		if not txt.is_valid_float():
			main.toast("Тоогоор бичээрэй.")
			return
		var tol := float(q.get("tolerance", 0))
		_check(absf(txt.to_float() - float(q["answer"])) <= tol + 0.000001, null))
	h.add_child(b)


func _build_order(q: Dictionary, parent: Control) -> void:
	var picked := UI.label("Дарааллаар нь дарна уу.", 26, UI.QUIET, 800)
	parent.add_child(picked)
	var v := UI.vbox(12)
	parent.add_child(v)
	_opts = v
	var btns := []
	for i in q["items"].size():
		var b := UI.ghost(str(q["items"][i]), 30)
		btns.append(b)
		b.pressed.connect(func():
			order_pick.append(i)
			b.disabled = true
			picked.text = " → ".join(order_pick.map(func(k): return str(q["items"][k])))
			if order_pick.size() == q["items"].size():
				var ok: bool = order_pick == Array(q["answer"])
				_check(ok, null)
				if not ok:
					order_pick = []
					picked.text = "Дахиад дарааллаар нь дарна уу."
					for x in btns:
						x.disabled = false)
		v.add_child(b)


# ---------- shalgah ----------

func _check(ok: bool, btn: Button) -> void:
	if ok:
		_on_correct()
		return
	wrong += 1
	room_wrong += 1
	if btn:
		# prototype-iin .opts button.no: shar hureetei, dahin darahgui
		UI.set_ghost_style(btn, Color("#fff8e6"), Color("#f0c36b"))
		btn.add_theme_stylebox_override("disabled", UI.box_style(Color("#fff8e6"), 28, Color("#f0c36b"), 4))
		btn.disabled = true
	_feedback.visible = true
	_feedback.add_theme_color_override("font_color", Color("#8a5a00"))
	_feedback.text = CHEER[(wrong - 1) % CHEER.size()]
	if wrong == HINT_AFTER:
		main.toast("Зөвлөмж нээгдлээ. Доорх шар товчийг дар.")
	_update_hint_glow()


func _update_hint_glow() -> void:
	if wrong >= HINT_AFTER and hints_used < _q().get("hints", []).size():
		UI.set_ghost_style(_hint_btn, UI.GOLD_BG, UI.GOLD)
		_hint_btn.add_theme_color_override("font_color", Color("#5c4300"))
	else:
		UI.set_ghost_style(_hint_btn, Color.WHITE, UI.LINE)


func _on_hint() -> void:
	var hints: Array = _q().get("hints", [])
	if wrong < HINT_AFTER:
		main.toast("Эхлээд өөрөө хэдэн удаа оролдоод үз. Дараа нь зөвлөмж нээгдэнэ.")
		return
	if hints.is_empty():
		main.toast("Энэ асуултад зөвлөмж алга. Багшаасаа асуугаарай.")
		return
	var i: int = min(hints_used, hints.size() - 1)
	hints_used = min(hints_used + 1, hints.size())
	main.toast(str(hints[i]), 4.5)
	_update_hint_glow()


func _on_help() -> void:
	if help_sent:
		main.toast("Багшид чинь аль хэдийн мэдэгдсэн.")
		return
	help_sent = true
	SyncManager.log_help_request(subject, c, r, _q()["qid"])
	main.toast("Багшид чинь мэдэгдэл очно. Интернэт орж ирэхэд илгээгдэнэ.", 3.2)


func _on_correct() -> void:
	var q := _q()
	var sec := Time.get_ticks_msec() / 1000.0 - q_start
	SyncManager.log_attempt(q, subject, c, r, data.get("textbook_section", ""), wrong, hints_used, sec)
	var res := GameState.add_question_result(wrong == 0, hints_used > 0)
	room_knowledge += res["knowledge"]
	for b in _opts.find_children("*", "BaseButton", true, false):
		b.disabled = true
	_feedback.visible = true
	_feedback.add_theme_color_override("font_color", UI.GREEN)
	_feedback.text = "Зөв! " + str(q.get("explanation", ""))
	var nxt := UI.primary("Дараах" if qi + 1 < data["questions"].size() else "Өрөөг дуусгах")
	nxt.pressed.connect(_next)
	_feedback.get_parent().add_child(nxt)
	_feedback.get_parent().move_child(nxt, 1)


func _next() -> void:
	qi += 1
	if qi < data["questions"].size():
		_show_question()
	else:
		_finish()


func _finish() -> void:
	var stars := 3 if room_wrong <= 1 else (2 if room_wrong <= 4 else 1)
	GameState.complete_room(subject, c, r, stars)
	_clear()
	_col.add_child(UI.spacer())
	var p := UI.card()
	var v := UI.vbox(18)
	p.add_child(v)
	var t := UI.label("Өрөө %d дууслаа!" % r, 48, UI.INK, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := UI.label("★".repeat(stars) + "☆".repeat(3 - stars), 56, UI.GOLD, 900)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)

	# coin ba medleg TUSDAA (prototype-iin .gains)
	var g := UI.hbox(14)
	g.add_child(_gain(UI.GOLD_BG, "+%d coin" % _coins_this_room(), "Дэлгүүрт хувцас, чимэглэл авна", Color("#5c4300")))
	g.add_child(_gain(UI.KNOW_BG, "+%d мэдлэг" % room_knowledge, "Ойлголт чинь бэхжлээ", UI.BLUE2))
	v.add_child(g)

	var rest := UI.label("Арал дээр нэг хэсэг сэргэлээ", 28, UI.GREEN, 800)
	rest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rest)
	var b := UI.primary("Арал руу буцах")
	b.pressed.connect(func(): main.show_screen("island", {"subject": subject}))
	v.add_child(b)
	_col.add_child(p)
	_col.add_child(UI.spacer())


var _coin_start := -1


func _coins_this_room() -> int:
	return GameState.coins - _coin_start if _coin_start >= 0 else 0


func _enter_tree() -> void:
	_coin_start = GameState.coins


func _gain(bg: Color, big: String, small: String, sc: Color) -> Control:
	var p := UI.pill(bg, 28)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(2)
	p.add_child(v)
	v.add_child(UI.label(big, 32, UI.INK, 900))
	v.add_child(UI.label(small, 22, sc, 700))
	return p
