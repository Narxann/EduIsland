extends MiniGame
## Medeelel zui: "Robotiig programchil" togloom.
## Blok (Uragsh, Zuun ergeh, Baruun ergeh)-uudaar programm zohiogood "Ajilluulah" dar.
## Robot odond hurvel tuhain shat duusna. game_data.levels = shatuud (alham bur = neg shat).
## Huuchin utsand: tor ni _draw()-oor, animation ni Timer-eer.

const DIRS := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]   # deesh, baruun, doosh, zuun
const ARROW := ["↑", "→", "↓", "←"]

var gd := {}
var levels: Array = []
var li := 0
var program: Array = []
var pos := Vector2i.ZERO
var dir := 1
var running := false
var grid: Grid
var _prog_label: Label
var _blocks: HBoxContainer
var _ctrl: HBoxContainer


class Grid extends Control:
	var g: Node

	func _ready() -> void:
		custom_minimum_size = Vector2(0, 520)

	func _draw() -> void:
		draw_style_box(UI.box_style(Color("#0f2236"), 32), Rect2(Vector2.ZERO, size))
		var lv: Dictionary = g.levels[g.li]
		var cols: int = lv["w"]
		var rows: int = lv["h"]
		var cell: float = min((size.x - 60) / cols, (size.y - 60) / rows)
		var o := Vector2((size.x - cell * cols) / 2, (size.y - cell * rows) / 2)
		for y in rows:
			for x in cols:
				var r := Rect2(o + Vector2(x, y) * cell + Vector2(3, 3), Vector2(cell - 6, cell - 6))
				var wall: bool = lv.get("walls", []).has([x, y])
				draw_rect(r, Color("#3d4a5c") if wall else Color("#1c3550"))
		var gpos: Array = lv["goal"]
		var gc := o + (Vector2(gpos[0], gpos[1]) + Vector2(0.5, 0.5)) * cell
		draw_string(UI.font(900), gc + Vector2(-cell * 0.3, cell * 0.22), "★", HORIZONTAL_ALIGNMENT_CENTER, cell * 0.6, int(cell * 0.6), Color("#ffd34d"))
		var rc := o + (Vector2(g.pos) + Vector2(0.5, 0.5)) * cell
		draw_circle(rc, cell * 0.34, Color("#5df2ff"))
		var d: Vector2 = Vector2(DIRS[g.dir])
		draw_line(rc, rc + d * cell * 0.3, Color("#0f2236"), 6)
		draw_circle(rc + d * cell * 0.3, 6, Color("#0f2236"))


func _build(_area: VBoxContainer) -> void:
	gd = data.get("game_data", {})
	levels = gd.get("levels", [])
	var task := UI.card(UI.KNOW_BG, 32)
	task.add_child(UI.label(str(gd.get("task", "Блокуудаар программ зохиож роботыг од руу хүргэ.")), 28, UI.INK, 800))
	body.add_child(task)
	grid = Grid.new()
	grid.g = self
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(grid)

	_prog_label = UI.label("", 28, UI.INK, 900)
	tray_box.add_child(_prog_label)
	tray_box.move_child(_prog_label, 1)
	_blocks = UI.hbox(10)
	for b_ in [["↑ Урагш", "F"], ["↺ Зүүн", "L"], ["↻ Баруун", "R"]]:
		var b := UI.ghost(b_[0], 26)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 96
		var code: String = b_[1]
		b.pressed.connect(func(): _add(code))
		_blocks.add_child(b)
	tray_box.add_child(_blocks)
	tray_box.move_child(_blocks, 2)
	_ctrl = UI.hbox(10)
	var del := UI.ghost("Устгах", 26)
	del.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	del.pressed.connect(func(): if not running and not program.is_empty(): program.pop_back(); _refresh())
	_ctrl.add_child(del)
	var run := UI.primary("Ажиллуулах")
	run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run.pressed.connect(_run)
	_ctrl.add_child(run)
	tray_box.add_child(_ctrl)
	tray_box.move_child(_ctrl, 3)
	_start_level()


func _start_level() -> void:
	var lv: Dictionary = levels[li]
	pos = Vector2i(lv["start"][0], lv["start"][1])
	dir = int(lv.get("dir", 1))
	program = []
	begin_step()
	_refresh()


func _add(code: String) -> void:
	if running:
		return
	if program.size() >= int(levels[li].get("max_blocks", 12)):
		main.toast("Блокийн дээд хэмжээнд хүрлээ.")
		return
	program.append(code)
	_refresh()


func _refresh() -> void:
	var names := {"F": "↑", "L": "↺", "R": "↻"}
	var txt := " ".join(program.map(func(c): return names[c]))
	_prog_label.text = "Шат %d/%d · Программ: %s" % [li + 1, levels.size(), txt if txt != "" else "(хоосон)"]
	grid.queue_redraw()


func _run() -> void:
	if running or program.is_empty():
		return
	running = true
	var lv: Dictionary = levels[li]
	pos = Vector2i(lv["start"][0], lv["start"][1])
	dir = int(lv.get("dir", 1))
	grid.queue_redraw()
	for code in program:
		await get_tree().create_timer(0.35).timeout
		if not is_inside_tree():
			return
		if code == "L":
			dir = (dir + 3) % 4
		elif code == "R":
			dir = (dir + 1) % 4
		else:
			var np: Vector2i = pos + DIRS[dir]
			if np.x < 0 or np.y < 0 or np.x >= int(lv["w"]) or np.y >= int(lv["h"]) or lv.get("walls", []).has([np.x, np.y]):
				grid.queue_redraw()
				running = false
				mistake("Робот хана мөргөлөө. Программаа шалгаад дахин оролдоорой.")
				_reset_robot()
				return
			pos = np
		grid.queue_redraw()
	running = false
	if pos == Vector2i(lv["goal"][0], lv["goal"][1]):
		step_done("Робот од руу хүрлээ! %d блок ашигласан." % program.size())
		li += 1
		if li < levels.size():
			await get_tree().create_timer(0.8).timeout
			_start_level()
		else:
			_blocks.visible = false
			_ctrl.visible = false
			add_finish_button()
	else:
		mistake("Робот од руу хүрсэнгүй. Хаана зогссоныг хараад программаа засаарай.")
		_reset_robot()


func _reset_robot() -> void:
	await get_tree().create_timer(0.6).timeout
	if not is_inside_tree():
		return
	var lv: Dictionary = levels[li]
	pos = Vector2i(lv["start"][0], lv["start"][1])
	dir = int(lv.get("dir", 1))
	grid.queue_redraw()


func step_hints() -> Array:
	return levels[li].get("hints", gd.get("hints", [])) if li < levels.size() else []


func step_difficulty() -> int:
	return int(levels[li].get("difficulty", 1)) if li < levels.size() else 1
