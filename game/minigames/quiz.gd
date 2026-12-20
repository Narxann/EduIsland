extends MiniGame
## "quiz" - asuultiin togloom. Tusgai togloomgui uruund (esvel tusgai togloom belen bolotol) ajillana.
## Turluud: mcq, number, order. Asuult bur = neg alham.

var qi := 0
var order_pick: Array = []
var _opts: Container


func _q() -> Dictionary:
	return data["questions"][qi]


func step_hints() -> Array:
	return _q().get("hints", []) if _has_q() else []


func step_qid() -> String:
	return str(_q().get("qid", super.step_qid())) if _has_q() else super.step_qid()


func step_difficulty() -> int:
	return int(_q().get("difficulty", 1)) if _has_q() else 1


func _has_q() -> bool:
	return qi < data.get("questions", []).size()


func _build(_area: VBoxContainer) -> void:
	if data.get("questions", []).is_empty():
		body.add_child(UI.label("Энэ өрөөний асуулт олдсонгүй.", 30))
		return
	_show_question()


func _show_question() -> void:
	for ch in body.get_children():
		ch.queue_free()
	if _opts:
		_opts.queue_free()
	for ch in tray_box.get_children():
		if ch is Button and ch.get_meta("next", false):
			ch.queue_free()
	feedback.visible = false
	order_pick = []
	var q := _q()
	var total: int = data["questions"].size()

	var dots := UI.hbox(10)
	for i in total:
		dots.add_child(UI.dot("✓" if i < qi else str(i + 1), "done" if i < qi else ("cur" if i == qi else "lock")))
	body.add_child(dots)
	var task := UI.card(UI.KNOW_BG, 32)
	task.add_child(UI.label(q["text"], 34, UI.INK, 800))
	body.add_child(task)

	match q["type"]:
		"mcq":
			_build_mcq(q)
		"number":
			_build_number(q)
		"order":
			_build_order(q)
	tray_box.move_child(_opts, 1)
	begin_step()


func _build_mcq(q: Dictionary) -> void:
	var grid := GridContainer.new()
	var n: int = q["choices"].size()
	grid.columns = 2 if n == 4 or n == 2 else min(n, 3)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	tray_box.add_child(grid)
	_opts = grid
	# songoltiin bairiig holino (zuv hariu urgelj neg bairand bailgahgui)
	var order := range(n)
	order.shuffle()
	for i in order:
		var b := UI.ghost(str(q["choices"][i]), 34)
		b.add_theme_font_override("font", UI.font(900))
		b.custom_minimum_size.y = 112
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): _check(i == int(q["answer"]), b, _why(q, i)))
		grid.add_child(b)


func _build_number(q: Dictionary) -> void:
	var h := UI.hbox(14)
	tray_box.add_child(h)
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
		var v := txt.to_float()
		_check(absf(v - float(q["answer"])) <= tol + 0.000001, null, _number_why(q, v)))
	h.add_child(b)


func _build_order(q: Dictionary) -> void:
	var v := UI.vbox(12)
	tray_box.add_child(v)
	_opts = v
	var picked := UI.label("Дарааллаар нь дарна уу.", 26, UI.QUIET, 800)
	v.add_child(picked)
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


## buruu songoltiin shaltgaan (content-iin "why" massiv). baihgui bol "" -> uria ug garna
func _why(q: Dictionary, i: int) -> String:
	var w: Array = q.get("why", [])
	if i < w.size() and w[i] != null:
		return str(w[i])
	return ""


## too bichih asuultad tugeemel aldaa ("common") esvel oirhon hariug taniulna
func _number_why(q: Dictionary, v: float) -> String:
	for c in q.get("common", []):
		if absf(v - float(c["value"])) < 0.000001:
			return str(c["why"])
	var ans := float(q["answer"])
	if ans != 0.0 and absf(v - ans) / absf(ans) <= 0.1:
		return "Бараг л болчихлоо! Тооцоогоо дахин нэг шалгаарай."
	return ""


func _check(ok: bool, btn: Button, why := "") -> void:
	if ok:
		_on_correct()
		return
	if btn:
		# buruu songolt shar hureetei bolj dahin darahgui
		UI.set_ghost_style(btn, Color("#fff8e6"), Color("#f0c36b"))
		btn.add_theme_stylebox_override("disabled", UI.box_style(Color("#fff8e6"), 28, Color("#f0c36b"), 4))
		btn.disabled = true
	mistake(why)


func _on_correct() -> void:
	step_done(str(_q().get("explanation", "")))
	for b in _opts.find_children("*", "BaseButton", true, false):
		b.disabled = true
	var last: bool = qi + 1 >= data["questions"].size()
	var nxt := UI.primary("Өрөөг дуусгах" if last else "Дараах")
	nxt.set_meta("next", true)
	nxt.pressed.connect(_next)
	tray_box.add_child(nxt)
	tray_box.move_child(nxt, 1)


func _next() -> void:
	qi += 1
	if _has_q():
		_show_question()
	else:
		finish()
