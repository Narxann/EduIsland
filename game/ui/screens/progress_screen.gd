extends Control
## Minii yavts (My Progress, UI v2): Fizik, Matematik TUSDAA dashboard + Game Points.
## Bvh too GameState / ContentLoader-ees (unshina).

const S := preload("res://ui/theme/ui_style.gd")

var main: Node
var args := {}


func _ready() -> void:
	if main:
		main.set_top("Миний явц", "Мэдлэг ба оноо тусдаа", func(): main.show_screen("world3d"))
	var v := UIB.vbox(14)
	add_child(UIB.full(v))
	var row := UIB.hbox(16)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	for s in ["physics", "math"]:
		row.add_child(_subject_card(s))
	v.add_child(_review_bar())
	v.add_child(_points_bar())


## Aldaanii devter: omno buruu hariulsan asuultaa davtah (demo review: dahin toglokh shaltgaan)
func _review_bar() -> Control:
	var p := UIB.panel("GlassThin")
	p.name = "ReviewBar"
	var h := UIB.hbox(16)
	p.add_child(h)
	h.add_child(UIB.icon("gi/quill-ink", 34, Color("#e9b949")))
	var v := UIB.vbox(-2)
	v.add_child(UIB.label("АЛДААНЫ ДЭВТЭР", "Overline"))
	var n := GameState.mistakes.size()
	v.add_child(UIB.label("%d асуулт давтах" % n if n > 0 else "Алдсан асуулт алга — гайхалтай!", "Title"))
	v.add_child(UIB.label("Өмнө алдсан асуултаа дахин бодоход мэдлэг чинь бэхжинэ.", "Caption"))
	h.add_child(v)
	h.add_child(UIB.spacer())
	var b := UIB.button("Давтах", "Primary", "lucide/refresh-cw")
	b.name = "ReviewBtn"
	b.disabled = n == 0
	b.pressed.connect(func(): main.show_screen("room", {"subject": "physics", "c": 1, "r": 2, "legacy": true, "review": true}))
	h.add_child(b)
	return p


func _subject_card(s: String) -> Control:
	var info: Dictionary = S.KNOW[s]
	var col: Color = info["col"]
	var p := UIB.panel("Glass")
	p.name = "Card_" + s
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UIB.vbox(12)
	p.add_child(v)
	var hd := UIB.hbox(12)
	hd.add_child(UIB.icon(info["icon"], 40, col))
	var hv := UIB.vbox(-2)
	hv.add_child(UIB.label(str(info["name"]).to_upper() + "ИЙН МЭДЛЭГ", "Overline"))
	hv.add_child(UIB.label(info["name"], "H1"))
	hd.add_child(hv)
	hd.add_child(UIB.spacer())
	var know := int(GameState.knowledge_by.get(s, 0))
	var big := UIB.label(str(know), "Display")
	big.add_theme_color_override("font_color", col)
	hd.add_child(big)
	v.add_child(hd)
	var done := GameState.done_count(s)
	var total := ContentLoader.total_rooms(s)
	var r := UIB.hbox(14)
	r.add_child(UIB.ring(float(done) / maxf(1, total), col, 76))
	var rv := UIB.vbox(0)
	rv.add_child(UIB.label("Дууссан даалгавар", "Caption"))
	rv.add_child(UIB.label("%d / %d" % [done, total], "H2"))
	r.add_child(rv)
	v.add_child(r)
	v.add_child(UIB.rule(S.LINE))
	var chs: Array = ContentLoader.chapters(s)
	for ci in chs.size():
		var c := ci + 1
		var n := GameState.chapter_done_rooms(s, c)
		var t := ContentLoader.room_count(s, c)
		var ch := UIB.hbox(10)
		var nl := UIB.label(chs[ci].get("name", ""), "Body")
		nl.custom_minimum_size.x = 150
		if not GameState.chapter_unlocked(s, c):
			nl.add_theme_color_override("font_color", Color(S.IVORY, 0.45))
		ch.add_child(nl)
		var b := UIB.bar(float(n) / maxf(1, t), col, 160)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ch.add_child(b)
		ch.add_child(UIB.label("%d/%d" % [n, t], "Caption"))
		v.add_child(ch)
	v.add_child(UIB.spacer())
	# daraagiin alham: yag yu hiihiig haruulna (hooson zai bish)
	var nx := GameState.next_room(s)
	if nx.is_empty():
		v.add_child(UIB.chip("lucide/check", "Бүх нээлттэй даалгавар дууссан", S.EMERALD, "Chip", "Caption"))
	else:
		var rm := ContentLoader.get_room(s, nx["c"], nx["r"])
		var nb := UIB.button("Үргэлжлүүлэх: %d.%d %s" % [nx["c"], nx["r"], rm.get("title", "")], "Primary", "lucide/chevron-right")
		nb.name = "Continue_" + s
		nb.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		nb.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nb.clip_text = true
		nb.pressed.connect(func(): main.show_screen("journal", {"subject": s}))
		v.add_child(nb)
	return p


func _points_bar() -> Control:
	var p := UIB.panel("GlassThin")
	var h := UIB.hbox(18)
	p.add_child(h)
	h.add_child(UIB.icon("gi/two-coins", 34, S.GOLD))
	var v := UIB.vbox(-2)
	v.add_child(UIB.label("ОНОО", "Overline"))
	v.add_child(UIB.label("%d оноо" % GameState.coins, "H2"))
	h.add_child(v)
	h.add_child(UIB.spacer())
	var lim := UIB.label("Өнөөдөр: %d / %d оноо · Мэдлэг ба оноо тусдаа тоологдоно" % [GameState.coins_today, GameState.DAILY_COIN_LIMIT], "Caption")
	h.add_child(lim)
	var st := UIB.vbox(-2)
	st.add_child(UIB.label("СТАНЦ", "Overline"))
	st.add_child(UIB.label("%d / %d дууссан" % [StationInfo.done_ready(), StationInfo.ready_ids().size()], "Title"))
	h.add_child(st)
	return p
