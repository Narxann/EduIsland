extends Control
## Undsen scene. Prototype-iin butets:
##   deed bar: [<-] [garchig] [coin] [≡]
##   dund: solidog delgets (profile / world / island3d / lab / room / island=jagsaalt)
##   deer ni: toast, menu
## Delgets solih: main.show_screen("island", {"subject": "physics"})

const SCREENS := {
	"profile": preload("res://scenes/profile_screen.gd"),
	"world3d": preload("res://world3d/world3d_screen.gd"),   # hevtee 3D ertonts (Akademi + Science District)
	# UI v2 (2026-12-12) shine delgetsvvd
	"journal": preload("res://ui/screens/journal_screen.gd"),
	"character": preload("res://ui/screens/character_screen.gd"),
	"inventory": preload("res://ui/screens/inventory_screen.gd"),
	"progress": preload("res://ui/screens/progress_screen.gd"),
	"settings": preload("res://ui/screens/settings_screen.gd"),
	# Teacher Web v2 (Phase 3): bagshiin daalgavar
	"assignments": preload("res://ui/screens/assignments_screen.gd"),
}
## Zuun rail + status haragdah delgetsvvd (bvten orgontoi, 760 bagana bish)
const RAIL_SCREENS := ["world3d", "journal", "assignments", "character", "inventory", "progress", "settings"]
const RAIL_ID := {"journal": "journal", "assignments": "assignments", "character": "character", "inventory": "inventory", "progress": "progress", "settings": "settings"}
# 3D delgets deed bariin ard hurtel durgene (v2: HUD 3D deer davhtsana)
const FULL_BLEED := ["world3d"]
## Navigatsi (2026-12-11): BUH 3D = B-iin ertonts (world3d). A-iin 3D delgetsuud (delhii zurag,
## aral, lab) urgalaas hasagdsan: tednii ruu ochih buh duudlaga hub (world3d) ruu ochno.
## A-iin huuchin 3D delgetsuud 2026-12-15-d ustgagdsan (git tuuhend bii). "legacy": true odoo zuvhun
## "room"-d: 3D station-tai uruug A-iin minigame-eer neene (test).
const ROUTES := {"world": "world3d", "island3d": "world3d", "lab": "world3d", "avatar": "character", "island": "journal"}
const COLUMN_W := 760   # 2D delgets (profile, dasgal, delguur) hevtee delgets deer tovd ene orgontei
const TOP_H := 84
const TEACHER_WEB_URL := "https://eduisland-teacher.vercel.app"   # deploy hiisnii daraa solino

var _content: Control
var _back: Button
var _t1: Label
var _t2: Label
var _coins: Label
var _menu: PanelContainer
var _toast: PanelContainer
var _toast_label: Label
var _toast_timer: Timer
var _back_cb: Callable
var current := ""
var rail: NavRail
var _topbar: Control
var _topgrad: Control
var status: StatusBar
var _logo: TextureRect


func _ready() -> void:
	theme = load("res://ui/theme/eduisland_theme.tres")
	add_child(_sky())

	SyncManager.enrollment_changed.connect(_on_enrollment)
	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	# deed bar-iin ard zoolon navy gradient (3D ertonts deer tekst unshigdana)
	var tg := TextureRect.new()
	var g2 := Gradient.new()
	g2.set_color(0, Color(UIStyle.NAVY_DEEP, 0.6))
	g2.set_color(1, Color(UIStyle.NAVY_DEEP, 0.0))
	var gt2 := GradientTexture2D.new()
	gt2.gradient = g2
	gt2.fill_to = Vector2(0, 1)
	gt2.width = 4
	gt2.height = 64
	tg.texture = gt2
	tg.stretch_mode = TextureRect.STRETCH_SCALE
	tg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tg.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tg.offset_bottom = 110
	add_child(tg)
	_topgrad = tg
	var tb := _top_bar()
	_topbar = tb
	tb.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tb)

	rail = NavRail.new()
	add_child(rail)
	rail.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE)
	rail.grow_vertical = Control.GROW_DIRECTION_BOTH
	rail.offset_left = 16
	rail.offset_top = -190
	rail.offset_bottom = 190
	rail.navigate.connect(navigate)
	_build_menu()
	_build_toast()
	Graphics.apply_viewport(get_viewport())   # utas: 3D-g 70% nyagtralaar, 30 FPS
	SyncManager.update_available.connect(_show_update)
	if not SyncManager.update_info.is_empty():
		_show_update(SyncManager.update_info)
	GameState.changed.connect(_refresh)
	SyncManager.status_changed.connect(func(_p, _o): _refresh())
	_refresh()
	show_screen("world3d" if GameState.has_profile() else "profile")


# ---------- deed bar ----------

func _sky() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([UI.SKY_TOP, UI.SKY_MID, UI.SKY_BOT])   # v2: gvn navy
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var tr := TextureRect.new()
	tr.texture = gt
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return tr


func _top_bar() -> Control:
	var m := MarginContainer.new()
	for s in [["left", 20], ["top", 14], ["right", 20], ["bottom", 10]]:
		m.add_theme_constant_override("margin_" + s[0], s[1])
	var h := UIB.hbox(12)
	m.add_child(h)
	_back = Button.new()
	_back.theme_type_variation = "Ghost"
	_back.custom_minimum_size = Vector2(56, 56)
	var bi := UIB.icon("lucide/chevron-left", 28)
	bi.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bi.position -= Vector2(14, 14)
	_back.add_child(bi)
	_back.pressed.connect(func(): if _back_cb.is_valid(): _back_cb.call())
	h.add_child(_back)
	# garchig: glass pill dotor (gereltei 3D tenger deer ch unshigdana)
	var tp := UIB.panel("GlassThin")
	var tsb := (tp.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	tsb.content_margin_top = 4
	tsb.content_margin_bottom = 6
	tsb.content_margin_left = 12
	tsb.content_margin_right = 18
	tp.add_theme_stylebox_override("panel", tsb)
	tp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var th := UIB.hbox(10)
	tp.add_child(th)
	h.add_child(tp)
	_logo = UIB.icon("gi/sparkles", 28, UIStyle.GOLD)
	_logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	th.add_child(_logo)
	var tv := UIB.vbox(-4)
	_t1 = UIB.label("", "H2")
	_t1.clip_text = true
	_t1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_t1.add_theme_font_override("font", UIStyle.font("head", 700))
	_t1.add_theme_font_size_override("font_size", 30)
	_t2 = UIB.label("", "Caption")
	_t2.clip_text = true
	_t2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# pill dotor: tekstiin orgonoor osne (clip baival 0 orgontei bolj alga boldog)
	for l in [_t1, _t2]:
		l.clip_text = false
		l.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	tv.add_child(_t1)
	tv.add_child(_t2)
	th.add_child(tv)
	h.add_child(UIB.spacer())
	status = StatusBar.new()
	status.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	status.profile_pressed.connect(func(): show_screen("profile"))
	status.bell_pressed.connect(func(): SyncManager.try_sync(); toast(sync_text()))
	h.add_child(status)
	_coins = Label.new()   # huuchin test-vvd _coins-iig unshdag
	_coins.visible = false
	h.add_child(_coins)
	return m


func set_top(title: String, subtitle: String, back: Callable = Callable()) -> void:
	_t1.text = title
	_t2.text = subtitle
	_back_cb = back
	_back.visible = back.is_valid()
	_logo.visible = not back.is_valid()


func _refresh() -> void:
	_coins.text = str(GameState.coins)


func sync_text() -> String:
	var n := SyncManager.pending()
	if n == 0:
		return "Синк хийгдсэн" if SyncManager.online else "Офлайн"
	return "Синк хүлээж буй: %d" % n


# ---------- menu ----------

func _build_menu() -> void:
	_menu = UIB.panel("Glass")
	_menu.visible = false
	_menu.custom_minimum_size = Vector2(340, 0)
	var v := UIB.vbox(4)
	_menu.add_child(v)
	var items := [
		["gi/wizard-face", "Сурагч солих", func(): show_screen("profile")],
		["lucide/refresh-cw", "Одоо синк хийх", func(): SyncManager.try_sync(); toast(sync_text())],
		["gi/teacher", "Багшаар нэвтрэх", func(): OS.shell_open(TEACHER_WEB_URL)],
		["lucide/settings", "Тохиргоо", func(): show_screen("settings")],
	]
	for it in items:
		var b := UIB.button(it[1], "Tab", it[0])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cb: Callable = it[2]
		b.pressed.connect(func(): _menu.visible = false; cb.call())
		v.add_child(b)
	v.add_child(UIB.label("Багшийн хэсэг тусдаа вэб дээр нээгдэнэ.", "Caption", true))
	add_child(_menu)
	relayout()


## Delgets ergehed (hevtee <-> bosoo) menu-iin bairshliig shinechilne
func relayout() -> void:
	_menu.position = Vector2(get_viewport_rect().size.x - 364, 84)


# ---------- toast ----------

func _build_toast() -> void:
	# v2: jijig glass pill (deed dund), bvten delgetsiig haahgvi
	_toast = UIB.panel("Tooltip")
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := UIB.hbox(10)
	h.add_child(UIB.icon("gi/sparkles", 20, UIStyle.GOLD))
	_toast_label = UIB.label("", "Body")
	_toast_label.add_theme_color_override("font_color", UIStyle.IVORY)
	h.add_child(_toast_label)
	_toast.add_child(h)
	add_child(_toast)
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.timeout.connect(func():
		var tw := create_tween()
		tw.tween_property(_toast, "modulate:a", 0.0, 0.25)
		tw.tween_callback(func(): _toast.visible = false))
	add_child(_toast_timer)


## Angid elseltiin tuluv uurchlugduhud neg udaa medegdene (aiulgah, shiitgeh ugui)
func _on_enrollment(status: String) -> void:
	match status:
		"pending":
			toast("Ангид элсэх хүсэлт илгээгдлээ. Багш батлахыг хүлээж байна.", 4.0)
		"active":
			toast("Багш таныг ангид нэмлээ!", 3.0)
		"rejected", "removed":
			toast("Ангийн бүртгэл баталгаажаагүй. Багштайгаа ярилцаарай.", 4.0)


func toast(msg: String, sec := 2.6) -> void:
	var w := get_viewport_rect().size.x
	_toast_label.text = msg
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast.visible = true
	_toast.modulate.a = 1.0
	_toast.reset_size()
	if _toast.size.x > w - 200:
		_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_toast_label.custom_minimum_size.x = w - 260
		_toast.reset_size()
	# dood dund (deed tald zorilgo, bar baigaa tul)
	_toast.position = Vector2((w - _toast.size.x) / 2, get_viewport_rect().size.y - _toast.size.y - 120)
	_toast_timer.start(sec)


## Delgets bvten (gazryn zurag g.m.) uyed deed bar + rail-iig tvr nuuna
func set_chrome(on: bool) -> void:
	_topbar.visible = on
	_topgrad.visible = on
	rail.visible = on and RAIL_SCREENS.has(current)


## Rail-aas navigatsi
func navigate(id: String) -> void:
	match id:
		"map":
			if current == "world3d" and _content.get_child_count() > 0:
				_content.get_child(_content.get_child_count() - 1).call("open_map")
			else:
				show_screen("world3d", {"open_map": true})
		_:
			show_screen(id)


# ---------- delgets solih ----------

func show_screen(name: String, args := {}) -> void:
	_menu.visible = false
	# omnoh delgetsiin toast shine delgets deer bvdeg vldej bsan
	if _toast:
		_toast.visible = false
	if ROUTES.has(name):
		# huuchin 3D delgets -> hub. Hicheeliin jagsaalt neegdeh (subject bol)
		var a2 := {}
		if args.has("subject"):
			a2["subject"] = args["subject"]
		name = ROUTES[name]   # huuchin A-iin 3D -> hub; "island" (jagsaalt) -> journal
		args = a2
	for c in _content.get_children():
		c.queue_free()
	var scr: Script
	if name == "room" and not args.get("legacy", false):
		# 3D lab-d (B) hiigdeh uruu bol 3D yertontsiin station ruu (A-iin 3D shiree ashiglahgui)
		var sid := str(ContentLoader.get_room(args.get("subject", ""), args.get("c", 1), args.get("r", 1)).get("world3d_station", ""))
		if sid != "":
			show_screen("world3d", {"goto": sid})
			return
	if name == "room":
		# uruu: JSON-ii "game" talbaraar togloomoo songono (baihgui bol quiz)
		scr = MiniGames.script_for(ContentLoader.get_room(args.get("subject", ""), args.get("c", 1), args.get("r", 1)))
	elif SCREENS.has(name):
		scr = SCREENS[name]
	else:
		push_error("tanigdahgui delgets: " + name)
		return
	var s: Control = scr.new()
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_topbar.visible = true
	_topgrad.visible = true
	var with_rail: bool = RAIL_SCREENS.has(name)
	rail.visible = with_rail
	rail.set_active(RAIL_ID.get(name, ""))
	if with_rail and name != "world3d":
		# rail-tai shine delgets: deed bar-iin doorh, rail-iin baruun talaas
		s.offset_top = 84
		s.offset_left = 108
		s.offset_right = -20
		s.offset_bottom = -16
	elif name == "profile":
		# profile: 2 bagana (hevtee utsand doosh guilgehgvi) -> bvten orgon
		s.offset_top = TOP_H
		s.offset_left = 32
		s.offset_right = -32
	elif name == "room":
		# v3 dasgal: hevtee 2 bagana (zuun togloom, baruun hariult) -> bvten orgon
		s.offset_top = TOP_H
		s.offset_left = 8
		s.offset_right = -8
	elif not FULL_BLEED.has(name):
		s.offset_top = TOP_H
		# hevtee delgets: 2D delgetsiig dund ni COLUMN_W orgontei bagana bolgono
		var w := get_viewport_rect().size.x
		if w > COLUMN_W + 80:
			s.offset_left = (w - COLUMN_W) / 2
			s.offset_right = -(w - COLUMN_W) / 2
	s.set("main", self)
	s.set("args", args)
	current = name
	_content.add_child(s)


# ---------- shine huvilbar ----------

## Shine APK garsan bol dood tald jijig medegdel: "Tatah" -> tatah huudas (Vercel). "Daraa" -> haana.
func _show_update(info: Dictionary) -> void:
	if find_child("UpdateBanner", false, false):
		return
	var p := UIB.panel("Glass")
	p.name = "UpdateBanner"
	var h := UIB.hbox(12)
	p.add_child(h)
	h.add_child(UIB.icon("lucide/arrow-up", 26, UIStyle.GOLD))
	var v := UIB.vbox(0)
	v.add_child(UIB.label("Шинэ хувилбар %s гарлаа" % info.get("version_name", ""), "Title"))
	var notes := str(info.get("notes", ""))
	v.add_child(UIB.label(notes if notes != "" else "Татаад суулгахад явц чинь хадгалагдана.", "Caption"))
	h.add_child(v)
	var later := UIB.button("Дараа", "Tab")
	later.pressed.connect(p.queue_free)
	h.add_child(later)
	var get := UIB.button("Татах", "Primary")
	get.name = "Download"
	get.pressed.connect(func(): OS.shell_open(str(info.get("url", ""))))
	h.add_child(get)
	add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = -20
