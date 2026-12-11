extends Control
## 3D yertonts (B prototype-iin Akademiin aral + Science District) - HEVTEE delgetstei.
## main.show_screen("world3d", {"spawn": "science"})
## Ene delgets:
##   - delgetsiig hevtee bolgono (utas: orientation, komp'yuter: tsonhnii hemjee), garahad butsaana
##   - SubViewport dotor scenes/main/main_island.tscn-iig achaalna (B-g oorchlohgui)
##   - joystick, usreh, kamer, uildliin tovch (A-iin UI stil)
##   - InteractionManager: hamgiin oir Interactable -> neg prompt tovch, E / tovch -> interact()
##   - Station / tuurshiltiin karta (baruun tal)

const WORLD_SCENE := "res://scenes/main/main_island.tscn"
const LANDSCAPE := Vector2i(1280, 720)
const PORTRAIT := Vector2i(720, 1280)
const SPAWNS := {
	"academy": Vector3(12, 0.3, 0),
	"science": Vector3(-21, 0.3, -40),
	"motion": Vector3(-19, 0.3, -50),
}

var main: Node
var args := {}

var vp: SubViewport
var scene: Node3D
var player: CharacterBody3D
var joy: VJoystick
var act_btn: Button
var cam_btn: Button
var card: PanelContainer
var card_box: VBoxContainer
var current: Interactable = null
var motion: MotionExperiment
var _drag_idx := -1
var _old_win := Vector2i.ZERO
var _old_scale := Vector2i.ZERO


func _ready() -> void:
	add_to_group("world3d_screen")
	_set_landscape(true)
	if main:
		main.set_top("Академийн арал", "3D · Science District", _back)

	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cont.mouse_filter = Control.MOUSE_FILTER_STOP
	cont.gui_input.connect(_on_view_input)
	add_child(cont)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.physics_object_picking = false
	cont.add_child(vp)

	scene = load(WORLD_SCENE).instantiate()
	vp.add_child(scene)
	var hud := scene.get_node_or_null("HUD")
	if hud:
		hud.visible = false   # B-iin HUD-iin orond A-iin top bar ashiglana
	player = scene.get_node("Player")
	var sp: String = args.get("spawn", "")
	if SPAWNS.has(sp):
		player.global_position = SPAWNS[sp]
		player.spawn_point = SPAWNS[sp]
		player.cam_pivot.rotation.y = deg_to_rad(20.0)

	for st in scene.find_children("Station_*", "", true, false):
		if st.has_signal("station_used"):
			st.station_used.connect(open_station)
	_build_controls()
	_build_card()
	_remove_fake_readings()
	motion = MotionExperiment.attach(scene, self)
	# optimizer-iig hamgiin svvld: tuurshiltiin ongo, node-uud batch-d orohgui baih
	await get_tree().process_frame
	WorldOptimizer.apply(scene)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_set_landscape(false)


func _back() -> void:
	main.show_screen("world")


## B-iin labuudiin delgets deerh TOGTMOL (huuramch) utguudiig arilgana - tuurshilt hiigdeegvi bol "—"
func _remove_fake_readings() -> void:
	var fixes := {"T = 24.0 °C\nt = 0 с": "T = — °C\nХэмжилт хийгдээгүй", "U  = 4.5 В": "U = — В", "I  = 0.30 А": "I = — А"}
	for l in scene.find_children("*", "Label3D", true, false):
		if fixes.has(l.text):
			l.text = fixes[l.text]


# ---------- hevtee delgets ----------

func _set_landscape(on: bool) -> void:
	var root := get_tree().root
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE if on else DisplayServer.SCREEN_PORTRAIT)
	elif DisplayServer.get_name() != "headless":
		if on:
			_old_win = DisplayServer.window_get_size()
			DisplayServer.window_set_size(LANDSCAPE)
		elif _old_win != Vector2i.ZERO:
			DisplayServer.window_set_size(_old_win)
	# UI-iin hemjee bosoo uyiinhtai ijil haragdah
	if on:
		_old_scale = root.content_scale_size
		root.content_scale_size = LANDSCAPE
	else:
		root.content_scale_size = _old_scale if _old_scale != Vector2i.ZERO else PORTRAIT
	if main and main.has_method("relayout"):
		main.call_deferred("relayout")


# ---------- udirdlaga (A-iin UI stil) ----------

func _build_controls() -> void:
	joy = VJoystick.new()
	joy.anchor_top = 1.0
	joy.anchor_bottom = 1.0
	joy.offset_left = 28
	joy.offset_top = -278
	add_child(joy)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 14)
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 1.0
	right.anchor_bottom = 1.0
	right.offset_left = -330
	right.offset_top = -420
	right.offset_right = -28
	right.offset_bottom = -28
	right.alignment = BoxContainer.ALIGNMENT_END
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(right)

	act_btn = UI.primary("")
	act_btn.custom_minimum_size = Vector2(272, 104)
	act_btn.visible = false
	act_btn.pressed.connect(do_interact)
	right.add_child(act_btn)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	right.add_child(row)
	cam_btn = UI.glass_button("Камер: 3-р", 24)
	cam_btn.custom_minimum_size = Vector2(150, 96)
	cam_btn.pressed.connect(func(): player.cycle_camera())
	row.add_child(cam_btn)
	var jump := UI.glass_button("Үсрэх", 26)
	jump.custom_minimum_size = Vector2(108, 96)
	jump.button_down.connect(func(): player.ext_jump = true)
	row.add_child(jump)
	player.camera_mode_changed.connect(func(m): cam_btn.text = ["Камер: 3-р", "Камер: мөр", "Камер: 1-р"][m])

	var hint := UI.label("WASD · Shift гүйх · Space үсрэх · E үйлдэл · C камер · баруун товч/чирэх = харах", 20, Color(1, 1, 1, 0.9), 700, false)
	hint.add_theme_color_override("font_outline_color", Color(0.1, 0.15, 0.3))
	hint.add_theme_constant_override("outline_size", 6)
	hint.anchor_top = 1.0
	hint.anchor_bottom = 1.0
	hint.offset_left = 300
	hint.offset_top = -44
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)


func _build_card() -> void:
	card = UI.card(Color(1, 1, 1, 0.97), 28)
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.offset_left = -560
	card.offset_right = -24
	card.anchor_left = 1.0
	card.offset_top = 205
	card.visible = false
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(500, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(sc)
	card_box = UI.vbox(12)
	card_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(card_box)
	add_child(card)


## Kartiig tseverleed shine aguulga oruulah (tuurshiltuud ashiglana)
func card_clear() -> VBoxContainer:
	for ch in card_box.get_children():
		ch.queue_free()
	card.visible = true
	return card_box


func card_close() -> void:
	card.visible = false
	player.controls_locked = false


func toast(msg: String, sec := 2.6) -> void:
	if main:
		main.toast(msg, sec)


## Station-ii yerunhii karta (dugaar, zorilgo, alham)
func open_station(id: String) -> void:
	var info := StationInfo.get_info(id)
	var b := card_clear()
	b.add_child(UI.label("Станц %d · %s" % [info.get("number", 0), info.get("title", "")], 34, UI.INK, 900))
	b.add_child(UI.label(info.get("area", ""), 22, UI.QUIET, 700))
	b.add_child(UI.label("Зорилго: " + info.get("objective", ""), 26, UI.BLUE2, 800))
	var i := 1
	for s in info.get("steps", []):
		b.add_child(UI.label("%d. %s" % [i, s], 24, UI.INK, 700))
		i += 1
	if info.get("status", "") != "ready":
		b.add_child(UI.label("Энэ туршилтын тоног төхөөрөмж, логик дараагийн шатанд нэмэгдэнэ.", 22, Color("#8a5a00"), 800))
	var close := UI.ghost("Хаах", 26)
	close.pressed.connect(card_close)
	b.add_child(close)


# ---------- InteractionManager ----------

func _process(_delta: float) -> void:
	player.ext_move = joy.value if joy else Vector2.ZERO
	var best: Interactable = null
	var best_d := 1e9
	for n in get_tree().get_nodes_in_group("interactable"):
		if not n.has_method("can_interact") or not n.can_interact(player):
			continue
		var it: Interactable = n
		var d: float = it.global_position.distance_to(player.global_position) - float(n.get("pick_priority")) * 3.0
		if d < best_d:
			best_d = d
			best = it
	current = best
	if best:
		act_btn.text = "E · " + best.prompt_text(player)
		act_btn.visible = true
	else:
		act_btn.visible = false


func do_interact() -> void:
	if current and current.can_interact(player):
		current.interact(player)


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("interact"):
		do_interact()
		get_viewport().set_input_as_handled()


## Delgets chirgeh = kamer ergvvleh (huruu ba hulganii zuun tovch)
func _on_view_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		_drag_idx = ev.index if ev.pressed else -1
	elif ev is InputEventScreenDrag and ev.index == _drag_idx:
		player.look(ev.relative * 0.006)
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		player.look(ev.relative * 0.005)
