class_name WorldMap
extends Control
## Gazriin zurag (M). Bodit 3D yertontsiig deereesh NEG UDAA zurj (ortho kamer) zurag bolgono,
## deer ni gazruud, dugaartai station-uud, toglogchiin bairlal (amid), "udahgui" araluud.
## Gazar songoh -> "Зам заах" (altan bagana + sum) esvel "Шууд очих" (teleport).

const CENTER := Vector3(-28, 0, -46)   # zurgiin tov (delhiin koordinat)
const SPAN := 200.0                    # zurgiin orgon (m)
const TEX := 1024
const BASE := 540.0                    # delgets deerh hemjee (zoom = 1)
const FUTURE := [
	["Математикийн арал", "Тоо, хэмжээ, оньсого · портал (төлөвлөсөн)"],
	["Шидийн арал", "Од, манан, ид шидийн амьтад · портал (төлөвлөсөн)"],
	["Адал явдлын арал", "Агуй, эрдэнэс, хүрхрээ · нисдэг тэрэг (төлөвлөсөн)"],
]

var screen: Node
var zoom := 1.0
var _vp: SubViewport
var _scroll: ScrollContainer
var _frame: Control
var _img: TextureRect
var _player_dot: Control
var _info: VBoxContainer
var _sel := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.06, 0.12, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 20)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 28
	root.offset_right = -28
	root.offset_top = 132
	root.offset_bottom = -24
	add_child(root)

	# zuun: zurag
	var mapcard := UI.glass(28)
	mapcard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(mapcard)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(BASE, BASE)
	mapcard.add_child(_scroll)
	_frame = Control.new()
	_scroll.add_child(_frame)
	_img = TextureRect.new()
	_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.add_child(_img)

	# baruun: garchig, zoom, songoson gazar, udahgui araluud
	var side := UI.vbox(12)
	side.custom_minimum_size = Vector2(380, 0)
	root.add_child(side)
	side.add_child(UI.label("Газрын зураг", 36, Color.WHITE, 900))
	side.add_child(UI.label("Газар эсвэл станц дээр дар.", 22, UI.ON_GLASS_SUB, 700))
	var zr := HBoxContainer.new()
	zr.add_theme_constant_override("separation", 10)
	side.add_child(zr)
	for z in [["−", -0.4], ["+", 0.4]]:
		var b := UI.glass_button(z[0], 34)
		b.custom_minimum_size = Vector2(96, 72)
		b.pressed.connect(func(): set_zoom(zoom + z[1]))
		zr.add_child(b)
	var close := UI.glass_button("Хаах · M", 24)
	close.custom_minimum_size = Vector2(150, 72)
	close.pressed.connect(close_map)
	zr.add_child(close)
	_info = UI.vbox(10)
	side.add_child(_info)
	side.add_child(UI.label("Бусад арлууд", 26, Color.WHITE, 900))
	for f in FUTURE:
		var p := UI.glass(20)
		var v := UI.vbox(2)
		p.add_child(v)
		v.add_child(UI.label("• " + f[0] + " · удахгүй", 22, Color("#c9d2de"), 800))
		v.add_child(UI.label(f[1], 18, UI.ON_GLASS_SUB, 700))
		side.add_child(p)

	_render_map()
	_build_markers()
	set_zoom(1.0)


func open() -> void:
	visible = true
	_select({})


func close_map() -> void:
	visible = false
	AudioManager.play("close", -12.0)


func _unhandled_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and (ev.physical_keycode == KEY_M or ev.physical_keycode == KEY_ESCAPE):
		close_map()
		get_viewport().set_input_as_handled()


## Deereesh neg udaa render hiine (3D yertontsiig hamtdaa ashiglana - nemelt achaalal baihgui)
func _render_map() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(TEX, TEX)
	_vp.world_3d = screen.scene.get_world_3d()   # own_world_3d bol vp.world_3d null baidag
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = SPAN
	cam.far = 600
	_vp.add_child(cam)
	cam.look_at_from_position(CENTER + Vector3(0, 260, 0), CENTER, Vector3(0, 0, -1))
	cam.current = true
	_img.texture = _vp.get_texture()
	# 10 kadr zurj ehleed zogsoono (dahiad zurahgui - gvitsetgel)
	for i in 10:
		await get_tree().process_frame
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED


func to_map(p: Vector3) -> Vector2:
	var u := (p.x - CENTER.x) / SPAN + 0.5
	var v := (p.z - CENTER.z) / SPAN + 0.5
	return Vector2(u, v) * BASE * zoom


func set_zoom(z: float) -> void:
	zoom = clampf(z, 1.0, 2.6)
	_frame.custom_minimum_size = Vector2.ONE * BASE * zoom
	_img.size = Vector2.ONE * BASE * zoom
	for m in _frame.get_children():
		if m.has_meta("world"):
			m.position = to_map(m.get_meta("world")) - m.size / 2
			if m.has_meta("place"):
				m.position.y -= 34   # gazriin neriig stantsiin dugaarnaas deesh zailuulna


func _build_markers() -> void:
	for pl in screen.PLACES:
		var b := UI.pill(Color(1, 1, 1, 0.85), 14)
		var l := UI.label(pl[0], 15, UI.INK, 900, false)
		b.add_child(l)
		b.set_meta("world", pl[1])
		b.set_meta("place", true)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _select({"name": pl[0], "pos": pl[1]}))
		_frame.add_child(b)
		b.reset_size()
	var stations := StationInfo.all()
	for id in stations:
		var nodes: Array = screen.scene.find_children("Station_" + id, "", true, false)
		if nodes.is_empty():
			continue
		var info: Dictionary = stations[id]
		var done: bool = GameState.done_stations.has(id)
		var col := UI.GREEN if done else (UI.GOLD if info.get("status", "") == "ready" else Color("#8d97a5"))
		var b := Button.new()
		b.text = str(int(info.get("number", 0)))
		b.custom_minimum_size = Vector2(34, 34)
		b.add_theme_font_size_override("font_size", 18)
		b.add_theme_stylebox_override("normal", UI.box_style(col, 20))
		b.add_theme_stylebox_override("hover", UI.box_style(col.lightened(0.2), 20))
		b.add_theme_color_override("font_color", Color.WHITE)
		b.set_meta("world", nodes[0].global_position)
		var title := "Станц %d · %s" % [int(info.get("number", 0)), info.get("title", "")]
		var st_note := " (дууссан)" if done else ("" if info.get("status", "") == "ready" else " (удахгүй)")
		b.pressed.connect(func(): _select({"name": title + st_note, "pos": nodes[0].global_position, "station": id}))
		_frame.add_child(b)
		b.reset_size()
	_player_dot = Control.new()
	_player_dot.custom_minimum_size = Vector2(30, 30)
	_player_dot.size = Vector2(30, 30)
	_player_dot.pivot_offset = Vector2(15, 15)
	_player_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_dot.draw.connect(func():
		_player_dot.draw_circle(Vector2(15, 15), 14, Color(0.18, 0.43, 0.87))
		_player_dot.draw_colored_polygon(PackedVector2Array([Vector2(15, 3), Vector2(24, 21), Vector2(15, 16), Vector2(6, 21)]), Color.WHITE))
	_frame.add_child(_player_dot)


func _select(s: Dictionary) -> void:
	_sel = s
	for c in _info.get_children():
		c.queue_free()
	if s.is_empty():
		_info.add_child(UI.label("Чи цэнхэр сумны байрлалд байна.", 22, Color.WHITE, 700))
		return
	AudioManager.play("select", -10.0)
	_info.add_child(UI.label(s["name"], 26, UI.GOLD, 900))
	var go := UI.primary("Зам заах")
	go.custom_minimum_size = Vector2(0, 80)
	go.pressed.connect(func():
		screen.set_objective({"id": s.get("station", ""), "title": s["name"], "pos": s["pos"]})
		close_map())
	_info.add_child(go)
	var tp := UI.glass_button("Шууд очих", 24)
	tp.custom_minimum_size = Vector2(0, 72)
	tp.pressed.connect(func():
		close_map()
		screen.travel_to(_safe_spot(s["pos"])))
	_info.add_child(tp)


## Teleport: station/barilga deer bish, haajiin hajuud
func _safe_spot(p: Vector3) -> Vector3:
	var dir := (Vector3(-21, 0, -46.8) - p)
	dir.y = 0
	if dir.length() < 1.0:
		dir = Vector3(1, 0, 0)
	return p + dir.normalized() * (3.0 if _sel.has("station") else 9.0)


func _process(_d: float) -> void:
	if not visible or _player_dot == null:
		return
	var pl: Node3D = screen.player
	_player_dot.position = to_map(pl.global_position) - Vector2(15, 15)
	var fwd: Vector3 = -pl.camera.global_transform.basis.z
	_player_dot.rotation = atan2(fwd.x, -fwd.z)
