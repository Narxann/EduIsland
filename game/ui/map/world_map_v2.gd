class_name WorldMapV2
extends Control
## Gazryn zurag v2: 3D isometric (togtmol ontsog, ergehgvi), chirj hodolgono, zoom, baruun sidebar.
## Aral songohod sidebar: preview, tanilisuulga, tolov, sudalsan %, bvsvvd, Sudlah / Aral ruu oroh.
## Stants songohod: Zam zaah (zorilgo) / Shuud ochih (teleport) - world3d_screen-iin huuchin funktsuud.

const S := preload("res://ui/theme/ui_style.gd")

## demo review: "Удахгүй" arluud olon bol "duusaagvi togloom" shig sanagdana -> Shidiin, Adal yavdlyn arlyn
## marker-iig hasav. Nuutslag portal (neg nuuts) vldene.
const ISLANDS := [
	# id, ner, icon, bairlal (marker), tolov, tanilisuulga
	["science", "Шинжлэх ухааны арал", "gi/atom", Vector3(-30, 14, -60), "open", "Хөдөлгөөн, дулаан, цахилгааны нууцыг туршилтаар тайлдаг арал. Станц бүр шинэ мэдлэг нээнэ."],
	["academy", "Академи", "gi/stone-tower", Vector3(-12, 12, 0), "open", "Шидтэн суралцагчдын төв. Эндээс бүх арал руу гүүр, портал гардаг."],
	["start", "Эхлэх арал", "gi/compass", Vector3(60, 6, 0), "done", "Аялал эхэлсэн жижиг арал."],
	["math", "Математикийн арал", "gi/abacus", Vector3(-93, 6, -153), "open", "Дүрсийн хууль үйлчилдэг арал. Эхлээд Пифагорын гүүрийг засаж байж орно."],
	["portal", "Нууцлаг портал", "gi/magic-portal", Vector3(-125, 24, -140), "locked", "Хаашаа хөтөлдөгийг хэн ч мэдэхгүй... Бүх арлыг судалсан хүнд нээгдэнэ гэдэг."],
]
const AREA := {
	"Motion & Speed Park": ["Хөдөлгөөн & Хурд", "gi/lightning-helix"],
	"Thermal Science Center": ["Дулааны төв", "gi/lantern-flame"],
	"Electrical Lab": ["Цахилгааны лаб", "gi/rune-stone"],
	"Geometry Dimension": ["Геометрийн хэмжээс", "gi/pencil-ruler"],
	"Pythagoras Bridge": ["Пифагорын гүүр", "gi/abacus"],
}
## Aral bvriin bvsvvd (gazriin zurgiin sidebar)
const ISLAND_AREAS := {
	"science": ["Motion & Speed Park", "Thermal Science Center", "Electrical Lab"],
	"math": ["Pythagoras Bridge", "Geometry Dimension"],
}
const STATION_ZOOM := 130.0   # tvvnees oir bol stantsuudyn dugaar haragdana

var screen: Node
var iso: IsoMap
var _markers: Control
var _side: PanelContainer
var _side_box: VBoxContainer
var _foot: VBoxContainer   # tovchnuud dood tald togtmol (scroll-d orohgvi)
var sel_island := "science"
var sel_station := ""
var _placed: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _build() -> void:
	iso = IsoMap.new(screen.scene.get_world_3d())
	iso.name = "Iso"
	add_child(iso)
	iso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	iso.add_decor(screen.scene)
	iso.zoom = 220.0
	iso.target = Vector3(-10, 0, -55)
	iso.view_changed.connect(_place_markers)
	var vg := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(S.PANEL_DEEP, 0.75))
	g.set_color(1, Color(S.PANEL_DEEP, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	vg.texture = gt
	vg.stretch_mode = TextureRect.STRETCH_SCALE
	vg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vg)
	vg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	vg.offset_bottom = 120
	_markers = Control.new()
	_markers.name = "Markers"
	_markers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_markers)
	_markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# deed zuun: butsah + garchig
	var top := UIB.hbox(12)
	var back := Button.new()
	back.name = "Close"
	back.theme_type_variation = "Ghost"
	back.custom_minimum_size = Vector2(56, 56)
	var bi := UIB.icon("lucide/chevron-left", 28)
	bi.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bi.position -= Vector2(14, 14)
	back.add_child(bi)
	back.pressed.connect(close_map)
	top.add_child(back)
	var tv := UIB.vbox(-2)
	tv.add_child(UIB.label("ЕРТӨНЦИЙН ГАЗРЫН ЗУРАГ", "Overline"))
	tv.add_child(UIB.label("Мэдлэгийн арлууд", "H1"))
	top.add_child(tv)
	UIB.place(self, top, Control.PRESET_TOP_LEFT, Vector2(22, 14))
	# zoom + zaavar
	var zc := UIB.hbox(8)
	for it in [["lucide/plus", 0.8], ["lucide/minus", 1.25]]:
		var zb := Button.new()
		zb.name = "Zoom" + ("In" if it[1] < 1 else "Out")
		zb.theme_type_variation = "Ghost"
		zb.custom_minimum_size = Vector2(56, 56)
		var zi := UIB.icon(it[0], 24)
		zi.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		zi.position -= Vector2(12, 12)
		zb.add_child(zi)
		var f: float = it[1]
		zb.pressed.connect(func(): iso.zoom_by(f))
		zc.add_child(zb)
	zc.add_child(UIB.chip("lucide/move", "Чирж хөдөлгөх · хоёр хуруугаар томруулах", S.IVORY_DIM, "GlassThin", "Caption"))
	UIB.place(self, zc, Control.PRESET_BOTTOM_LEFT, Vector2(22, -20))
	# sidebar
	_side = UIB.panel("Glass")
	_side.name = "Sidebar"
	_side.custom_minimum_size = Vector2(400, 0)
	# ondor bish delgets deer ch bagtahaar scroll dotor
	var col := UIB.vbox(10)
	_side.add_child(col)
	var ssc := ScrollContainer.new()
	ssc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ssc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(ssc)
	_foot = UIB.vbox(8)
	col.add_child(_foot)
	_side_box = UIB.vbox(10)
	_side_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ssc.add_child(_side_box)
	UIB.place(self, _side, Control.PRESET_RIGHT_WIDE, Vector2(-18, 0))
	_side.offset_top = 14
	_side.offset_bottom = -14


func open() -> void:
	if iso == null:
		_build()
	visible = true
	screen.player.controls_locked = true
	if screen.main:
		screen.main.set_chrome(false)
	_show_island(sel_island)
	_place_markers.call_deferred()


func close_map() -> void:
	visible = false
	screen.player.controls_locked = false
	if screen.main:
		screen.main.set_chrome(true)
	AudioManager.play("close", -10.0)


func _unhandled_input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode in [KEY_M, KEY_ESCAPE]:
		close_map()
		get_viewport().set_input_as_handled()


# ---------- markeruud ----------

func _place_markers() -> void:
	if _markers == null or not is_inside_tree():
		return
	for c in _markers.get_children():
		c.queue_free()
	_placed.clear()
	var close_in := iso.zoom < STATION_ZOOM
	for isl in ISLANDS:
		if close_in and isl[0] == "science":
			continue
		var state: String = "selected" if isl[0] == sel_island and sel_station == "" else isl[4]
		_add_marker(isl[1], isl[2], isl[3], state, func(): _show_island(isl[0]))
	if close_in:
		var stations := StationInfo.all()
		for id in stations:
			var nodes: Array = screen.scene.find_children("Station_" + id, "", true, false)
			if nodes.is_empty():
				continue
			var info: Dictionary = stations[id]
			var st := "done" if GameState.done_stations.has(id) else ("open" if info.get("status", "") == "ready" else "locked")
			if id == sel_station:
				st = "selected"
			var pos: Vector3 = (nodes[0] as Node3D).global_position + Vector3(0, 3, 0)
			_add_marker(str(int(info.get("number", 0))), AREA.get(info.get("area", ""), ["", "gi/compass"])[1], pos, st, func(): _show_station(id), true)


func _add_marker(text: String, ic: String, pos: Vector3, state: String, cb: Callable, small := false) -> void:
	var sp := iso.project(pos)
	if sp.x < -50 or sp.y < -50 or sp.x > size.x + 50 or sp.y > size.y + 50:
		return
	var b := Button.new()
	b.name = "M_" + text
	var bg: Color = S.GOLD if state == "selected" else (Color(S.VIOLET, 0.55) if state == "locked" else Color(S.PANEL, 0.88))
	var sb := S.flat(bg, S.R_PILL, Color(S.IVORY, 0.55) if state == "selected" else Color(S.IVORY, 0.2), 1, 6)
	sb.content_margin_left = 10 if small else 12
	sb.content_margin_right = 12 if small else 14
	if state == "selected":
		sb.shadow_color = Color(S.GOLD, 0.45)
		sb.shadow_size = 12
	for k in ["normal", "pressed"]:
		b.add_theme_stylebox_override(k, sb)
	var hv := sb.duplicate() as StyleBoxFlat
	hv.border_color = S.GOLD
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var fg: Color = S.NAVY if state == "selected" else S.IVORY
	var icol: Color = S.NAVY if state == "selected" else (S.EMERALD if state == "done" else (Color("#d6cdef") if state == "locked" else S.IVORY))
	b.text = text
	b.icon = load("res://assets/ui/icons/%s.svg" % ("lucide/check" if state == "done" and small else ic))
	b.add_theme_constant_override("icon_max_width", 20)
	b.add_theme_color_override("icon_normal_color", icol)
	b.add_theme_color_override("icon_hover_color", icol)
	b.add_theme_color_override("icon_pressed_color", icol)
	b.add_theme_font_override("font", S.font("ui", 700))
	b.add_theme_font_size_override("font_size", 16 if small else 17)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fg)
	b.pressed.connect(func(): AudioManager.play("select", -10.0); cb.call())
	_markers.add_child(b)
	var ms := b.get_combined_minimum_size()
	b.size = ms
	b.position = sp - Vector2(ms.x / 2, ms.y + 6)
	# davhtsal: omno tavisan markertai davhtsval deesh n tvlhene (oir stantsuud 5-8)
	var r := Rect2(b.position, ms).grow(3)
	var moved := true
	var guard := 0
	while moved and guard < 8:
		moved = false
		guard += 1
		for other in _placed:
			if r.intersects(other):
				r.position.y = other.position.y - r.size.y
				moved = true
	b.position = r.position + Vector2(3, 3)
	_placed.append(r)
	if b.position.y + ms.y + 6 < sp.y - 4:
		# tvlhegdsen bol tseg hvrtel nimgen shugam
		var ln := Line2D.new()
		ln.points = PackedVector2Array([sp, Vector2(sp.x, b.position.y + ms.y)])
		ln.width = 1.5
		ln.default_color = Color(S.IVORY, 0.5)
		_markers.add_child(ln)
	# doorh tseg
	var dot := Control.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.position = sp
	var dc: Color = S.GOLD if state == "selected" else icol
	dot.draw.connect(func():
		dot.draw_circle(Vector2.ZERO, 5, dc)
		dot.draw_arc(Vector2.ZERO, 5, 0, TAU, 20, S.NAVY_DEEP, 1.5, true))
	_markers.add_child(dot)


# ---------- sidebar ----------

func _clear_side() -> void:
	for c in _side_box.get_children():
		c.queue_free()
	for c in _foot.get_children():
		c.queue_free()


func _island_info(id: String) -> Array:
	for isl in ISLANDS:
		if isl[0] == id:
			return isl
	return ISLANDS[0]


func _show_island(id: String) -> void:
	sel_island = id
	sel_station = ""
	var isl := _island_info(id)
	_clear_side()
	_side_box.add_child(_preview(isl[3]))
	var locked: bool = isl[4] == "locked"
	var hd := UIB.hbox(8)
	hd.add_child(UIB.label("АРАЛ · " + ("ТҮГЖЭЭТЭЙ" if locked else "НЭЭЛТТЭЙ"), "Overline"))
	hd.add_child(UIB.spacer())
	if id == "science":
		hd.add_child(UIB.chip("gi/atom", "Физик", S.EMERALD, "Chip", "Caption"))
	elif id == "math":
		hd.add_child(UIB.chip("gi/abacus", "Математик", S.KNOW["math"]["col"], "Chip", "Caption"))
	_side_box.add_child(hd)
	_side_box.add_child(UIB.label(isl[1], "H1"))
	_side_box.add_child(UIB.label(isl[5], "Caption", true))
	if ISLAND_AREAS.has(id):
		var stations := StationInfo.all()
		# zovhon ene araliin belen station-uudiig toolno
		var done := 0
		var total := 0
		for sid in StationInfo.ready_ids():
			if ISLAND_AREAS[id].has(stations[sid].get("area", "")):
				total += 1
				if GameState.done_stations.has(sid):
					done += 1
		var ex := UIB.hbox(14)
		ex.add_child(UIB.ring(float(done) / maxf(1, total), S.GOLD, 68))
		var exv := UIB.vbox(2)
		exv.add_child(UIB.label("Нээлттэй станцаас судалсан", "Caption"))
		exv.add_child(UIB.label("%d / %d станц" % [done, total], "Title"))
		ex.add_child(exv)
		_side_box.add_child(ex)
		_side_box.add_child(UIB.rule(S.LINE))
		_side_box.add_child(UIB.label("БҮСҮҮД", "Overline"))
		for area in ISLAND_AREAS[id]:
			_side_box.add_child(_area_row(area, stations))
	elif id == "academy" and screen.academy and screen.academy.museum:
		_side_box.add_child(UIB.rule(S.LINE))
		_side_box.add_child(UIB.label("ДОТОР НЬ", "Overline"))
		var mu: Museum = screen.academy.museum
		_side_box.add_child(_place_row("Музей", "gi/ancient-ruins", "%d / %d үзмэр" % [Museum.seen_ids().size(), Museum.total()], mu.to_world(Museum.MUSEUM_DOOR)))
		_side_box.add_child(_place_row("Номын сан", "gi/spell-book", "Номын санч", mu.to_world(Museum.LIBRARY_DOOR)))
	elif locked:
		var mys := UIB.hbox(10)
		mys.add_child(UIB.icon("gi/padlock", 26, Color("#cfc6ea")))
		mys.add_child(UIB.label("Манан арилахад нээгдэнэ. Одоогийн арлуудаа судлаарай.", "Caption", true))
		(mys.get_child(1) as Label).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side_box.add_child(mys)
	var bs := UIB.hbox(10)
	var a := UIB.button("Судлах", "Ghost", "gi/magnifying-glass")
	a.name = "Explore"
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.disabled = locked
	a.pressed.connect(func(): _explore(isl[3]))
	var b := UIB.button("Удахгүй" if locked else "Арал руу орох", "Ghost" if locked else "Primary", "lucide/lock" if locked else "lucide/chevron-right")
	b.name = "Enter"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.disabled = locked
	b.pressed.connect(func():
		var spawn := {"science": Vector3(-21, 0.3, -40), "academy": Vector3(12, 0.3, 0), "start": Vector3(60, 0.3, 0), "math": Vector3(-93, 0.3, -122)}
		if spawn.has(id):
			screen.travel_to(spawn[id])
		close_map())
	bs.add_child(a)
	bs.add_child(b)
	_foot.add_child(bs)
	_place_markers()


## Akademiin dotorh gazar (muzei, nomiin san): darahad zam zaana
func _place_row(title: String, ic: String, info: String, pos: Vector3) -> Control:
	var b := Button.new()
	b.name = "Place_" + title
	b.theme_type_variation = "Tab"
	b.custom_minimum_size.y = 44
	var h := UIB.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -8
	b.add_child(h)
	var icn := UIB.icon(ic, 24, S.IVORY)
	icn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(icn)
	var l := UIB.label(title, "Body")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var il := UIB.label(info, "Caption")
	il.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(il)
	b.pressed.connect(func():
		screen.set_objective({"id": "place_" + title, "title": "Академи · " + title, "pos": pos})
		close_map())
	return b


func _area_row(area: String, stations: Dictionary) -> Control:
	var ids := []
	var done := 0
	var ready := false
	var practice := false   # 3D belen bish ch lab dasgaltai (Dulaany tov) -> "Дасгал" gej neelttei haruulna
	for sid in stations:
		if stations[sid].get("area", "") == area:
			ids.append(sid)
			if GameState.done_stations.has(sid):
				done += 1
			if stations[sid].get("status", "") == "ready":
				ready = true
			if stations[sid].has("practice"):
				practice = true
	ids.sort_custom(func(x, y): return int(stations[x]["number"]) < int(stations[y]["number"]))
	var b := Button.new()
	b.name = "Area_" + area.replace(" ", "_")
	b.theme_type_variation = "Tab"
	b.custom_minimum_size.y = 44
	var h := UIB.hbox(10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 8
	h.offset_right = -8
	b.add_child(h)
	var all_done: bool = done == ids.size() and ids.size() > 0
	var col: Color = S.EMERALD if all_done else (S.IVORY if ready else Color(S.IVORY, 0.4))
	var ic := UIB.icon(AREA[area][1], 24, col)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ic)
	var l := UIB.label(AREA[area][0], "Body")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not ready and not practice:
		l.add_theme_color_override("font_color", Color(S.IVORY, 0.45))
	h.add_child(l)
	if not ready and not practice:
		var lk := UIB.icon("lucide/lock", 16, Color(S.IVORY, 0.4))
		lk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(lk)
	var stl := UIB.label("%d / %d" % [done, ids.size()] if ready else ("Лаб дасгал" if practice else "Удахгүй"), "Caption")
	stl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if all_done:
		stl.add_theme_color_override("font_color", S.EMERALD)
	h.add_child(stl)
	b.disabled = not ready and not practice
	b.pressed.connect(func():
		if not ready and not ids.is_empty():
			_show_station(ids[0])
			return
		for sid in ids:
			if not GameState.done_stations.has(sid) and stations[sid].get("status", "") == "ready":
				_show_station(sid)
				return
		_show_station(ids[0]))
	return b


func _show_station(id: String) -> void:
	sel_station = id
	var info := StationInfo.get_info(id)
	var nodes: Array = screen.scene.find_children("Station_" + id, "", true, false)
	var pos: Vector3 = (nodes[0] as Node3D).global_position if not nodes.is_empty() else Vector3.ZERO
	_clear_side()
	_side_box.add_child(_preview(pos + Vector3(0, 2, 0), 70.0))
	var area: Array = AREA.get(info.get("area", ""), ["", "gi/compass"])
	var hd := UIB.hbox(8)
	hd.add_child(UIB.icon(area[1], 22, S.GOLD))
	hd.add_child(UIB.label(str(area[0]).to_upper() + " · СТАНЦ %d" % int(info.get("number", 0)), "Overline"))
	_side_box.add_child(hd)
	_side_box.add_child(UIB.label(info.get("title", ""), "H1"))
	_side_box.add_child(UIB.label("Зорилго: " + str(info.get("objective", "")), "Caption", true))
	var done := GameState.done_stations.has(id)
	var ready: bool = info.get("status", "") == "ready"
	var prac: bool = not ready and info.has("practice")
	var st := UIB.chip("lucide/check" if done else ("gi/compass" if ready else ("gi/quill-ink" if prac else "lucide/lock")), "Дууссан" if done else ("Нээлттэй" if ready else ("Лаб дасгалаар нээлттэй" if prac else "Удахгүй")), S.EMERALD if done else (S.GOLD if ready or prac else S.IVORY_DIM), "Chip", "Caption")
	_side_box.add_child(st)
	if not nodes.is_empty() and screen.player:
		var d: float = Vector2(pos.x - screen.player.global_position.x, pos.z - screen.player.global_position.z).length()
		_side_box.add_child(UIB.label("Чамаас %d м зайтай" % int(d), "Caption"))
	var back := UIB.button("Арал руу буцах", "Tab", "lucide/chevron-left")
	back.pressed.connect(func(): _show_island(sel_island))
	_foot.add_child(back)
	var bs := UIB.hbox(10)
	var guide := UIB.button("Зам заах", "Ghost", "gi/compass")
	guide.name = "Guide"
	guide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide.disabled = nodes.is_empty()
	guide.pressed.connect(func():
		screen.set_objective({"id": id, "title": "Станц %d · %s" % [int(info.get("number", 0)), info.get("title", "")], "pos": pos})
		close_map())
	var go := UIB.button("Шууд очих", "Primary", "lucide/chevron-right")
	go.name = "Travel"
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	go.disabled = nodes.is_empty()
	go.pressed.connect(func():
		# demo review: (2.5,0,2.5) tseg naluu/shat dotor taardag bsan -> aygui gazar
		screen.travel_to_station(nodes[0])
		close_map())
	bs.add_child(guide)
	bs.add_child(go)
	_foot.add_child(bs)
	_place_markers()


## Preview: map-iin render-ees songoson gazryg taslana (nemelt render baihgvi -> hongon)
func _preview(focus: Vector3, span := 0.0) -> Control:
	var prev := PanelContainer.new()
	prev.name = "Preview"
	prev.add_theme_stylebox_override("panel", S.flat(S.NAVY_DEEP, S.R_S, Color(S.GOLD, 0.45), 1, 0))
	prev.custom_minimum_size = Vector2(0, 110)
	prev.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var at := AtlasTexture.new()
	at.atlas = iso.vp.get_texture()
	var c := iso.project(focus) * (Vector2(iso.vp.size) / iso.size) if iso.size.x > 0 else Vector2(640, 360)
	var w := 440.0 if span == 0.0 else 300.0
	at.region = Rect2(c - Vector2(w / 2, w * 0.2), Vector2(w, w * 0.4))
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	prev.add_child(tr)
	return prev


func _explore(pos: Vector3) -> void:
	# arald oirtoj tomruulna -> stantsuudyn dugaar haragdana
	var tw := create_tween()
	var from_t := iso.target
	var from_z := iso.zoom
	var to_t := Vector3(pos.x + 10, 0, pos.z - 10)
	tw.tween_method(func(k: float):
		iso.target = from_t.lerp(to_t, k)
		iso.zoom = lerpf(from_z, 105.0, k)
		iso._update_cam(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)


## Test-d: zoom (huuchin WorldMap-tai ijil ner)
func set_zoom(z: float) -> void:
	iso.zoom = clampf(220.0 / z, IsoMap.ZOOM_MIN, IsoMap.ZOOM_MAX)
	iso._update_cam()
