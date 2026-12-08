extends Control
## "Minii dur": arsni ungu, us, huvtsas (unegui) + delguur (coin-oor).
## Yos zui: coin-iig zuvhun hicheel hiij olno, jinhene mungu, sanamsargui shagnal (gacha) BAIHGUI,
## "hyamdral duusah gej baina" geh met shahalt BAIHGUI.

var main: Node
var args := {}

var _vp: SubViewport
var _kid_root: Node3D
var _tab := "shop"
var _list: VBoxContainer
var _tabs: HBoxContainer


func _ready() -> void:
	main.set_top("Миний дүр", "Coin: дэлгүүрт хувцас, чимэглэл авна", func(): main.show_screen("world"))
	var m := UI.margin(24, 8, 24, 24)
	add_child(m)
	var col := UI.vbox(16)
	m.add_child(col)

	# 3D urdchilsan harag
	var pc := UI.card(Color(1, 1, 1, 0.6), 40)
	pc.custom_minimum_size.y = 420
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.custom_minimum_size = Vector2(0, 380)
	pc.add_child(cont)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	cont.add_child(_vp)
	var w := Node3D.new()
	_vp.add_child(w)
	var cam := Camera3D.new()
	cam.fov = 40
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.3, 3.6), Vector3(0, 1.1, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 0.9
	w.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#dcefff")
	env.environment.ambient_light_energy = 0.5
	w.add_child(env)
	w.add_child(LP.cyl(0.9, 1.0, 0.15, 16, Color("#5ea443"), Vector3(0, -0.08, 0)))
	_kid_root = Node3D.new()
	w.add_child(_kid_root)
	col.add_child(pc)

	_tabs = UI.hbox(10)
	for t in [["shop", "Дэлгүүр"], ["skin", "Арьс"], ["hair", "Үс"], ["shirt", "Хувцас"]]:
		var b := UI.ghost(t[1], 26)
		b.name = t[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 84
		b.pressed.connect(func(): _tab = t[0]; _refresh())
		_tabs.add_child(b)
	col.add_child(_tabs)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)
	_list = UI.vbox(12)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_list)
	_refresh()


func _process(delta: float) -> void:
	if _kid_root:
		_kid_root.rotation.y += delta * 0.6


func _refresh() -> void:
	for ch in _kid_root.get_children():
		ch.queue_free()
	_kid_root.add_child(LP.player(GameState.avatar()) if HUMAN.available() else LP.kid(GameState.avatar()))
	for b in _tabs.get_children():
		UI.set_ghost_style(b, UI.KNOW_BG if b.name == _tab else Color.WHITE, UI.BLUE if b.name == _tab else UI.LINE)
	for ch in _list.get_children():
		ch.queue_free()
	var av := GameState.avatar()
	# MakeHuman dur: us, huvtsas, gutliig mesh-eer solino (PUBG shig)
	if HUMAN.available() and (_tab == "hair" or _tab == "shirt"):
		var groups := ["hair"] if _tab == "hair" else ["top", "bottom", "shoes"]
		var mh: Dictionary = av.get("mh", {}).duplicate()
		for g in groups:
			_list.add_child(UI.label(HUMAN.NAMES[g], 26, UI.QUIET, 800))
			var grid := GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 10)
			var list := HUMAN.items(g)
			for it in list:
				var b := UI.ghost(HUMAN.pretty(it), 24)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size.y = 72
				var cur: String = mh.get(g, list[0] if not list.is_empty() else "")
				if cur == it:
					UI.set_ghost_style(b, UI.KNOW_BG, UI.BLUE)
				b.pressed.connect(func():
					var m2: Dictionary = GameState.avatar().get("mh", {}).duplicate()
					m2[g] = it
					GameState.set_avatar("mh", m2)
					_refresh())
				grid.add_child(b)
			_list.add_child(grid)
		return
	match _tab:
		"skin":
			_list.add_child(_swatches(GameState.SKINS, int(av["skin"]), func(i): GameState.set_avatar("skin", i); _refresh()))
		"hair":
			var row := UI.hbox(10)
			for i in GameState.HAIR_STYLES.size():
				var b := UI.ghost(GameState.HAIR_STYLES[i], 26)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if int(av["hair"]) == i:
					UI.set_ghost_style(b, UI.KNOW_BG, UI.BLUE)
				b.pressed.connect(func(): GameState.set_avatar("hair", i); _refresh())
				row.add_child(b)
			_list.add_child(row)
			_list.add_child(UI.label("Үсний өнгө", 26, UI.QUIET, 800))
			_list.add_child(_swatches(GameState.HAIR_COLORS, int(av["hair_col"]), func(i): GameState.set_avatar("hair_col", i); _refresh()))
		"shirt":
			_list.add_child(UI.label("Цамцны өнгө", 26, UI.QUIET, 800))
			var cur := GameState.AVATAR_COLORS.find(av["shirt"])
			_list.add_child(_swatches(GameState.AVATAR_COLORS, cur, func(i): GameState.set_avatar("shirt", GameState.AVATAR_COLORS[i]); _refresh()))
		_:
			_shop()


func _swatches(cols: Array, cur: int, cb: Callable) -> Control:
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	for i in cols.size():
		var b := Button.new()
		b.custom_minimum_size = Vector2(92, 92)
		var sb := UI.box_style(Color(cols[i]), 46, UI.BLUE if i == cur else Color.WHITE, 6)
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func(): cb.call(i))
		g.add_child(b)
	return g


func _shop() -> void:
	var note := UI.label("Coin-ийг зөвхөн хичээл хийж олно. Жинхэнэ мөнгөөр юу ч зардаггүй.", 24, UI.QUIET, 700)
	_list.add_child(note)
	var wear: Dictionary = GameState.avatar()["wear"]
	for it in GameState.SHOP:
		var st := GameState.item_state(it["id"])
		var card := UI.card(Color.WHITE, 28)
		var h := UI.hbox(14)
		card.add_child(h)
		var t := UI.vbox(2)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(UI.label(it["name"], 30, UI.INK, 900))
		var sub := ""
		if it.has("unlock"):
			sub = "%d мэдлэгийн оноонд нээгдэнэ (одоо %d)" % [it["unlock"], GameState.knowledge] if st == "locked" else "Мэдлэгээрээ нээсэн"
		else:
			sub = "Таных" if st == "owned" else "%d coin" % it["price"]
		t.add_child(UI.label(sub, 22, UI.QUIET, 700))
		h.add_child(t)
		var b: Button
		match st:
			"owned":
				var on: bool = wear.get(it["slot"], "") == it["id"]
				b = UI.ghost("Тайлах" if on else "Өмсөх", 26)
				b.pressed.connect(func(): GameState.toggle_wear(it["id"]); _refresh())
			"buy":
				b = UI.primary("Авах")
				b.add_theme_font_size_override("font_size", 28)
				b.pressed.connect(func():
					if GameState.buy(it["id"]):
						GameState.toggle_wear(it["id"])
						main.toast("%s авлаа!" % it["name"])
					_refresh())
			"poor":
				b = UI.ghost("%d coin хэрэгтэй" % (int(it["price"]) - GameState.coins), 22)
				b.disabled = true
			_:
				b = UI.ghost("Түгжээтэй", 24)
				b.disabled = true
		b.custom_minimum_size = Vector2(200, 84)
		h.add_child(b)
		_list.add_child(card)
