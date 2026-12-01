extends Control
## Neg hicheeliin aral: 4 buleg, tus bur 4 uruu.
## Buleg duussan = "✓ sergesen", odoo = shar, tsoojtoi = saaral ("Umnuh bulgee duusgahad guur zasagdana").
## Dood sheet: "Daraagiin uruu · <buleg> · Uruu n" + [Oroh]

var main: Node
var args := {}
var subject := ""


func _ready() -> void:
	subject = args.get("subject", "physics")
	var isl := ContentLoader.get_island(subject)
	var chs := ContentLoader.chapters(subject)
	main.set_top(isl.get("title", subject), "%d бүлэг · %d/%d өрөө" % [chs.size(), GameState.done_count(subject), ContentLoader.total_rooms(subject)],
		func(): main.show_screen("island3d", {"subject": subject}))

	var m := UI.margin(24, 8, 24, 24)
	add_child(m)
	var col := UI.vbox(16)
	m.add_child(col)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := UI.vbox(16)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for c in range(1, chs.size() + 1):
		list.add_child(_chapter_card(c, chs[c - 1]))

	col.add_child(_next_sheet())


func _chapter_card(c: int, ch: Dictionary) -> Control:
	var n := ContentLoader.room_count(subject, c)
	var unlocked := GameState.chapter_unlocked(subject, c)
	var done := GameState.chapter_done(subject, c)
	var card := UI.card(Color.WHITE if unlocked else Color(1, 1, 1, 0.7), 32)
	var v := UI.vbox(10)
	card.add_child(v)

	var h := UI.hbox()
	h.add_child(UI.label(ch.get("name", "Бүлэг %d" % c), 32, UI.INK if unlocked else UI.QUIET, 900))
	var st := "✓ сэргэсэн" if done else ("%d / %d өрөө" % [GameState.chapter_done_rooms(subject, c), n] if unlocked else "түгжээтэй")
	if n == 0:
		st = "удахгүй"
	var tag := UI.label(st, 22, UI.GREEN if done else UI.QUIET, 800, false)
	h.add_child(tag)
	v.add_child(h)
	v.add_child(UI.label(ch.get("semester", ""), 22, UI.QUIET, 700))

	if n == 0:
		v.add_child(UI.label("Энэ бүлгийн өрөөнүүд бэлдэгдэж байна.", 24, UI.QUIET, 700))
		return card
	if not unlocked:
		v.add_child(UI.label("Өмнөх бүлгээ дуусгахад гүүр засагдаж нээгдэнэ.", 24, UI.QUIET, 700))

	var dots := UI.hbox(10)
	v.add_child(dots)
	for r in range(1, n + 1):
		var s := "lock"
		if GameState.room_state(subject, c, r)["done"]:
			s = "done"
		elif GameState.room_unlocked(subject, c, r):
			s = "cur"
		var d := UI.dot("✓" if s == "done" else str(r), s)
		# duussan esvel odoogiin uruu ruu shuud orj bolno (davtlaga)
		if s != "lock":
			var b := Button.new()
			b.flat = true
			b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.pressed.connect(func(): main.show_screen("room", {"subject": subject, "c": c, "r": r}))
			d.add_child(b)
		dots.add_child(d)
	return card


func _next_sheet() -> Control:
	var nx := GameState.next_room(subject)
	var c := UI.card()
	var h := UI.hbox(20)
	c.add_child(h)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	var b := UI.primary("Орох")
	b.custom_minimum_size.x = 200
	h.add_child(b)
	if nx.is_empty():
		t.add_child(UI.label("Бэлэн өрөөнүүд дууслаа", 24, UI.QUIET, 800))
		t.add_child(UI.label("Шинэ өрөө удахгүй нэмэгдэнэ", 30, UI.INK, 900))
		b.disabled = true
	else:
		var ch := ContentLoader.chapter(subject, nx["c"])
		t.add_child(UI.label("Дараагийн өрөө · " + str(ch.get("semester", "")), 24, UI.QUIET, 800))
		t.add_child(UI.label("%s · Өрөө %d" % [ch.get("name", ""), nx["r"]], 30, UI.INK, 900))
		b.pressed.connect(func(): main.show_screen("room", {"subject": subject, "c": nx["c"], "r": nx["r"]}))
	return c
