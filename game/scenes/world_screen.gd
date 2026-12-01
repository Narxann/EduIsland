extends Control
## Delhii: 4 aral. Aral ehendee saaral, uruu duusgah tusam ungu ni sergene.
## Odoohondoo 2D dugui placeholder. Daraa ni prototype-iin 3D araluudaar (Godot 3D) solino.
## Dood sheet: "Urgeljluuleh -> Fizikiin aral · 3 / 16 uruu" + [Oroh]

var main: Node
var args := {}

# aral buriin tuv (720 x ~1000 talbai deer, hoorondoo hol, prototype shig)
const POS := [Vector2(0.30, 0.20), Vector2(0.70, 0.36), Vector2(0.30, 0.54), Vector2(0.70, 0.70)]


func _ready() -> void:
	var p := GameState.profile()
	main.set_top("EduIsland", "8-р анги · 4 арал · %s" % main.sync_text())

	var area := Control.new()
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(area)
	await get_tree().process_frame
	var sz := size
	for i in ContentLoader.islands.size():
		var isl: Dictionary = ContentLoader.islands[i]
		var c: Vector2 = POS[i % POS.size()] * sz
		area.add_child(_island(isl, c))

	# dood sheet
	var subj: String = GameState.last_subject
	var isl := ContentLoader.get_island(subj)
	var total := ContentLoader.total_rooms(subj)
	_sheet("Үргэлжлүүлэх", "%s · %d / %d өрөө" % [isl.get("title", subj), GameState.done_count(subj), total],
		"Орох", func(): main.show_screen("island3d", {"subject": subj}))


func _island(isl: Dictionary, center: Vector2) -> Control:
	var total: int = max(1, ContentLoader.total_rooms(isl["id"]))
	var done: int = GameState.done_count(isl["id"])
	var f := float(done) / total
	var gray := Color("#9ea4aa")
	var col: Color = gray.lerp(Color(isl["color"]), 0.15 + 0.85 * f)

	var box := Control.new()
	box.size = Vector2(280, 250)
	box.position = center - box.size / 2

	# aral: deer nogoon tal, door chuluun ul (placeholder)
	var rock := Panel.new()
	rock.add_theme_stylebox_override("panel", UI.box_style(gray.darkened(0.25).lerp(Color("#87593a"), f), 120))
	rock.size = Vector2(230, 140)
	rock.position = Vector2(25, 110)
	box.add_child(rock)
	var top := Button.new()
	top.size = Vector2(280, 170)
	top.position = Vector2(0, 50)
	var sb := UI.box_style(gray.lerp(Color("#5ea443"), 0.15 + 0.85 * f), 90, col, 10)
	for st in ["normal", "hover", "focus", "pressed"]:
		top.add_theme_stylebox_override(st, sb)
	top.pressed.connect(func(): main.show_screen("island3d", {"subject": isl["id"]}))
	box.add_child(top)

	# deerh label (prototype-iin .lab.subj)
	var lab := UI.pill(Color.WHITE, 24)
	var lv := UI.vbox(0)
	var n := UI.label(isl["name"], 30, UI.INK, 900, false)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var s := UI.label("%d / %d өрөө" % [done, ContentLoader.total_rooms(isl["id"])], 22, UI.QUIET, 700, false)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(n)
	lv.add_child(s)
	lab.add_child(lv)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lab)
	lab.position = Vector2(40, 0)
	lab.custom_minimum_size = Vector2(200, 0)
	return box


func _sheet(k: String, title: String, btn: String, cb: Callable) -> void:
	var m := UI.margin(24, 0, 24, 24)
	add_child(m)
	var v := UI.vbox()
	m.add_child(v)
	v.add_child(UI.spacer())
	var c := UI.card()
	v.add_child(c)
	var h := UI.hbox(20)
	c.add_child(h)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(UI.label(k, 24, UI.QUIET, 800))
	t.add_child(UI.label(title, 32, UI.INK, 900))
	h.add_child(t)
	var b := UI.primary(btn)
	b.custom_minimum_size.x = 200
	b.pressed.connect(cb)
	h.add_child(b)
