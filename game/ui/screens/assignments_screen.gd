extends Control
## Bagshiin daalgavar (Teacher Web v2, Phase 3).
## Zuun tald jagsaalt, baruun tald songoson daalgavar:
##   - Togloomiin tuvshin: "Ehluuleh" -> tuhain uruu (3D lab/dasgal) ruu ochno. Guitsetgel sync-ees tootsoologdono.
##   - Bagshiin uuriin daalgavar: asuult bur hariult bichij/songoj ilgeene. Internetgui bol outbox-d hadgalagdana.
## Shiitgel, ayulgah tekst bhgui: hugatsaa ungursun ch ilgeej bolno.

const S := preload("res://ui/theme/ui_style.gd")

const STATUS := {
	"not_started": ["Эхлээгүй", "lucide/chevron-right"],
	"in_progress": ["Хийж байна", "lucide/refresh-cw"],
	"practiced": ["Хийсэн", "lucide/check"],
	"completed": ["Дууссан", "lucide/check"],
	"not_submitted": ["Хариулаагүй", "gi/quill-ink"],
	"pending": ["Интернэт орж ирэхэд илгээгдэнэ", "lucide/refresh-cw"],
	"needs_review": ["Багш шалгаж байна", "gi/teacher"],
	"graded": ["Дүгнэгдсэн", "gi/checked-shield"],
}
const SUBJ := {"physics": "Физик", "math": "Математик"}

var main: Node
var args := {}
var selected := ""
var _list: VBoxContainer
var _detail: VBoxContainer
var _inputs: Array = []     # asuult bureer: LineEdit esvel {"group": ButtonGroup, "options": [...]}


func _ready() -> void:
	if main:
		main.set_top("Багшийн даалгавар", "Багшаас ирсэн даалгаврууд", func(): main.show_screen("world3d"))
	var h := UIB.hbox(16)
	add_child(UIB.full(h))
	var left := UIB.panel("Glass")
	left.custom_minimum_size = Vector2(420, 0)
	var lv := UIB.vbox(10)
	left.add_child(lv)
	var head := UIB.hbox(8)
	head.add_child(UIB.label("ДААЛГАВРУУД", "Overline"))
	head.add_child(UIB.spacer())
	var rb := UIB.button("Шинэчлэх", "Ghost", "lucide/refresh-cw")
	rb.name = "Refresh"
	rb.pressed.connect(func():
		SyncManager.try_assignments(true)
		if main:
			main.toast("Шинэчилж байна…"))
	head.add_child(rb)
	lv.add_child(head)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(sc)
	_list = UIB.vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_list)
	h.add_child(left)
	var right := UIB.panel("Glass")
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rsc := ScrollContainer.new()
	rsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(rsc)
	_detail = UIB.vbox(12)
	_detail.name = "Detail"
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rsc.add_child(_detail)
	h.add_child(right)
	SyncManager.assignments_changed.connect(_refresh)
	SyncManager.try_assignments(true)
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	for c in _list.get_children():
		_list.remove_child(c)   # ner davhtsahgui (queue_free daraagiin frame-d ustgana)
		c.queue_free()
	var items: Array = SyncManager.my_assignments()
	if items.is_empty():
		var msg := "Одоогоор багшаас ирсэн даалгавар алга."
		var enr: String = SyncManager.enrollment()
		if enr == "pending":
			msg = "Багш таныг ангид батлахыг хүлээж байна. Батласны дараа даалгавар энд гарна. Дасгалаа хийсээр байгаарай, оноо чинь хадгалагдана."
		elif enr == "rejected" or enr == "removed":
			msg = "Багш ангийн бүртгэлийг баталгаажуулаагүй байна. Ангийн кодоо шалгаад багштайгаа ярилцаарай."
		elif not SyncManager.can_fetch_assignments():
			msg = "Ангийн кодоо оруулж, нэг дасгал синк хийсний дараа багшийн даалгавар энд гарна."
		elif SyncManager.assignments_fetched_at() == 0.0:
			msg = "Интернэттэй үед багшийн даалгаврыг татна."
		var l := UIB.label(msg, "Caption", true)
		l.name = "Empty"
		_list.add_child(l)
		# demo review: "ангийн кодоо оруул" gesen ch oruulah gazar bhgui bsan
		if str(GameState.profile().get("class_code", "")) == "":
			_list.add_child(_code_box())
	for a in items:
		_list.add_child(_card(a))
	if SyncManager.assignments_fetched_at() > 0:
		var t := Time.get_datetime_dict_from_unix_time(int(SyncManager.assignments_fetched_at() + Time.get_time_zone_from_system()["bias"] * 60))
		_list.add_child(UIB.label("Сүүлд шинэчилсэн: %02d:%02d" % [t["hour"], t["minute"]], "Caption"))
	var still := items.filter(func(x): return x["assignment_id"] == selected)
	if still.is_empty() and not items.is_empty():
		selected = items[0]["assignment_id"]
		still = [items[0]]
	_show(still[0] if not still.is_empty() else {})


## Angiin kod oruulah talbar (profile-d kod baihgvi uyd)
func _code_box() -> Control:
	var v := UIB.vbox(8)
	v.name = "CodeBox"
	v.add_child(UIB.label("Ангийн код (багшаасаа авна)", "Caption"))
	var e := LineEdit.new()
	e.name = "ClassCode"
	e.placeholder_text = "жишээ нь: 8А-4821"
	e.custom_minimum_size = Vector2(0, 56)
	e.add_theme_font_size_override("font_size", 20)
	v.add_child(e)
	var ok := UIB.button("Хадгалах", "Primary", "lucide/check")
	ok.name = "SaveCode"
	var save := func():
		var c := e.text.strip_edges()
		if c.length() < 3:
			if main:
				main.toast("Ангийн кодоо бүтэн бичээрэй.")
			return
		GameState.set_class_code(c)
		if main:
			main.toast("Ангийн код хадгалагдлаа. Интернэттэй үед багшид илгээгдэнэ.")
		SyncManager.try_assignments(true)
		_refresh()
	ok.pressed.connect(save)
	e.text_submitted.connect(func(_t): save.call())
	v.add_child(ok)
	return v


func _card(a: Dictionary) -> Button:
	var b := Button.new()
	b.name = "A_" + str(a["assignment_id"])
	b.theme_type_variation = "Ghost" if a["assignment_id"] != selected else "Primary"
	b.custom_minimum_size = Vector2(0, 84)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var st: Array = STATUS.get(a.get("status", ""), ["", "lucide/chevron-right"])
	b.text = "%s\n%s · %s" % [a["title"], st[0], _deadline_text(a)]
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.pressed.connect(func():
		selected = a["assignment_id"]
		AudioManager.play("click", -10.0)
		_refresh())
	UIB.press_anim(b)
	return b


func _deadline_text(a: Dictionary) -> String:
	if a.get("deadline") == null:
		return "Хугацаагүй"
	var d := Time.get_datetime_dict_from_unix_time(int(float(a["deadline"]) + Time.get_time_zone_from_system()["bias"] * 60))
	return "%d.%02d.%02d %02d:%02d хүртэл" % [d["year"], d["month"], d["day"], d["hour"], d["minute"]]


func _show(a: Dictionary) -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	_inputs = []
	if a.is_empty():
		_detail.add_child(UIB.label("Даалгавар сонгоно уу.", "Caption"))
		return
	var kind := str(a["kind"])
	_detail.add_child(UIB.label("ТОГЛООМЫН ТҮВШИН" if kind == "game_level" else "БАГШИЙН ДААЛГАВАР", "Overline"))
	var t := UIB.label(str(a["title"]), "H2", true)
	t.name = "Title"
	_detail.add_child(t)
	var st: Array = STATUS.get(a.get("status", ""), ["", "lucide/chevron-right"])
	_detail.add_child(UIB.chip(st[1], st[0], S.GOLD, "Chip", "Caption"))
	_detail.add_child(UIB.label(_deadline_text(a), "Caption"))
	if str(a.get("instructions", "")) != "":
		_detail.add_child(UIB.label(str(a["instructions"]), "Body", true))
	_detail.add_child(UIB.rule(S.LINE))
	if kind == "game_level":
		_game_level(a)
	else:
		_custom(a)


func _game_level(a: Dictionary) -> void:
	var sub := str(a.get("subject", ""))
	var c := int(a.get("chapter", 1))
	var r := int(a.get("room", 1))
	var room := ContentLoader.get_room(sub, c, r)
	_detail.add_child(UIB.label("%s · %d.%d %s" % [SUBJ.get(sub, sub), c, r, room.get("title", "")], "Title", true))
	if str(room.get("textbook_section", "")) != "":
		_detail.add_child(UIB.label(str(room["textbook_section"]), "Caption", true))
	var go := UIB.button("Эхлүүлэх", "Primary", "lucide/chevron-right")
	go.name = "Start"
	go.pressed.connect(func():
		if main:
			main.show_screen("room", {"subject": sub, "c": c, "r": r}))
	_detail.add_child(go)
	_detail.add_child(UIB.label("Дасгалаа хийхэд гүйцэтгэл автоматаар багшид очно.", "Caption", true))


func _custom(a: Dictionary) -> void:
	var qs: Array = a.get("questions", [])
	var locked: bool = a.get("status", "") in ["graded", "needs_review"]
	if a.get("status", "") == "graded" and a.get("score") != null:
		_detail.add_child(UIB.label("Оноо: %s / %s" % [_num(a["score"]), _num(a.get("total_score", 0))], "Title"))
	for i in qs.size():
		var q: Dictionary = qs[i]
		var box := UIB.vbox(6)
		box.add_child(UIB.label("%d. %s  (%s оноо)" % [i + 1, q.get("text", ""), _num(q.get("score", 1))], "Body", true))
		var opts: Array = q.get("options", [])
		if opts.is_empty():
			var le := LineEdit.new()
			le.name = "Answer_%d" % i
			le.placeholder_text = "Хариултаа бичнэ үү"
			le.custom_minimum_size = Vector2(0, S.TOUCH - 16)
			le.editable = not locked
			le.max_length = 300
			box.add_child(le)
			_inputs.append(le)
		else:
			var g := ButtonGroup.new()
			var row := HFlowContainer.new()
			for o in opts:
				var ob := Button.new()
				ob.text = str(o)
				ob.toggle_mode = true
				ob.button_group = g
				ob.theme_type_variation = "Ghost"
				ob.custom_minimum_size = Vector2(120, S.TOUCH - 16)
				ob.disabled = locked
				row.add_child(ob)
			box.add_child(row)
			_inputs.append({"group": g, "name": "Choice_%d" % i})
		_detail.add_child(box)
	if locked:
		_detail.add_child(UIB.label("Хариулт илгээгдсэн. Багш шалгасны дараа оноо гарна." if a["status"] == "needs_review" else "Багш дүгнэсэн.", "Caption", true))
		return
	var send := UIB.button("Илгээх", "Primary", "lucide/check")
	send.name = "Submit"
	send.pressed.connect(func(): _submit(a))
	_detail.add_child(send)
	if a.get("status", "") == "pending":
		_detail.add_child(UIB.label("Өмнөх хариулт интернэт орж ирэхэд илгээгдэнэ. Дахин илгээвэл шинэ хариулт хадгалагдана.", "Caption", true))


func answers() -> Array:
	var out := []
	for x in _inputs:
		if x is LineEdit:
			out.append((x as LineEdit).text.strip_edges())
		else:
			var p = (x["group"] as ButtonGroup).get_pressed_button()
			out.append(p.text if p else "")
	return out


func _submit(a: Dictionary) -> void:
	var ans := answers()
	if ans.all(func(x): return x == ""):
		if main:
			main.toast("Дор хаяж нэг асуултад хариулна уу.")
		return
	SyncManager.submit_assignment(str(a["assignment_id"]), ans)
	if main:
		main.toast("Хадгалагдлаа. Интернэттэй үед багшид илгээгдэнэ." if not SyncManager.online else "Илгээж байна…")


func _num(v) -> String:
	var f := float(v)
	return str(int(f)) if is_equal_approx(f, roundf(f)) else str(snappedf(f, 0.1))
