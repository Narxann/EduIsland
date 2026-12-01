extends MiniGame
## Himi: "Saarmagjuulah" turshilt.
##   1-r alham: huchiltei uusmal deer shult (NaOH) dusaaj, indikatoriin ungu nogoon (pH 7) bolgono
##   2-r alham: saarmagjih urvaliin buteegdehuuniig songono
## pH-iin ungu = ugsaa indikatoriin zuraas (ulaan -> nogoon -> nil yagaan).

var gd := {}
var idx := 0              # ph_steps doth bairlal
var steps: Array = []
var beaker: Beaker
var _ph_label: Label
var _row: HBoxContainer
var _chk: Button


class Beaker extends Control:
	var g: Node

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 520)

	func _draw() -> void:
		draw_style_box(UI.box_style(UI.KNOW_BG, 32), Rect2(Vector2.ZERO, size))
		var w := 260.0
		var h := 320.0
		var x0 := size.x / 2 - w / 2
		var y0 := size.y / 2 - h / 2 + 20
		var ph: float = g.ph()
		var lvl: float = 0.45 + 0.02 * g.idx
		var liquid := Rect2(x0 + 8, y0 + h * (1 - lvl), w - 16, h * lvl - 8)
		draw_rect(liquid, ph_color(ph))
		# shil
		draw_line(Vector2(x0, y0), Vector2(x0, y0 + h), Color("#4a525c"), 6)
		draw_line(Vector2(x0 + w, y0), Vector2(x0 + w, y0 + h), Color("#4a525c"), 6)
		draw_line(Vector2(x0, y0 + h), Vector2(x0 + w, y0 + h), Color("#4a525c"), 6)
		for i in 4:
			var yy := y0 + h - (i + 1) * h / 5.0
			draw_line(Vector2(x0, yy), Vector2(x0 + 30, yy), Color("#8a9098"), 3)
		# pH-iin shkal (doodoh tal)
		var sx := 40.0
		var sw := size.x - 80
		for i in 14:
			draw_rect(Rect2(sx + i * sw / 14.0, size.y - 52, sw / 14.0 + 1, 22), ph_color(i + 0.5))
		var mx := sx + clampf(ph / 14.0, 0, 1) * sw
		draw_colored_polygon(PackedVector2Array([Vector2(mx, size.y - 56), Vector2(mx - 12, size.y - 76), Vector2(mx + 12, size.y - 76)]), Color("#1d2733"))

	static func ph_color(ph: float) -> Color:
		var stops := [[1, "#e0342f"], [4, "#f39c26"], [6, "#f2d22e"], [7, "#3fbf4a"], [8, "#2aa88f"], [10, "#2f6fde"], [13, "#7b3fb5"]]
		if ph <= stops[0][0]:
			return Color(stops[0][1])
		for i in range(stops.size() - 1):
			var a: Array = stops[i]
			var b: Array = stops[i + 1]
			if ph <= b[0]:
				return Color(a[1]).lerp(Color(b[1]), (ph - a[0]) / float(b[0] - a[0]))
		return Color(stops[-1][1])


func ph() -> float:
	return float(steps[idx])


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	steps = gd.get("ph_steps", [2, 2.5, 3, 4, 6, 7, 9, 11, 12])
	idx = 0
	var task := UI.card(UI.KNOW_BG, 32)
	task.add_child(UI.label(str(gd.get("task", "Колбонд давсны хүчил байна. Шүлт дусааж уусмалыг саармаг (ногоон) болго.")), 28, UI.INK, 800))
	body.add_child(task)
	beaker = Beaker.new()
	beaker.g = self
	beaker.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(beaker)
	_ph_label = UI.label("", 26, UI.QUIET, 800)
	tray_box.add_child(_ph_label)
	tray_box.move_child(_ph_label, 1)
	_row = UI.hbox(12)
	for it in [["+ Шүлт (NaOH)", 1], ["+ Хүчил (HCl)", -1]]:
		var b := UI.ghost(it[0], 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 100
		var d: int = it[1]
		b.pressed.connect(func(): _drop(d))
		_row.add_child(b)
	tray_box.add_child(_row)
	tray_box.move_child(_row, 2)
	_chk = UI.primary("Шалгах")
	_chk.pressed.connect(_check)
	tray_box.add_child(_chk)
	tray_box.move_child(_chk, 3)
	_update()


func _drop(d: int) -> void:
	idx = clampi(idx + d, 0, steps.size() - 1)
	_update()


func _update() -> void:
	_ph_label.text = "Одоогийн өнгө: %s" % _ph_word(ph())
	beaker.queue_redraw()


func _ph_word(p: float) -> String:
	if p < 6.5:
		return "хүчиллэг (улаан, шар)"
	if p <= 7.5:
		return "саармаг (ногоон)"
	return "шүлтлэг (цэнхэр, ягаан)"


func _check() -> void:
	if absf(ph() - float(gd.get("target", 7))) < 0.01:
		step_done("Уусмал саармаг боллоо. Хүчил ба шүлт бие биеэ саармагжууллаа.")
		_row.visible = false
		_chk.visible = false
		var q: Dictionary = gd.get("question", {})
		ask_question(str(q.get("text", "Саармагжих урвалын үр дүнд юу үүсэх вэ?")), q.get("options", ["Давс ба ус", "Устөрөгч ба хүчилтөрөгч", "Хүчил ба шүлт"]),
			int(q.get("answer", 0)), str(q.get("explanation", "HCl + NaOH → NaCl + H₂O: давс ба ус үүснэ.")), add_finish_button)
	elif ph() > float(gd.get("target", 7)):
		mistake("Хэт их шүлт нэмчихлээ, уусмал шүлтлэг болсон. Хүчил дусааж буцаа.")
	else:
		mistake("Өнгө хараахан ногоон болоогүй. Уусмал хүчиллэг хэвээр байна.")


func step_hints() -> Array:
	return gd.get("hints", [])
