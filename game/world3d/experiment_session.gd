class_name ExperimentSession
extends RefCounted
## 3D tuurshiltiin asuult + zuvlumj + bagshaas asuuh + onoo (MiniGame-tei ijil durem, 3D-d zoriulsan).
## Oroldlogo buriig SyncManager.log_attempt ruu (ML, bagshiin hesg), medleg ni hicheel bureer (GameState).
##   var s := ExperimentSession.new(screen, "physics", 1, 1, "Физик VIII, 2.1")
##   s.ask(box, "Асуулт", ["a", "b"], 0, ["zuvlumj1", ...], "tailbar", on_correct)

var screen: Node          # world3d_screen (toast, card)
var subject := "physics"
var c := 1
var r := 1
var section := ""
var room_hints := 0       # ene dasgald avsan zuvlumj (deed tal GameState.HINT_MAX)
var wrong := 0
var hints_used := 0
var help_sent := false
var _start := 0.0


func _init(scr: Node, subj: String, chapter: int, room: int, textbook := "") -> void:
	screen = scr
	subject = subj
	c = chapter
	r = room
	section = textbook


## box-d asuult zurna. Zuv bol on_correct(result_dict) duudagdana.
## why: songolt bureer buruu hariultiin shaltgaan (zuv hariund null). ugvul uria ug garna.
## on_pick(i): songolt bvr deer (zuv, buruu ali ali) duudagdana - jishee ni 3D-eer turshij haruulah
func ask(box: VBoxContainer, qid: String, text: String, options: Array, answer: int, hints: Array, explanation: String, on_correct: Callable, why: Array = [], on_pick := Callable()) -> void:
	wrong = 0
	hints_used = 0
	help_sent = false
	_start = Time.get_ticks_msec() / 1000.0
	# v3: asuult tod kartand, hariult A/B/V vsegtei, zuv = nogoon, buruu = shar (shiitgel bish)
	var qp := PanelContainer.new()
	var qs := UI.box_style(Color("#14263a"), 18, Color("#e9b949"), 0)
	qs.border_width_top = 5
	qs.set_content_margin_all(14)
	qp.add_theme_stylebox_override("panel", qs)
	var qv := UI.vbox(4)
	qp.add_child(qv)
	qv.add_child(UI.label("АСУУЛТ", 16, Color("#f2cf73"), 900))
	qv.add_child(UI.label(text, 26, Color.WHITE, 900))
	box.add_child(qp)
	var fb := UI.label("", 22, UI.INK, 800)
	var opts := VBoxContainer.new()
	opts.add_theme_constant_override("separation", 10)
	box.add_child(opts)
	var btns: Array = []
	for i in options.size():
		var b := UI.ghost("%s   %s" % [["А", "Б", "В", "Г", "Д"][i % 5], str(options[i])], 26)
		b.add_theme_font_override("font", UI.font(900))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 72
		opts.add_child(b)
		btns.append(b)
		b.pressed.connect(func():
			if on_pick.is_valid():
				on_pick.call(i)
			if i == answer:
				for x in btns:
					x.disabled = true
				var sec := Time.get_ticks_msec() / 1000.0 - _start
				SyncManager.log_attempt({"qid": qid, "difficulty": 1}, subject, c, r, section, wrong, hints_used, sec)
				var res := GameState.add_question_result(wrong == 0, hints_used > 0, subject)
				_paint(b, true)
				fb.add_theme_color_override("font_color", Color("#1f6b4a"))
				fb.text = "Зөв! %s\n+%d мэдлэг (%s) · +%d оноо" % [explanation, res["knowledge"], "Физик" if subject == "physics" else "Математик", res["coins"]]
				on_correct.call(res)
			else:
				wrong += 1
				_paint(b, false)
				fb.add_theme_color_override("font_color", Color("#7a5200"))
				if i < why.size() and why[i] != null and str(why[i]) != "":
					fb.text = str(why[i])
				else:
					fb.text = ["Дахиад нэг оролдоод үз.", "Томьёогоо санаарай.", "Тайван бодоод үзээрэй."][(wrong - 1) % 3]
		)
	box.add_child(fb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var hb := UI.ghost(_hint_label(), 22)
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hb)
	var help := UI.ghost("Багшаас асуух", 22)
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(help)
	var hint_lbl := UI.label("", 22, UI.BLUE2, 800)
	box.add_child(hint_lbl)
	hb.pressed.connect(func():
		var cost := GameState.hint_cost(room_hints)
		if hints_used >= hints.size():
			screen.toast("Энэ асуултын зөвлөмж дууссан.")
			return
		if cost < 0:
			screen.toast("Энэ дасгалд 4 зөвлөмж ашигласан. Өөрөө бодоод үз, эсвэл багшаасаа асуу.", 3.5)
			return
		if not GameState.buy_hint(room_hints):
			screen.toast("Зөвлөмж %d оноо. Оноо хүрэлцэхгүй байна — багшаасаа асуугаарай." % cost, 3.5)
			return
		room_hints += 1
		hint_lbl.text += ("" if hint_lbl.text == "" else "\n") + "→ " + str(hints[hints_used])
		hints_used += 1
		hb.text = _hint_label()
	)
	help.pressed.connect(func():
		if help_sent:
			screen.toast("Багшид чинь аль хэдийн мэдэгдсэн.")
			return
		help_sent = true
		SyncManager.log_help_request(subject, c, r, qid)
		screen.toast("Багшид мэдэгдэл очно. Интернэт орж ирэхэд илгээгдэнэ.", 3.2)
	)


func _hint_label() -> String:
	var cost := GameState.hint_cost(room_hints)
	if cost < 0:
		return "Зөвлөмж (4/4)"
	return "Зөвлөмж (үнэгүй)" if cost == 0 else "Зөвлөмж (%d оноо)" % cost


## Hariultiin tovchiig budna (zuv = nogoon, buruu = shar), dahin darahgvi
static func _paint(b: Button, ok: bool) -> void:
	var bg := Color("#d9f3e6") if ok else Color("#fff1cc")
	var bd := Color("#2f9d6f") if ok else Color("#e0a92e")
	var st := UI.box_style(bg, 22, bd, 3)
	st.set_border_width_all(3)
	for k in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(k, st)
	b.add_theme_color_override("font_disabled_color", UI.INK)
	b.disabled = true
