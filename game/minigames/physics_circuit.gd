extends MiniGame
## Fizik: "Hэлхээ угсрах" tusgai togloom (HTML prototype-iin turshiltiin shiree).
##   1-r alham: 2 hooson uurt damjuulagch ed angi tavina (huvantsar savaa = buruu)
##   2-r alham: untraalgiig haaj chiideng asaana
##   3-r alham: ampermetr hed zaahiig taamaglana (I = U / R)
## Ugugdul ni uruunii JSON-ii "game_data"-aas irne, tegeheer uur hemjigdehuunees shine uruu hiij bolno.

var gd := {}
var phase := "place"        # place -> switch -> predict -> done
var sel := ""               # songoson ed angi
var slots := {"s1": "", "s2": ""}
var board: Board
var _items_row: HBoxContainer
var _opts: GridContainer


class Board extends Control:
	## Helhee-nii zurag. Ed angi, utas, chiideng _draw()-oor zurna.
	var g: Node   # MiniGame (ezen)
	var lit := false
	var needle := 0.0   # 0..1 ampermetriin zuu

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 560)

	func pt(x: float, y: float) -> Vector2:
		return Vector2(size.x * x, size.y * y)

	func _draw() -> void:
		var bg := Color("#e7f0ff")
		draw_style_box(UI.box_style(bg, 32), Rect2(Vector2.ZERO, size))
		var red := Color("#d94a3a")
		var ink := Color("#1d2733")
		var f := UI.font(800)
		# utas (dorvoljin huree)
		var tl := pt(0.14, 0.2); var tr := pt(0.86, 0.2); var br := pt(0.86, 0.82); var bl := pt(0.14, 0.82)
		for seg in [[tl, tr], [tr, br], [br, bl], [bl, tl]]:
			draw_line(seg[0], seg[1], red if lit else Color("#6b7380"), 8.0)
		# guidel urssan tseguud
		if lit:
			for i in 10:
				var t := fmod(Time.get_ticks_msec() / 1500.0 + i / 10.0, 1.0)
				draw_circle(_along(t, [tl, tr, br, bl]), 7, Color("#ffe14d"))
		# tejeel (zuun tal)
		var bat := Rect2(pt(0.14, 0.51) - Vector2(46, 70), Vector2(92, 140))
		draw_rect(bat, Color("#2b2f36"))
		draw_rect(Rect2(bat.position + Vector2(0, 50), Vector2(92, 40)), Color("#f2b705"))
		draw_string(f, bat.position + Vector2(-4, 168), "%s В" % g.gd.get("voltage", 4.5), HORIZONTAL_ALIGNMENT_CENTER, 100, 26, ink)
		# ampermetr (deed zuun)
		var am := pt(0.38, 0.2)
		draw_circle(am, 56, Color("#fbf6e8"))
		draw_arc(am, 56, 0, TAU, 32, ink, 4)
		var ang := PI * (1.25 + needle * 0.5)
		draw_line(am, am + Vector2(cos(ang), sin(ang)) * 42, red, 4)
		draw_string(f, am + Vector2(-12, 36), "A", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, ink)
		# chiideng (baruun tal)
		var bu := pt(0.86, 0.51)
		if lit:
			draw_circle(bu, 90, Color(1, 0.85, 0.3, 0.35))
		draw_circle(bu, 50, Color("#ffd75a") if lit else Color("#f4f1e6"))
		draw_arc(bu, 50, 0, TAU, 32, ink, 4)
		draw_string(f, bu + Vector2(-60, 90), "Чийдэн", HORIZONTAL_ALIGNMENT_CENTER, 120, 24, ink)

	func _along(t: float, pts: Array) -> Vector2:
		var lens := []
		var total := 0.0
		for i in 4:
			var l: float = (pts[(i + 1) % 4] - pts[i]).length()
			lens.append(l)
			total += l
		var d := t * total
		for i in 4:
			if d <= lens[i]:
				return pts[i].lerp(pts[(i + 1) % 4], d / lens[i])
			d -= lens[i]
		return pts[0]

	func _process(_d: float) -> void:
		if lit:
			queue_redraw()


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	var task := UI.card(UI.KNOW_BG, 32)
	task.add_child(UI.label(str(gd.get("task", "Хоёр хоосон үүрийг бөглөж, чийдэнг асаах хэлхээ угсар. Эд ангиа доороос сонгоод, үүрэн дээр дар.")), 28, UI.INK, 800))
	body.add_child(task)

	board = Board.new()
	board.g = self
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(board)
	# 2 hooson uur = tovch (zurag deer bairluulna)
	for k in ["s1", "s2"]:
		var b := UI.ghost("Хоосон үүр", 24)
		b.name = k
		b.custom_minimum_size = Vector2(220, 90)
		UI.set_ghost_style(b, Color("#ffffff"), UI.BLUE)
		b.pressed.connect(func(): _tap_slot(k))
		board.add_child(b)
	board.resized.connect(_place_slots)

	# ed angiin songolt
	_items_row = UI.hbox(12)
	for it in gd.get("items", []):
		var b := UI.ghost(str(it["name"]), 24)
		b.name = str(it["id"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 104
		b.pressed.connect(func(): _select(str(it["id"])))
		_items_row.add_child(b)
	tray_box.add_child(_items_row)
	tray_box.move_child(_items_row, 1)


func _place_slots() -> void:
	var s1: Control = board.get_node("s1")
	var s2: Control = board.get_node("s2")
	s1.position = board.pt(0.66, 0.2) - s1.size / 2
	s2.position = board.pt(0.5, 0.82) - s2.size / 2


func step_hints() -> Array:
	return gd.get("hints_predict", []) if phase == "predict" else gd.get("hints", [])


func step_difficulty() -> int:
	return 2 if phase == "predict" else 1


func _item(id: String) -> Dictionary:
	for it in gd.get("items", []):
		if str(it["id"]) == id:
			return it
	return {}


func _select(id: String) -> void:
	if phase != "place":
		return
	sel = "" if sel == id else id
	for b in _items_row.get_children():
		UI.set_ghost_style(b, UI.KNOW_BG if b.name == sel else Color.WHITE, UI.BLUE if b.name == sel else UI.LINE)
	if sel != "":
		main.toast("Одоо хоосон үүрэн дээр дар.", 1.6)


func _tap_slot(k: String) -> void:
	if phase == "switch" and slots[k] == "switch":
		_close_switch()
		return
	if phase != "place" or slots[k] != "":
		return
	if sel == "":
		main.toast("Эхлээд доороос эд анги сонго.", 1.6)
		return
	var it := _item(sel)
	if not it.get("ok", false):
		mistake(str(it.get("why", "Энэ эд анги тохирохгүй байна. Өөр зүйл сонгоод үз.")))
		sel = ""
		_select("")
		return
	slots[k] = sel
	var b: Button = board.get_node(k)
	b.text = str(it["name"])
	UI.set_ghost_style(b, Color.WHITE, UI.GREEN)
	(_items_row.get_node(sel) as Button).disabled = true
	sel = ""
	_select("")
	if slots["s1"] != "" and slots["s2"] != "":
		step_done("Хэлхээ бэлэн боллоо.")
		phase = "switch"
		begin_step()
		var sk := "s1" if slots["s1"] == "switch" else "s2"
		var sb: Button = board.get_node(sk)
		sb.text = "Унтраалгыг дар"
		UI.set_ghost_style(sb, UI.GOLD_BG, UI.GOLD)
		main.toast("Одоо унтраалгыг дарж хэлхээг битүү болго.")


func _close_switch() -> void:
	phase = "predict"
	board.lit = true
	board.queue_redraw()
	for k in slots:
		if slots[k] == "switch":
			var b: Button = board.get_node(k)
			b.text = "Унтраалга (асаалттай)"
			UI.set_ghost_style(b, Color.WHITE, UI.GREEN)
	_items_row.visible = false
	feedback.visible = true
	feedback.add_theme_color_override("font_color", Color("#e4fbef"))
	_set_bubble("ok")
	_pop_bubble()
	feedback.text = "Чийдэн асчээ! Хэлхээгээр гүйдэл урсаж байна."
	_ask()


func _ask() -> void:
	begin_step()
	var q := UI.label(str(gd.get("question", "Амперметр хэд заах вэ?")), 30, UI.INK, 900)
	tray_box.add_child(q)
	tray_box.move_child(q, 1)
	_opts = GridContainer.new()
	_opts.columns = 3
	_opts.add_theme_constant_override("h_separation", 12)
	var opts: Array = gd.get("options", [])
	for i in opts.size():
		var b := UI.ghost(str(opts[i]), 32)
		b.add_theme_font_override("font", UI.font(900))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 104
		b.pressed.connect(func(): _answer(i, b))
		_opts.add_child(b)
	tray_box.add_child(_opts)
	tray_box.move_child(_opts, 2)


func _answer(i: int, b: Button) -> void:
	if i != int(gd.get("answer", 0)):
		UI.set_ghost_style(b, Color("#fff8e6"), Color("#f0c36b"))
		b.add_theme_stylebox_override("disabled", UI.box_style(Color("#fff8e6"), 28, Color("#f0c36b"), 4))
		b.disabled = true
		mistake("Дахиад нэг оролдоод үз. Хүчдэл ба эсэргүүцлийн холбоог бод.")
		return
	for x in _opts.get_children():
		x.disabled = true
	# zuu ni zuv utga ruu hudulnu
	var tw := create_tween()
	var frac: float = clampf(float(gd.get("voltage", 4.5)) / float(gd.get("resistance", 9)) / float(gd.get("scale_max", 1.0)), 0, 1)
	tw.tween_property(board, "needle", frac, 1.0)
	tw.parallel().tween_callback(board.queue_redraw).set_delay(1.0)
	step_done(str(gd.get("explanation", "")))
	phase = "done"
	var nxt := UI.primary("Өрөөг дуусгах")
	nxt.pressed.connect(finish)
	tray_box.add_child(nxt)
	tray_box.move_child(nxt, 1)
