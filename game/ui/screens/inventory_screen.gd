extends Control
## Tsvnh ba delgvvr (Inventory + Shop, UI v2). Ed bvr goyol, gameplay-d noloohgvi.
## bag = oldson/avsan, shop = GP-eer avah, earn = yamar ajlaar oldoh.

const S := preload("res://ui/theme/ui_style.gd")
const SLOT_NAME := {"hat": "Малгай", "cape": "Нөмрөг", "tool": "Багаж", "relic": "Олдвор"}

var main: Node
var args := {}
var tab := "bag"
var sel := ""
var _grid: GridContainer
var _tabs: HBoxContainer
var _detail: VBoxContainer
var _count: Label


func _ready() -> void:
	tab = str(args.get("tab", "bag"))
	if main:
		main.set_top("Цүнх", "Судлаачийн цүнх ба дэлгүүр", func(): main.show_screen("world3d"))
	var h := UIB.hbox(18)
	add_child(UIB.full(h))
	var left := UIB.vbox(12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var top := UIB.hbox(8)
	_tabs = UIB.hbox(4)
	top.add_child(_tabs)
	top.add_child(UIB.spacer())
	_count = UIB.label("", "Caption")
	top.add_child(_count)
	left.add_child(top)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	_grid = GridContainer.new()
	_grid.columns = 6
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(_grid)
	h.add_child(left)
	var d := UIB.panel("Glass")
	d.custom_minimum_size = Vector2(380, 0)
	_detail = UIB.vbox(12)
	d.add_child(_detail)
	h.add_child(d)
	GameState.changed.connect(_refresh)
	_refresh()


func _items() -> Array:
	var out := []
	for it in GameState.ITEMS:
		var st := GameState.inv_state(it["id"])
		match tab:
			"bag":
				if st == "owned":
					out.append(it)
			"shop":
				if it.has("price"):
					out.append(it)
			"earn":
				if it.has("earn"):
					out.append(it)
	return out


func _refresh() -> void:
	if not is_inside_tree():
		return
	for c in _tabs.get_children():
		c.queue_free()
	for t in [["bag", "Цүнх", "gi/knapsack"], ["shop", "Дэлгүүр", "gi/two-coins"], ["earn", "Олох зүйлс", "gi/compass"]]:
		var b := Button.new()
		b.name = "Tab_" + t[0]
		b.text = t[1]
		b.theme_type_variation = "TabActive" if t[0] == tab else "Tab"
		b.icon = load("res://assets/ui/icons/%s.svg" % t[2])
		b.add_theme_constant_override("icon_max_width", 20)
		b.add_theme_color_override("icon_normal_color", S.GOLD if t[0] == tab else S.IVORY_DIM)
		b.pressed.connect(func(): tab = t[0]; sel = ""; _refresh())
		_tabs.add_child(b)
	var items := _items()
	if sel == "" and not items.is_empty():
		sel = items[0]["id"]
	for c in _grid.get_children():
		c.queue_free()
	var n := 0
	for it in GameState.ITEMS:
		if GameState.inv_state(it["id"]) == "owned":
			n += 1
	_count.text = "%d / %d олдсон" % [n, GameState.ITEMS.size()]
	var slots := maxi(18, int(ceil(items.size() / 6.0)) * 6)
	for i in slots:
		_grid.add_child(_slot(items[i] if i < items.size() else {}))
	_build_detail()


func _slot(it: Dictionary) -> Control:
	if it.is_empty():
		var e := PanelContainer.new()
		e.custom_minimum_size = Vector2(92, 92)
		e.add_theme_stylebox_override("panel", S.flat(Color(S.PANEL_DEEP, 0.45), S.R_S, Color(S.IVORY, 0.07), 1, 8))
		return e
	var id: String = it["id"]
	var st := GameState.inv_state(id)
	var rc: Color = S.RARITY[it["rarity"]]
	var selected := id == sel
	var b := Button.new()
	b.name = "Item_" + id
	b.custom_minimum_size = Vector2(92, 92)
	var sb := S.flat(Color(S.TEAL, 0.6) if selected else Color(S.PANEL_DEEP, 0.7), S.R_S, Color(rc, 0.9 if selected else 0.5), 2 if selected else 1, 6)
	if it["rarity"] == "legendary" or selected:
		sb.shadow_color = Color(rc, 0.35)
		sb.shadow_size = 10
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var dim := st == "earn" or st == "poor"
	var col: Color = rc.lightened(0.2) if it["rarity"] != "common" else S.IVORY
	var ic := UIB.icon(it["icon"], 54, Color(col, 0.35) if st == "earn" else col)
	ic.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	ic.position -= Vector2(27, 27)
	b.add_child(ic)
	var dot := ColorRect.new()
	dot.color = rc
	dot.size = Vector2(6, 6)
	dot.position = Vector2(6, 6)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(dot)
	if st == "earn":
		var lk := UIB.icon("lucide/lock", 18, S.IVORY_DIM)
		lk.position = Vector2(66, 66)
		b.add_child(lk)
	elif GameState.equipped(it["slot"]) == id:
		var eq := UIB.icon("lucide/check", 18, S.EMERALD)
		eq.position = Vector2(66, 66)
		b.add_child(eq)
	elif tab == "shop" and st != "owned":
		var price := UIB.label(str(it.get("price", 0)), "Caption")
		price.position = Vector2(8, 66)
		price.add_theme_color_override("font_color", S.GOLD if not dim else Color(S.GOLD, 0.5))
		b.add_child(price)
	b.pressed.connect(func(): sel = id; AudioManager.play("select", -12.0); _refresh())
	return b


func _build_detail() -> void:
	for c in _detail.get_children():
		c.queue_free()
	if sel == "":
		_detail.add_child(UIB.label("Энд одоохондоо юм алга.", "Caption", true))
		_detail.add_child(UIB.label("Станц, даалгавар дуусгах тусам цүнх чинь дүүрнэ.", "Caption", true))
		return
	var it := GameState.item_info(sel)
	var st := GameState.inv_state(sel)
	var rc: Color = S.RARITY[it["rarity"]]
	var big := PanelContainer.new()
	var bsb := S.flat(Color(rc, 0.12), S.R, Color(rc, 0.8), 1, 18)
	bsb.shadow_color = Color(rc, 0.3)
	bsb.shadow_size = 16
	big.add_theme_stylebox_override("panel", bsb)
	big.custom_minimum_size = Vector2(0, 160)
	big.add_child(UIB.icon(it["icon"], 104, rc.lightened(0.15) if st != "earn" else Color(rc, 0.4)))
	_detail.add_child(big)
	var rr := UIB.hbox(8)
	rr.add_child(UIB.chip("", S.RARITY_NAME[it["rarity"]], rc, "Chip", "Caption"))
	rr.add_child(UIB.chip("", SLOT_NAME.get(it["slot"], ""), S.IVORY_DIM, "Chip", "Caption"))
	_detail.add_child(rr)
	_detail.add_child(UIB.label(it["name"], "H1"))
	_detail.add_child(UIB.label(it.get("desc", ""), "Caption", true))
	_detail.add_child(UIB.rule(S.LINE))
	var fx := UIB.hbox(10)
	fx.add_child(UIB.icon("lucide/info", 20, S.IVORY_DIM))
	var fl := UIB.label("Гоёл. Оноо, hint, мэдлэгт нөлөөлөхгүй." + (" Дүрийн өнгийг өөрчилнө." if it.has("tint") else ""), "Caption", true)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fx.add_child(fl)
	_detail.add_child(fx)
	_detail.add_child(UIB.spacer())
	var b: Button
	match st:
		"owned":
			if it["slot"] in ["hat", "cape"]:
				var on := GameState.equipped(it["slot"]) == sel
				b = UIB.button("Тайлах" if on else "Тоноглох", "Ghost" if on else "Primary", "lucide/check")
				b.pressed.connect(func(): GameState.toggle_equip(sel); AudioManager.play("select", -8.0))
			else:
				b = UIB.button("Цүнхэнд байна", "Ghost", "gi/knapsack")
				b.disabled = true
		"buy":
			b = UIB.button("Авах · %d оноо" % int(it["price"]), "Gold", "gi/two-coins")
			b.pressed.connect(func():
				if GameState.buy_item(sel):
					AudioManager.play("success", -6.0)
					if main:
						main.toast("%s цүнхэнд орлоо" % it["name"]))
		"poor":
			b = UIB.button("Дахиад %d оноо хэрэгтэй" % (int(it["price"]) - GameState.coins), "Ghost", "gi/two-coins")
			b.disabled = true
		"earn":
			b = UIB.button("Даалгавраар олно", "Ghost", "gi/compass")
			b.disabled = true
	b.name = "Action"
	_detail.add_child(b)
