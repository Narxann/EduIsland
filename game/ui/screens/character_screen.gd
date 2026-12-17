extends Control
## Dvr (Character, UI v2): dvr tomoor (3D) + tsugluulga. Game Points-oor neegdene, jinhene mongo baihgvi.

const S := preload("res://ui/theme/ui_style.gd")
const ICON := {"Mage": "gi/pointy-hat", "Rogue": "gi/hood", "Knight": "gi/visored-helm", "Barbarian": "gi/barbarian", "Rogue_Hooded": "gi/cowled", "Narnaa": "gi/light-bulb", "Engineer": "gi/atom", "Star": "gi/round-star", "Ranger": "gi/compass"}
const ROLE := {"Mage": "Таны үндсэн дүр", "Rogue": "Түвшин 3-т нээгдэнэ", "Knight": "Энгийн дүр", "Barbarian": "Ховор дүр", "Rogue_Hooded": "Домогт дүр"}

var main: Node
var args := {}
var sel := ""
var preview: CharPreview
var _name: Label
var _tags: HBoxContainer
var _list: VBoxContainer
var _action: Button
var _note: Label


func _ready() -> void:
	sel = GameState.active_char()
	if main:
		main.set_top("Дүр", "Дүрийн цуглуулга", func(): main.show_screen("world3d"))
	var h := UIB.hbox(18)
	add_child(UIB.full(h))
	var left := UIB.vbox(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name = UIB.label("", "Display")
	left.add_child(_name)
	_tags = UIB.hbox(8)
	left.add_child(_tags)
	preview = CharPreview.new(sel)
	preview.name = "Preview"
	left.add_child(preview)
	h.add_child(left)
	var right := UIB.panel("Glass")
	right.custom_minimum_size = Vector2(460, 0)
	var rv := UIB.vbox(10)
	right.add_child(rv)
	var rt := UIB.hbox(10)
	rt.add_child(UIB.label("Дүрүүд", "H2"))
	rt.add_child(UIB.spacer())
	rv.add_child(rt)
	_list = UIB.vbox(8)
	rv.add_child(_list)
	rv.add_child(UIB.spacer())
	_note = UIB.label("Game Points-ыг зөвхөн суралцаж цуглуулна. Бодит мөнгөөр юу ч худалдахгүй. Дүр нь гоёл, давуу тал өгөхгүй.", "Caption", true)
	rv.add_child(_note)
	_action = UIB.button("", "Gold", "gi/two-coins")
	_action.name = "Action"
	_action.pressed.connect(_on_action)
	rv.add_child(_action)
	h.add_child(right)
	GameState.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	if not is_inside_tree():
		return
	var info := GameState.char_info(sel)
	_name.text = info.get("name", sel)
	for c in _tags.get_children():
		c.queue_free()
	var rar: String = info.get("rarity", "common")
	_tags.add_child(UIB.chip("", S.RARITY_NAME[rar], S.RARITY[rar], "Chip", "Caption"))
	_tags.add_child(UIB.chip("gi/sparkles", "Гоёлын дүр · тоглоомын давуу тал өгөхгүй", S.GOLD, "Chip", "Caption"))
	if preview.model == null or preview.model.scene_file_path.get_file().get_basename() != sel:
		preview.set_char(sel)
	preview.refresh_tints()
	for c in _list.get_children():
		c.queue_free()
	for ch in GameState.CHARACTERS:
		_list.add_child(_row(ch))
	var st := GameState.char_state(sel)
	_action.disabled = false
	match st:
		"active":
			_action.text = "Идэвхтэй дүр"
			_action.theme_type_variation = "Ghost"
			_action.disabled = true
		"owned":
			_action.text = "Энэ дүрээр тоглох"
			_action.theme_type_variation = "Primary"
		"buy":
			_action.text = "Нээх · %d GP" % int(info.get("price", 0))
			_action.theme_type_variation = "Gold"
		"poor":
			_action.text = "Дахиад %d GP хэрэгтэй" % (int(info.get("price", 0)) - GameState.coins)
			_action.theme_type_variation = "Ghost"
			_action.disabled = true
		"locked":
			_action.text = "Түвшин %d-т нээгдэнэ" % int(info.get("unlock_level", 0))
			_action.theme_type_variation = "Ghost"
			_action.disabled = true


func _row(ch: Dictionary) -> Control:
	var id: String = ch["id"]
	var st := GameState.char_state(id)
	var premium: bool = ch.get("rarity", "") == "legendary"
	var selected := id == sel
	var b := Button.new()
	b.name = "Char_" + id
	b.custom_minimum_size = Vector2(0, 66)
	var border: Color = Color(S.GOLD, 0.9) if selected else (Color(S.GOLD, 0.45) if premium else S.LINE)
	var sb := S.flat(Color(S.TEAL, 0.55) if selected else Color(S.PANEL_DEEP, 0.55), S.R_S, border, 1, 8)
	if premium:
		sb.shadow_color = Color(S.GOLD, 0.25)
		sb.shadow_size = 8
	for k in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(k, sb)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var h := UIB.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -10
	b.add_child(h)
	var port := PanelContainer.new()
	port.add_theme_stylebox_override("panel", S.flat(Color(S.GOLD, 0.15) if premium else Color(S.IVORY, 0.06), S.R_S, Color(S.GOLD, 0.6) if premium else S.LINE, 1, 5))
	port.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	port.add_child(UIB.icon(ICON.get(id, "gi/wizard-face"), 32, S.GOLD if premium else S.IVORY))
	h.add_child(port)
	var v := UIB.vbox(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UIB.label(ch["name"], "Title"))
	v.add_child(UIB.label(ROLE.get(id, ""), "Caption"))
	h.add_child(v)
	var tag: Control
	match st:
		"active":
			tag = UIB.chip("lucide/check", "Идэвхтэй", S.EMERALD, "Chip", "Caption")
		"owned":
			tag = UIB.label("Танд байгаа", "Caption")
		"locked":
			tag = UIB.chip("lucide/lock", "Түвшин %d" % int(ch.get("unlock_level", 0)), S.IVORY_DIM, "Chip", "Caption")
		_:
			tag = UIB.chip("gi/two-coins", str(ch.get("price", 0)), S.GOLD, "ChipGold" if premium or selected else "Chip", "Title")
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(tag)
	b.pressed.connect(func():
		sel = id
		AudioManager.play("select", -10.0)
		_refresh())
	return b


func _on_action() -> void:
	match GameState.char_state(sel):
		"buy":
			if GameState.buy_char(sel):
				AudioManager.play("success", -6.0)
				if main:
					main.toast("%s нээгдлээ!" % GameState.char_info(sel)["name"])
		"owned":
			GameState.set_char(sel)
			AudioManager.play("select", -6.0)
			if main:
				main.toast("Одоо %s-ээр тоглоно" % GameState.char_info(sel)["name"])
