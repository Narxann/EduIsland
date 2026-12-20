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
var _col: VBoxContainer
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

	var m := UI.margin(24, 8, 24, 24)
	add_child(m)
	_col = UI.vbox(16)
	m.add_child(_col)
	body = UI.vbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(body)

	var tray := UI.glass(32) if dark else UI.card()
	tray_box = UI.vbox(14)
	tray.add_child(tray_box)
	feedback = UI.label("", 28, UI.QUIET, 800)
	feedback.visible = false
	tray_box.add_child(feedback)
	var row := UI.hbox(14)
	_hint_btn = _btn("Зөвлөмж", 28)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(_on_hint)
	_help_btn = _btn("Багшаас асуух", 28)
	_help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_help_btn.pressed.connect(_on_help)
	row.add_child(_hint_btn)
	row.add_child(_help_btn)
	tray_box.add_child(row)
	_col.add_child(tray)

	_build(body)
	begin_step()


func _back() -> void:
	if args.get("from", "") == "lab":
		main.show_screen("lab", {"subject": subject, "c": c})
	else:
		main.show_screen("island", {"subject": subject})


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
	feedback.add_theme_color_override("font_color", Color("#ffd27a") if dark else Color("#8a5a00"))
	feedback.text = msg if msg != "" else CHEER[(wrong - 1) % CHEER.size()]
	if wrong == HINT_AFTER:
		main.toast("Зөвлөмж нээгдлээ. Доорх шар товчийг дар.")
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
	feedback.add_theme_color_override("font_color", Color("#6fe39b") if dark else UI.GREEN)
	feedback.text = "Зөв! " + explanation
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
	grid.columns = 2 if options.size() == 4 or options.size() == 2 else min(options.size(), 3)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	tray_box.add_child(grid)
	tray_box.move_child(grid, 2)
	for i in order:
		var b := _btn(str(options[i]), 28)
		b.add_theme_font_override("font", UI.font(900))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 100
		b.pressed.connect(func():
			if i != answer:
				var msg := wrong_msg
				if i < why.size() and why[i] != null and str(why[i]) != "":
					msg = str(why[i])
				var bg := Color(0.45, 0.3, 0.05, 0.6) if dark else Color("#fff8e6")
				UI.set_ghost_style(b, bg, Color("#f0c36b"))
				b.add_theme_stylebox_override("disabled", UI.box_style(bg, 28, Color("#f0c36b"), 4))
				b.disabled = true
				mistake(msg)
				return
			for x in grid.get_children():
				x.disabled = true
			step_done(explanation)
			on_done.call())
		grid.add_child(b)


## "Uruug duusgah" tovch nemne
func add_finish_button() -> void:
	var nxt := UI.primary("Өрөөг дуусгах")
	nxt.pressed.connect(finish)
	tray_box.add_child(nxt)
	tray_box.move_child(nxt, 1)


## Uruu duuslaa: od, coin, medlegiig tusdaa haruulna.
func finish() -> void:
	var stars := 3 if room_wrong <= 1 else (2 if room_wrong <= 4 else 1)
	GameState.complete_room(subject, c, r, stars)
	for ch in _col.get_children():
		ch.queue_free()
	_col.add_child(UI.spacer())
	var p := UI.card()
	var v := UI.vbox(18)
	p.add_child(v)
	var t := UI.label("Өрөө %d дууслаа!" % r, 48, UI.INK, 900)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	# odnuud neg negeer "pop" hiij garch irne
	var srow := UI.hbox(12)
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(srow)
	for i in 3:
		var sl := UI.label("★" if i < stars else "☆", 72, UI.GOLD if i < stars else Color("#d6d9dd"), 900, false)
		sl.pivot_offset = Vector2(28, 44)
		sl.scale = Vector2.ZERO
		srow.add_child(sl)
		var tw := create_tween()
		tw.tween_interval(0.25 + i * 0.25)
		tw.tween_property(sl, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var g := UI.hbox(14)
	g.add_child(_gain(UI.GOLD_BG, "+%d coin" % (GameState.coins - _coin_start), "Дэлгүүрт хувцас, чимэглэл авна", Color("#5c4300")))
	g.add_child(_gain(UI.KNOW_BG, "+%d мэдлэг" % room_knowledge, "Ойлголт чинь бэхжлээ", UI.BLUE2))
	v.add_child(g)
	var rest := UI.label(str(data.get("game_data", {}).get("restore", "Арал дээр нэг хэсэг сэргэлээ")), 28, UI.GREEN, 800)
	rest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(rest)
	var b := UI.primary("Лаборатори руу буцах" if args.get("from", "") == "lab" else "Арал руу буцах")
	b.pressed.connect(_back)
	v.add_child(b)
	_col.add_child(p)
	_col.add_child(UI.spacer())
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
		main.toast("Зөвлөмж %d coin. Coin хүрэлцэхгүй байна — багшаасаа асуугаарай." % cost, 3.5)
		return
	room_hints += 1
	var i: int = hints_used
	hints_used += 1
	var tag := "Үнэгүй зөвлөмж" if cost == 0 else "Зөвлөмж (−%d coin)" % cost
	main.toast("%s: %s" % [tag, str(hints[i])], 4.5)
	_update_hint_glow()


func _on_help() -> void:
	if help_sent:
		main.toast("Багшид чинь аль хэдийн мэдэгдсэн.")
		return
	help_sent = true
	SyncManager.log_help_request(subject, c, r, step_qid())
	main.toast("Багшид чинь мэдэгдэл очно. Интернэт орж ирэхэд илгээгдэнэ.", 3.2)


func _btn(text: String, size := 28) -> Button:
	return UI.glass_button(text, size) if dark else UI.ghost(text, size)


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
