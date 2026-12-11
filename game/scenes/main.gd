extends Control
## Undsen scene. Prototype-iin butets:
##   deed bar: [<-] [garchig] [coin] [≡]
##   dund: solidog delgets (profile / world / island3d / lab / room / island=jagsaalt)
##   deer ni: toast, menu
## Delgets solih: main.show_screen("island", {"subject": "physics"})

const SCREENS := {
	"profile": preload("res://scenes/profile_screen.gd"),
	"world": preload("res://scenes/world_screen.gd"),
	"island": preload("res://scenes/island_screen.gd"),
	"island3d": preload("res://world/island_world.gd"),
	"lab": preload("res://world/lab_world.gd"),
	"avatar": preload("res://scenes/avatar_screen.gd"),
	"world3d": preload("res://world3d/world3d_screen.gd"),   # hevtee 3D ertonts (Akademi + Science District)
}
# 3D delgets deed bariin ard hurtel durgene (v2: HUD 3D deer davhtsana)
const FULL_BLEED := ["world", "island3d", "lab", "world3d"]
## Navigatsi (2026-12-11): BUH 3D = B-iin ertonts (world3d). A-iin 3D delgetsuud (delhii zurag,
## aral, lab) urgalaas hasagdsan: tednii ruu ochih buh duudlaga hub (world3d) ruu ochno.
## Test-d huuchin delgetsiig neeh bol args-d "legacy": true.
const ROUTES := {"world": "world3d", "island3d": "world3d", "lab": "world3d"}
const COLUMN_W := 760   # 2D delgets (profile, dasgal, delguur) hevtee delgets deer tovd ene orgontei
const TOP_H := 128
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


func _ready() -> void:
	theme = UI.make_theme()
	add_child(_sky())

	_content = Control.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	var tb := _top_bar()
	tb.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tb)

	_build_menu()
	_build_toast()
	GameState.changed.connect(_refresh)
	SyncManager.status_changed.connect(func(_p, _o): _refresh())
	_refresh()
	show_screen("world3d" if GameState.has_profile() else "profile")


# ---------- deed bar ----------

func _sky() -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([UI.SKY_TOP, UI.SKY_MID, UI.SKY_BOT])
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
	for s in [["left", 24], ["top", 20], ["right", 24], ["bottom", 16]]:
		m.add_theme_constant_override("margin_" + s[0], s[1])
	var h := UI.hbox(14)
	m.add_child(h)

	_back = UI.round_button("‹")
	_back.pressed.connect(func(): if _back_cb.is_valid(): _back_cb.call())
	h.add_child(_back)

	var tp := UI.glass(30)
	(tp.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 8
	(tp.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 8
	tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tv := UI.vbox(0)
	_t1 = UI.label("", 32, Color.WHITE, 900, false)
	_t1.clip_text = true
	_t1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_t2 = UI.label("", 24, UI.ON_GLASS_SUB, 700, false)
	_t2.clip_text = true
	_t2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tv.add_child(_t1)
	tv.add_child(_t2)
	tp.add_child(tv)
	h.add_child(tp)

	var cp := UI.glass(46)
	(cp.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_top = 6
	(cp.get_theme_stylebox("panel") as StyleBoxFlat).content_margin_bottom = 6
	cp.custom_minimum_size.y = 92
	var ch := UI.hbox(10)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_child(UI.label("●", 34, UI.GOLD, 900, false))
	_coins = UI.label("0", 32, Color.WHITE, 900, false)
	ch.add_child(_coins)
	cp.add_child(ch)
	h.add_child(cp)

	var mb := UI.round_button("≡")
	mb.pressed.connect(func(): _menu.visible = not _menu.visible)
	h.add_child(mb)
	return m


func set_top(title: String, subtitle: String, back: Callable = Callable()) -> void:
	_t1.text = title
	_t2.text = subtitle
	_back_cb = back
	_back.visible = back.is_valid()


func _refresh() -> void:
	_coins.text = str(GameState.coins)


func sync_text() -> String:
	var n := SyncManager.pending()
	if n == 0:
		return "Синк хийгдсэн" if SyncManager.online else "Офлайн"
	return "Синк хүлээж буй: %d" % n


# ---------- menu ----------

func _build_menu() -> void:
	_menu = UI.card(Color.WHITE, 28)
	_menu.visible = false
	_menu.custom_minimum_size = Vector2(420, 0)
	_menu.position = Vector2(get_viewport_rect().size.x - 444, 124)
	var v := UI.vbox(4)
	_menu.add_child(v)
	var items := [
		["Миний дүр ба дэлгүүр", func(): show_screen("avatar")],
		["Сурагч солих", func(): show_screen("profile")],
		["Одоо синк хийх", func(): SyncManager.try_sync(); toast(sync_text())],
		["Багшаар нэвтрэх", func(): OS.shell_open(TEACHER_WEB_URL)],
	]
	for it in items:
		var b := Button.new()
		b.text = it[0]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = UI.MIN_TOUCH
		b.add_theme_font_size_override("font_size", 32)
		b.add_theme_color_override("font_color", UI.INK)
		var cb: Callable = it[1]
		b.pressed.connect(func(): _menu.visible = false; cb.call())
		v.add_child(b)
	v.add_child(UI.label("Багшийн хэсэг тусдаа вэб дээр нээгдэнэ.", 24, UI.QUIET, 700))
	add_child(_menu)


## Delgets ergehed (hevtee <-> bosoo) menu-iin bairshliig shinechilne
func relayout() -> void:
	_menu.position = Vector2(get_viewport_rect().size.x - 444, 124)


# ---------- toast ----------

func _build_toast() -> void:
	_toast = UI.pill(UI.INK, 28)
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label = UI.label("", 28, Color.WHITE, 800)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)
	add_child(_toast)
	_toast_timer = Timer.new()
	_toast_timer.one_shot = true
	_toast_timer.timeout.connect(func(): _toast.visible = false)
	add_child(_toast_timer)


func toast(msg: String, sec := 2.6) -> void:
	var w := get_viewport_rect().size.x
	var tw: float = min(w - 48, 660)
	_toast_label.text = msg
	# label-iin urgunuu tohiruulahgui bol autowrap ni bosoo urtaar sungagddag
	_toast_label.custom_minimum_size = Vector2(tw - 48, 0)
	_toast.visible = true
	_toast.reset_size()
	_toast.position = Vector2((w - tw) / 2, 140)
	_toast_timer.start(sec)


# ---------- delgets solih ----------

func show_screen(name: String, args := {}) -> void:
	_menu.visible = false
	if ROUTES.has(name) and not args.get("legacy", false):
		# huuchin 3D delgets -> hub. Hicheeliin jagsaalt neegdeh (subject bol)
		var a2 := {"panel": "lessons"} if name != "world" and args.has("subject") else {}
		if args.has("subject"):
			a2["subject"] = args["subject"]
		name = ROUTES[name]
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
	if not FULL_BLEED.has(name):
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
