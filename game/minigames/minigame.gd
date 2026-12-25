class_name MiniGame
extends Control
## Buh uruunii togloomiin SUURI. Hicheel hariutsagch zuvhun _build() bolon togloltiin logikoo bichne.
## Ene suuri ni:
##   - "Zuvlumj" (3 aldsanii daraa gereltene), "Bagshaas asuuh" tovch
##   - oroldlogo buriig SyncManager ruu (ML, bagshiin hesg)
##   - coin / medlegiin onoo, uruu duusgah, shagnaliin delgets
## gej buh togloomd ijil ajillana.
##
## Shine togloom nemeh:
##   1. minigames/<hicheel>_<ner>.gd uusgeed `extends MiniGame`
##   2. _build(area) dotor delgetsee zurah, aldval mistake(), neg alham zuv bol step_done(), tugsvul finish()
##   3. minigames/registry.gd-d nereer ni burtgeh
##   4. uruunii JSON-d "game": "<ner>", "game_data": {...}

var main: Node
var args := {}

const HINT_AFTER := 3
const CHEER := ["Дахиад нэг оролдоод үз.", "Алхам алхмаар бодоод үз.", "Алдах бол сурахын нэг хэсэг.", "Тайван бодоод үзээрэй."]

var subject := ""
var c := 1
var r := 1
var data := {}          # uruunii JSON buten
var wrong := 0          # odoogiin alham deer hed aldsan
var hints_used := 0
var room_hints := 0     # ene dasgald (uruund) avsan zuvlumj, deed tal GameState.HINT_MAX
var room_wrong := 0
var room_knowledge := 0
var help_sent := false
var steps_done := 0
var _step_start := 0.0
var _coin_start := 0

var body: VBoxContainer       # togloom ooroo end zurna
var feedback: Label
var tray_box: VBoxContainer   # dood kart (hariult, tovchnuud)
var _hint_btn: Button
var _help_btn: Button
var _col: BoxContainer   # v3: HBox (2 bagana)
var dark := false      # v2: baraan laboratori stil (shilen kart, baraan dewsger)


func _enter_tree() -> void:
	_coin_start = GameState.coins


func _ready() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	r = args.get("r", 1)
	data = ContentLoader.get_room(subject, c, r)
	var ch := ContentLoader.chapter(subject, c)
	main.set_top(ch.get("name", ""), "Өрөө %d · %s" % [r, data.get("title", "")], _back)
	_setup()
	if dark:
		_dark_bg()

	# v3 (demo review, 2026-12-25): HEVTEE 2 bagana.
	#   zuun  = togloom/asuult (body)      baruun = hariultiin samb (tray_box) + nomiin sanchiin bubble
	# Umnu ni neg bagana (760) bsan -> lab-iin hariultiin heseg 720 ondor delgetsend doosh taslagddag bsan.
	var m := UI.margin(28, 10, 28, 18)
	add_child(m)
	_col = UI.hbox(20)
	m.add_child(_col)
	body = UI.vbox(14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_stretch_ratio = 1.45
	_col.add_child(body)

	var right := UI.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.custom_minimum_size.x = 420
	_col.add_child(right)
	right.add_child(_header())
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	var tray := UI.glass(32) if dark else UI.card()
	tray.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(tray)
	tray_box = UI.vbox(14)
	tray.add_child(tray_box)
	# feedback = nomiin sanchiin "yarianii bubble" (index 0 - busad togloom move_child(x, 1) hevereeree)
	feedback = UI.label("", 26, Color.WHITE, 800)
	feedback.visible = false
	tray_box.add_child(_make_bubble())
	var row := UI.hbox(12)
	_hint_btn = _btn("Зөвлөмж", 26)
	_hint_btn.icon = load("res://assets/ui/icons/gi/light-bulb.svg")
	_hint_btn.expand_icon = false
	_hint_btn.add_theme_constant_override("icon_max_width", 26)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(_on_hint)
	_help_btn = _btn("Багшаас асуух", 26)
	_help_btn.icon = load("res://assets/ui/icons/gi/teacher.svg")
	_help_btn.add_theme_constant_override("icon_max_width", 26)
	_help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_help_btn.pressed.connect(_on_help)
	row.add_child(_hint_btn)
	row.add_child(_help_btn)
	tray_box.add_child(row)

	_build(body)
	begin_step()


func _back() -> void:
	if args.get("from", "") == "lab":
		main.show_screen("lab", {"subject": subject, "c": c})
	else:
		main.show_screen("island", {"subject": subject})


# ---------- v3 haragdah baidal ----------

const SUBJ := {
	"physics": ["ФИЗИК", "gi/atom", Color("#3fb68b")],
	"math": ["МАТЕМАТИК", "gi/abacus", Color("#9b7be0")],
}
var _bubble: PanelContainer
var _bubble_icon: TextureRect
var _bubble_state := ""


func subj_color() -> Color:
	return SUBJ.get(subject, SUBJ["physics"])[2]


## Baruun deed: hicheeliin ongo, buleg, uruunii ner, surah bichgiin hesg (hutulburtei uyaldaa)
func _header() -> Control:
	var info: Array = SUBJ.get(subject, SUBJ["physics"])
	var col: Color = info[2]
	var p := PanelContainer.new()
	var sb := UI.box_style(Color(0.05, 0.11, 0.17, 0.78), 28, Color(col, 0.8), 2)
	sb.border_width_left = 6
	sb.set_content_margin_all(14)
	sb.content_margin_left = 18
	p.add_theme_stylebox_override("panel", sb)
	var h := UI.hbox(14)
	p.add_child(h)
	var circ := PanelContainer.new()
	var cs := UI.box_style(Color(col, 0.22), 99, col, 2)
	cs.set_corner_radius_all(999)
	cs.set_content_margin_all(8)
	circ.add_theme_stylebox_override("panel", cs)
	circ.add_child(UIB.icon(info[1], 34, col.lightened(0.25)))
	circ.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(circ)
	var v := UI.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ch := ContentLoader.chapter(subject, c)
	if args.get("review", false):
		v.add_child(UI.label("ДАВТЛАГА", 18, col.lightened(0.3), 900))
		v.add_child(UI.label(str(data.get("title", "")), 30, Color.WHITE, 900))
	else:
		v.add_child(UI.label("%s · %s" % [info[0], str(ch.get("name", "")).to_upper()], 18, col.lightened(0.3), 900))
		v.add_child(UI.label("%d.%d  %s" % [c, r, data.get("title", "")], 30, Color.WHITE, 900))
	var sec := str(data.get("textbook_section", ""))
	if sec != "":
		v.add_child(UI.label(sec, 18, UI.ON_GLASS_SUB, 700))
	h.add_child(v)
	return p


## Nomiin sanch (Akademiin dvr) yarij baigaa met bubble: zuv = nogoon, buruu = shar, zuvlumj = tsenher
func _make_bubble() -> PanelContainer:
	_bubble = PanelContainer.new()
	_bubble.name = "Bubble"
	_bubble.visible = false
	var h := UI.hbox(12)
	_bubble.add_child(h)
	var face := PanelContainer.new()
	var fs := UI.box_style(Color("#2f6b45"), 99, Color("#8fd6a8"), 2)
	fs.set_corner_radius_all(999)
	fs.set_content_margin_all(6)
	face.add_theme_stylebox_override("panel", fs)
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face.add_child(UIB.icon("gi/cowled", 30, Color("#e9f7ee")))
	h.add_child(face)
	var v := UI.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var who := UI.label("", 17, Color("#9fd9b5"), 900)
	who.name = "Who"
	v.add_child(who)
	v.add_child(feedback)
	h.add_child(v)
	_bubble_icon = UIB.icon("lucide/check", 30)
	_bubble_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(_bubble_icon)
	_set_bubble("info")
	return _bubble


func _set_bubble(state: String) -> void:
	_bubble_state = state
	var cols := {"ok": Color("#3fb68b"), "wrong": Color("#e9b949"), "hint": Color("#5aa9e6"), "info": Color("#8fa6b8")}
	var who := {"ok": "НОМЫН САНЧ · ЗӨВ!", "wrong": "НОМЫН САНЧ · БАРАГ Л БОЛЛОО", "hint": "НОМЫН САНЧ · ЗӨВЛӨМЖ", "info": "НОМЫН САНЧ"}
	var icons := {"ok": "lucide/check", "wrong": "gi/light-bulb", "hint": "gi/light-bulb", "info": "lucide/info"}
	var col: Color = cols.get(state, cols["info"])
	var sb := UI.box_style(Color(0.04, 0.09, 0.15, 0.92), 26, col, 2)
	sb.border_width_left = 6
	sb.set_content_margin_all(14)
	_bubble.add_theme_stylebox_override("panel", sb)
	(_bubble.find_child("Who", true, false) as Label).text = who.get(state, "")
	(_bubble.find_child("Who", true, false) as Label).add_theme_color_override("font_color", col.lightened(0.2))
	var path := "res://assets/ui/icons/%s.svg" % icons.get(state, "lucide/info")
	_bubble_icon.texture = load(path) if ResourceLoader.exists(path) else null
	_bubble_icon.self_modulate = col


## Bubble garch irehed jaahan "pop" hiine (huuhdiin anhaarliig tatna)
func _pop_bubble() -> void:
	_bubble.visible = true
	_bubble.pivot_offset = Vector2(40, 20)
	_bubble.scale = Vector2(0.94, 0.94)
	create_tween().tween_property(_bubble, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_d: float) -> void:
	# zarim togloom feedback-iig shuud nuudag -> bubble ch hamt
	if _bubble:
		var want := feedback.visible and feedback.text != ""
		if _bubble.visible != want:
			_bubble.visible = want


## Hariultiin tovch: zuun tald A/B/V/G vseg (huuhed "B-g songolloo" gej yarij chadna)
const LETTERS := ["А", "Б", "В", "Г", "Д", "Е"]


static func letter_text(i: int, t: String) -> String:
	return "%s   %s" % [LETTERS[i % LETTERS.size()], t]


## Zuv songolt: nogoon, buruu: shar (ali alin ni dahin darahgvi)
func mark_answer(b: Button, ok: bool) -> void:
	var bg := Color("#d9f3e6") if ok else Color("#fff1cc")
	var bd := Color("#2f9d6f") if ok else Color("#e0a92e")
	UI.set_ghost_style(b, bg, bd)
	var st := UI.box_style(bg, 28, bd, 4)
	st.set_border_width_all(3)
	b.add_theme_stylebox_override("disabled", st)
	b.add_theme_color_override("font_disabled_color", UI.INK)
	b.disabled = true
	b.pivot_offset = b.size / 2
	var tw := create_tween()
	if ok:
		tw.tween_property(b, "scale", Vector2(1.05, 1.05), 0.1)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
	else:
		# jaahan "sejeg" (shiitgel bish, zuvhun dohio)
		var x0 := b.position.x
		for k in [6.0, -6.0, 3.0, 0.0]:
			tw.tween_property(b, "position:x", x0 + k, 0.05)


# ---------- udamshuulj bichih ----------

## _build-ees umnu: dark = true gej tohiruulj bolno
func _setup() -> void:
	pass


## Togloomoo zurna. Asuult/hariultiin tovchiig tray_box ruu (feedback-iin daraa) nemj bolno.
func _build(_area: VBoxContainer) -> void:
	pass


## Odoogiin alhamiin zuvlumjuud (default: game_data.hints)
func step_hints() -> Array:
	return data.get("game_data", {}).get("hints", [])


func step_qid() -> String:
	return "%s-%d.%d-s%d" % [subject, c, r, steps_done + 1]


func step_difficulty() -> int:
	return int(data.get("game_data", {}).get("difficulty", 1))


# ---------- togloomoos duudah ----------

func begin_step() -> void:
	wrong = 0
	hints_used = 0
	help_sent = false
	_step_start = Time.get_ticks_msec() / 1000.0
	_update_hint_glow()


## Buruu uildel. msg ugvul tuuniig, ugui bol uria ug haruulna.
func mistake(msg := "") -> void:
	wrong += 1
	room_wrong += 1
	feedback.visible = true
	feedback.add_theme_color_override("font_color", Color("#fff3d1"))
	feedback.text = msg if msg != "" else CHEER[(wrong - 1) % CHEER.size()]
	_set_bubble("wrong")
	_pop_bubble()
	if wrong == HINT_AFTER:
		main.toast("Зөвлөмж нээгдлээ. Шар «Зөвлөмж» товчийг дар.")
	_update_hint_glow()


## Neg alham (asuult, turshiltiin heseg) zuv duussan. Oroldlogo ML ruu ochno.
func step_done(explanation := "") -> Dictionary:
	var sec := Time.get_ticks_msec() / 1000.0 - _step_start
	var q := {"qid": step_qid(), "difficulty": step_difficulty()}
	SyncManager.log_attempt(q, subject, c, r, data.get("textbook_section", ""), wrong, hints_used, sec)
	var res := GameState.add_question_result(wrong == 0, hints_used > 0, subject)
	room_knowledge += res["knowledge"]
	steps_done += 1
	feedback.visible = true
	feedback.add_theme_color_override("font_color", Color("#e4fbef"))
	feedback.text = explanation if explanation != "" else "Зөв байна! Гайхалтай."
	_set_bubble("ok")
	_pop_bubble()
	AudioManager.play("success", -6.0)
	return res


## Turshiltiin daraah shalgah asuult (buh togloomd ijil). Zuv bol step_done() + on_done.
## why: songolt bureer buruu hariultiin shaltgaan (content-iin "why"). songoltuudiig holij haruulna -
## tegehgui bol zuv hariu urgelj ehend baigaag huuhed tsejilchihne.
func ask_question(text: String, options: Array, answer: int, explanation: String, on_done: Callable, wrong_msg := "", why: Array = []) -> void:
	begin_step()
	var order := range(options.size())
	order.shuffle()
	var q := UI.label(text, 30, Color.WHITE if dark else UI.INK, 900)
	tray_box.add_child(q)
	tray_box.move_child(q, 1)
	var grid := GridContainer.new()
	# baruun bagana narijin tul 1 bagana (urt hariult bagtana)
	grid.columns = 1
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	tray_box.add_child(grid)
	tray_box.move_child(grid, 2)
	var li := 0
	for i in order:
		var b := _btn(letter_text(li, str(options[i])), 28)
		li += 1
		b.add_theme_font_override("font", UI.font(900))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		b.pressed.connect(func():
			if i != answer:
				var msg := wrong_msg
				if i < why.size() and why[i] != null and str(why[i]) != "":
					msg = str(why[i])
				mark_answer(b, false)
				mistake(msg)
				return
			for x in grid.get_children():
				x.disabled = true
			mark_answer(b, true)
			step_done(explanation)
			on_done.call())
		grid.add_child(b)


## "Uruug duusgah" tovch nemne
func add_finish_button() -> void:
	var nxt := UI.primary("Өрөөг дуусгах")
	nxt.pressed.connect(finish)
	tray_box.add_child(nxt)
	tray_box.move_child(nxt, 1)


## Uruu duuslaa: od, onoo, medlegiig tusdaa haruulna.
## v3: tom "Гайхалтай!" + odnuud + aral sergeh medegdel (huuhded "bi neg yum hiilee" gesen medremj)
func finish() -> void:
	var stars := 3 if room_wrong <= 1 else (2 if room_wrong <= 4 else 1)
	GameState.complete_room(subject, c, r, stars)
	_finish_card(stars, ["", "Сайн байна!", "Маш сайн!", "Гайхалтай!"][stars],
		str(data.get("game_data", {}).get("restore", "Арал дээр нэг хэсэг сэргэлээ!")))


func _finish_card(stars: int, title: String, restore: String) -> void:
	for ch in _col.get_children():
		ch.queue_free()
	var col := subj_color()
	_col.add_child(UI.spacer())
	var mid := UI.vbox(0)
	mid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mid.add_child(UI.spacer())
	var p := PanelContainer.new()
	var sb := UI.box_style(Color(0.05, 0.11, 0.17, 0.94), 40, Color(UIStyle.GOLD, 0.9), 2, 1)
	sb.set_content_margin_all(30)
	sb.border_width_top = 6
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(620, 0)
	var v := UI.vbox(16)
	p.add_child(v)
	var ov := UI.label("АЛДААНЫ ДЭВТЭР" if args.get("review", false) else "ӨРӨӨ %d.%d · %s" % [c, r, str(data.get("title", "")).to_upper()], 18, col.lightened(0.3), 900)
	ov.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ov)
	var t := UI.label(title, 56, Color.WHITE, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	# odnuud neg negeer "pop" hiij garch irne
	var srow := UI.hbox(18)
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(srow)
	for i in 3:
		var ic := UIB.icon("gi/round-star", 76, UIStyle.GOLD if i < stars else Color(1, 1, 1, 0.16))
		ic.pivot_offset = Vector2(38, 38)
		ic.scale = Vector2.ZERO
		srow.add_child(ic)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.25)
		tw.tween_property(ic, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var g := UI.hbox(14)
	g.add_child(_gain(Color("#f1e6c6"), "+%d оноо" % (GameState.coins - _coin_start), "Дүр, хувцас нээнэ", Color("#5c4300")))
	g.add_child(_gain(Color("#dcebe7"), "+%d мэдлэг" % room_knowledge, "Ойлголт чинь бэхжлээ", UI.BLUE2))
	v.add_child(g)
	if restore != "":
		var rh := UI.hbox(10)
		rh.alignment = BoxContainer.ALIGNMENT_CENTER
		rh.add_child(UIB.icon("gi/sparkles", 30, Color("#8fe3b8")))
		var rest := UI.label(restore, 26, Color("#8fe3b8"), 800, false)
		rh.add_child(rest)
		v.add_child(rh)
	var b := UI.primary("Лаборатори руу буцах" if args.get("from", "") == "lab" else "Арал руу буцах · сэргэснийг хар")
	# 3D ertonts ruu: sergesen gazar deer altan och (world3d_screen._show_restore)
	b.pressed.connect(func(): main.show_screen("lab", {"subject": subject, "c": c}) if args.get("from", "") == "lab" else main.show_screen("world3d", {}))
	v.add_child(b)
	mid.add_child(p)
	mid.add_child(UI.spacer())
	_col.add_child(mid)
	_col.add_child(UI.spacer())
	p.pivot_offset = Vector2(310, 200)
	p.scale = Vector2(0.9, 0.9)
	p.modulate.a = 0.0
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(p, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_property(p, "modulate:a", 1.0, 0.2)
	AudioManager.play("success", -4.0)
	_coin_burst()


## Coin-ii hesguud deeshee usrej unana (CPUParticles2D: huuchin utsan deer GPU hereggui)
func _coin_burst() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
	g.colors = PackedColorArray([Color("#ffe28a"), Color("#f2b705"), Color(0.95, 0.72, 0.02, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	tex.width = 32
	tex.height = 32
	var pt := CPUParticles2D.new()
	pt.texture = tex
	pt.amount = 26
	pt.one_shot = true
	pt.explosiveness = 0.85
	pt.lifetime = 1.6
	pt.direction = Vector2(0, -1)
	pt.spread = 55
	pt.initial_velocity_min = 450
	pt.initial_velocity_max = 800
	pt.gravity = Vector2(0, 1200)
	pt.scale_amount_min = 0.8
	pt.scale_amount_max = 1.6
	pt.position = Vector2(size.x / 2, size.y * 0.45)
	add_child(pt)
	pt.emitting = true


# ---------- dotood ----------

func _update_hint_glow() -> void:
	if _hint_btn == null:
		return
	if wrong >= HINT_AFTER and hints_used < step_hints().size():
		UI.set_ghost_style(_hint_btn, UI.GOLD_BG, UI.GOLD)
		_hint_btn.add_theme_color_override("font_color", Color("#5c4300"))
	elif dark:
		var n := UI.box_style(Color(0.06, 0.10, 0.17, 0.62), 26, Color(0.55, 0.75, 1.0, 0.45), 2)
		for st in ["normal", "hover", "focus", "pressed"]:
			_hint_btn.add_theme_stylebox_override(st, n)
		_hint_btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		UI.set_ghost_style(_hint_btn, Color.WHITE, UI.LINE)
		_hint_btn.add_theme_color_override("font_color", UI.INK)


func _on_hint() -> void:
	var hints := step_hints()
	if wrong < HINT_AFTER:
		main.toast("Эхлээд өөрөө хэдэн удаа оролдоод үз. Дараа нь зөвлөмж нээгдэнэ.")
		return
	if hints.is_empty():
		main.toast("Энэ алхамд зөвлөмж алга. Багшаасаа асуугаарай.")
		return
	if hints_used >= hints.size():
		main.toast("Энэ алхамын зөвлөмж дууссан. Багшаасаа асуугаарай.")
		return
	# shine durem: dasgald 4 hurtel, 1-r unegui, daraagiinh coin-oor
	var cost := GameState.hint_cost(room_hints)
	if cost < 0:
		main.toast("Энэ дасгалд 4 зөвлөмж ашигласан. Одоо өөрөө бодоод үз, эсвэл багшаасаа асуу.", 3.5)
		return
	if not GameState.buy_hint(room_hints):
		main.toast("Зөвлөмж %d оноо. Оноо хүрэлцэхгүй байна — багшаасаа асуугаарай." % cost, 3.5)
		return
	room_hints += 1
	var i: int = hints_used
	hints_used += 1
	# toast 4 sek-d alga bolood huuhed unshij amjdaggvi bsan -> bubble dotor daraagiin alham hvrtel vldene
	feedback.visible = true
	feedback.add_theme_color_override("font_color", Color("#e3f1ff"))
	feedback.text = str(hints[i]) + ("" if cost == 0 else "   (−%d оноо)" % cost)
	_set_bubble("hint")
	_pop_bubble()
	AudioManager.play("hint", -8.0)
	_update_hint_glow()


func _on_help() -> void:
	if help_sent:
		main.toast("Багшид чинь аль хэдийн мэдэгдсэн.")
		return
	help_sent = true
	SyncManager.log_help_request(subject, c, r, step_qid())
	main.toast("Багшид чинь мэдэгдэл очно. Интернэт орж ирэхэд илгээгдэнэ.", 3.2)


func _btn(text: String, size := 28) -> Button:
	var b := UI.glass_button(text, size) if dark else UI.ghost(text, size)
	# icon (zuvlumj, bagsh) tsagaan tovch deer tsagaan bolood haragdahgvi bsan
	var ic := UIStyle.IVORY if dark else UI.INK
	for st in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(st, ic)
	b.add_theme_color_override("icon_disabled_color", Color(ic, 0.4))
	return b


## Baraan laboratoriin dewsger (deeresh tsenher, doosh baraan)
func _dark_bg() -> void:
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


func _gain(bg: Color, big: String, small: String, sc: Color) -> Control:
	var p := UI.pill(bg, 28)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(2)
	p.add_child(v)
	v.add_child(UI.label(big, 32, UI.INK, 900))
	v.add_child(UI.label(small, 22, sc, 700))
	return p
