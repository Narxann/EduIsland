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
const CHEER := ["Дахиад нэг оролдоод үз.", "Бараг л болчихлоо!", "Алдах бол сурахын нэг хэсэг.", "Тайван бодоод үзээрэй."]

var subject := ""
var c := 1
var r := 1
var data := {}          # uruunii JSON buten
var wrong := 0          # odoogiin alham deer hed aldsan
var hints_used := 0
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


func _enter_tree() -> void:
	_coin_start = GameState.coins


func _ready() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	r = args.get("r", 1)
	data = ContentLoader.get_room(subject, c, r)
	var ch := ContentLoader.chapter(subject, c)
	main.set_top(ch.get("name", ""), "Өрөө %d · %s" % [r, data.get("title", "")], _back)

	var m := UI.margin(24, 8, 24, 24)
	add_child(m)
	_col = UI.vbox(16)
	m.add_child(_col)
	body = UI.vbox(16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_col.add_child(body)

	var tray := UI.card()
	tray_box = UI.vbox(14)
	tray.add_child(tray_box)
	feedback = UI.label("", 28, UI.QUIET, 800)
	feedback.visible = false
	tray_box.add_child(feedback)
	var row := UI.hbox(14)
	_hint_btn = UI.ghost("Зөвлөмж", 28)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(_on_hint)
	_help_btn = UI.ghost("Багшаас асуух", 28)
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
	feedback.add_theme_color_override("font_color", Color("#8a5a00"))
	feedback.text = msg if msg != "" else CHEER[(wrong - 1) % CHEER.size()]
	if wrong == HINT_AFTER:
		main.toast("Зөвлөмж нээгдлээ. Доорх шар товчийг дар.")
	_update_hint_glow()


## Neg alham (asuult, turshiltiin heseg) zuv duussan. Oroldlogo ML ruu ochno.
func step_done(explanation := "") -> Dictionary:
	var sec := Time.get_ticks_msec() / 1000.0 - _step_start
	var q := {"qid": step_qid(), "difficulty": step_difficulty()}
	SyncManager.log_attempt(q, subject, c, r, data.get("textbook_section", ""), wrong, hints_used, sec)
	var res := GameState.add_question_result(wrong == 0, hints_used > 0)
	room_knowledge += res["knowledge"]
	steps_done += 1
	feedback.visible = true
	feedback.add_theme_color_override("font_color", UI.GREEN)
	feedback.text = "Зөв! " + explanation
	return res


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
	var st := UI.label("★".repeat(stars) + "☆".repeat(3 - stars), 56, UI.GOLD, 900)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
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


# ---------- dotood ----------

func _update_hint_glow() -> void:
	if _hint_btn == null:
		return
	if wrong >= HINT_AFTER and hints_used < step_hints().size():
		UI.set_ghost_style(_hint_btn, UI.GOLD_BG, UI.GOLD)
		_hint_btn.add_theme_color_override("font_color", Color("#5c4300"))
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
	var i: int = min(hints_used, hints.size() - 1)
	hints_used = min(hints_used + 1, hints.size())
	main.toast(str(hints[i]), 4.5)
	_update_hint_glow()


func _on_help() -> void:
	if help_sent:
		main.toast("Багшид чинь аль хэдийн мэдэгдсэн.")
		return
	help_sent = true
	SyncManager.log_help_request(subject, c, r, step_qid())
	main.toast("Багшид чинь мэдэгдэл очно. Интернэт орж ирэхэд илгээгдэнэ.", 3.2)


func _gain(bg: Color, big: String, small: String, sc: Color) -> Control:
	var p := UI.pill(bg, 28)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UI.vbox(2)
	p.add_child(v)
	v.add_child(UI.label(big, 32, UI.INK, 900))
	v.add_child(UI.label(small, 22, sc, 700))
	return p
