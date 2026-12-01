extends MiniGame
## Matematik: "Toonii shuluun deer bairluul" togloom.
## √10 geh met toog shuluun deer darj bairluulna. Zuv bairlal +- tolerance dotor bol zuv.
## Buruu bol "ih / baga baina" gej chigluulne. Too bur = neg alham.

var gd := {}
var targets: Array = []
var ti := 0
var guess := -1.0
var line: NumLine
var _tlabel: Label
var _ok_btn: Button


class NumLine extends Control:
	var g: Node

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 360)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func x_of(v: float) -> float:
		var lo: float = g.gd.get("min", 0)
		var hi: float = g.gd.get("max", 5)
		return 50 + (v - lo) / (hi - lo) * (size.x - 100)

	func v_of(x: float) -> float:
		var lo: float = g.gd.get("min", 0)
		var hi: float = g.gd.get("max", 5)
		return lo + clampf((x - 50) / (size.x - 100), 0, 1) * (hi - lo)

	func _draw() -> void:
		draw_style_box(UI.box_style(UI.KNOW_BG, 32), Rect2(Vector2.ZERO, size))
		var y := size.y * 0.55
		var lo: float = g.gd.get("min", 0)
		var hi: float = g.gd.get("max", 5)
		var stp: float = g.gd.get("step", 0.5)
		draw_line(Vector2(40, y), Vector2(size.x - 40, y), Color("#1d2733"), 5)
		var v := lo
		while v <= hi + 0.0001:
			var whole := absf(v - round(v)) < 0.001
			var x := x_of(v)
			draw_line(Vector2(x, y - (22 if whole else 12)), Vector2(x, y + (22 if whole else 12)), Color("#1d2733"), 4 if whole else 2)
			if whole:
				draw_string(UI.font(900), Vector2(x - 20, y + 62), str(int(round(v))), HORIZONTAL_ALIGNMENT_CENTER, 40, 32, Color("#1d2733"))
			v += stp
		# ali hediin bairluulsan toonuud
		for i in g.ti:
			var t: Dictionary = g.targets[i]
			var tx := x_of(float(t["value"]))
			draw_circle(Vector2(tx, y), 12, UI.GREEN)
			draw_string(UI.font(900), Vector2(tx - 50, y - 40), str(t["label"]), HORIZONTAL_ALIGNMENT_CENTER, 100, 26, UI.GREEN)
		if g.guess >= 0:
			var gx := x_of(g.guess)
			draw_colored_polygon(PackedVector2Array([Vector2(gx, y - 8), Vector2(gx - 16, y - 40), Vector2(gx + 16, y - 40)]), UI.BLUE)

	func _gui_input(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
			g.guess = v_of(ev.position.x)
			queue_redraw()


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	targets = gd.get("targets", [])
	var task := UI.card(UI.KNOW_BG, 32)
	task.add_child(UI.label(str(gd.get("task", "Тоог тооны шулуун дээр зөв байрлуул. Шулуун дээр дарж сумаа тавина.")), 28, UI.INK, 800))
	body.add_child(task)
	_tlabel = UI.label("", 64, UI.INK, 900)
	_tlabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_tlabel)
	line = NumLine.new()
	line.g = self
	body.add_child(line)
	body.add_child(UI.spacer())
	_ok_btn = UI.primary("Шалгах")
	_ok_btn.pressed.connect(_check)
	tray_box.add_child(_ok_btn)
	tray_box.move_child(_ok_btn, 1)
	_next_target()


func _next_target() -> void:
	guess = -1.0
	_tlabel.text = str(targets[ti]["label"])
	begin_step()
	line.queue_redraw()


func _check() -> void:
	if guess < 0:
		main.toast("Эхлээд шулуун дээр дарж байрлуул.")
		return
	var t: Dictionary = targets[ti]
	var v := float(t["value"])
	var tol := float(gd.get("tolerance", 0.15))
	if absf(guess - v) <= tol:
		step_done(str(t.get("explanation", "%s ≈ %.2f" % [t["label"], v])))
		ti += 1
		line.queue_redraw()
		if ti < targets.size():
			_next_target()
		else:
			_ok_btn.visible = false
			_tlabel.text = "Бүгдийг байрлууллаа!"
			add_finish_button()
	else:
		mistake("Арай %s байна. Хоёр бүхэл тооны хооронд байгааг бодоорой." % ("их" if guess > v else "бага"))


func step_hints() -> Array:
	return targets[ti].get("hints", []) if ti < targets.size() else []


func step_difficulty() -> int:
	return int(targets[ti].get("difficulty", 1)) if ti < targets.size() else 1
