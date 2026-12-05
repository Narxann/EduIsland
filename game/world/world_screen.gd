class_name WorldScreen
extends Control
## 3D delgetsuudiin (aral, laboratori) niitleg heseg:
##   SubViewport + gerel + izometr kamer + yavgan dur + delgets deer darj yavah.
## Udamshuulsan script: _build_world() bolon _on_tap(hit) -iig bichne.
## joystick_mode = true bol Roblox shig: joystick-oor yavna, kamer duriin ard dagana,
## oir ochihod "Oroh" tovch garna (_nearby() ugnu), _can_walk() yavj boloh gazriig shalgana.

var main: Node
var args := {}

var vp: SubViewport
var world: Node3D
var cam: Camera3D
var player: Node3D
var cam_size := 22.0
var cam_offset := Vector3(14, 16, 14)
var floor_y := 0.0
var radius := 9.0            # dur yavj boloh hyazgaar (dugui)
var rect := Rect2()          # esvel tegsh untsugt (laboratori)
var speed := 5.0
var has_player := true      # delhii zurag deer dur hereggui
var follow := false         # kamer durig dagah uu (ugui bol cam_center deer togtmol)
var cam_center := Vector3.ZERO
var joystick_mode := false
var chase_offset := Vector3(0, 7.0, 8.5)   # joystick_mode: kamer duriin ard, deer

var joy: VJoystick
var _act_btn: Button
var _act_cb: Callable
var _act_text := ""
var _pin: Node3D

var _target := Vector3.ZERO
var _arrive: Callable
var _walk_t := 0.0
var _sheet_title: Label
var _sheet_k: Label
var _sheet_btn: Button


func _ready() -> void:
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cont.mouse_filter = Control.MOUSE_FILTER_STOP
	cont.gui_input.connect(_on_input)
	add_child(cont)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true   # ard ni main-iin tenger (gradient) haragdana
	cont.add_child(vp)

	world = Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#dcefff")
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_color = Color("#fff1dc")
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	world.add_child(sun)

	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH   # utas bosoo: urgunuur ni bagtaana
	cam.size = cam_size
	cam.near = 0.1
	cam.far = 200
	world.add_child(cam)

	_build_world()

	if joystick_mode:
		# Roblox shig: perspective kamer duriin ard
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.fov = 55
		follow = true
		_build_controls()

	if has_player:
		player = LP.kid(GameState.avatar())
		world.add_child(player)
		player.position = _start_pos()
		_target = player.position
	_snap_camera()


# ---------- udamshuulj bichih ----------

func _build_world() -> void:
	pass


## Jil bur kadrt duudagdana (animation)
func _tick(_delta: float) -> void:
	pass


func _start_pos() -> Vector3:
	return Vector3(0, floor_y, 0)


func _on_tap(_hit: Vector3) -> void:
	pass


# ---------- yavah ----------

func walk_to(pos: Vector3, cb: Callable = Callable()) -> void:
	var p := Vector3(pos.x, floor_y, pos.z)
	if rect.size != Vector2.ZERO:
		p.x = clampf(p.x, rect.position.x, rect.end.x)
		p.z = clampf(p.z, rect.position.y, rect.end.y)
	else:
		var flat := Vector2(p.x, p.z)
		if flat.length() > radius:
			flat = flat.normalized() * radius
			p = Vector3(flat.x, floor_y, flat.y)
	_target = p
	_arrive = cb


func _process(delta: float) -> void:
	_tick(delta)
	if player == null:
		return
	if joystick_mode:
		_joy_move(delta)
		if _pin:
			_pin.position.y = _pin.get_meta("base_y", 3.0) + sin(Time.get_ticks_msec() / 300.0) * 0.25
			_pin.rotation.y += delta * 1.5
	var to := _target - player.position
	to.y = 0
	if to.length() > 0.05:
		var step: float = min(to.length(), speed * delta)
		player.position += to.normalized() * step
		player.rotation.y = lerp_angle(player.rotation.y, atan2(to.x, to.z), 0.3)
		_walk_t += delta * 12.0
		player.position.y = floor_y + absf(sin(_walk_t)) * 0.12
	else:
		player.position.y = floor_y
		if _arrive.is_valid():
			var cb := _arrive
			_arrive = Callable()
			cb.call()
	if follow:
		var off := chase_offset if joystick_mode else cam_offset
		cam.position = cam.position.lerp(player.position + off, 0.1)


func _snap_camera() -> void:
	var c := player.position if (follow and player) else cam_center
	if joystick_mode and player:
		cam.position = c + chase_offset
		cam.look_at(c + Vector3(0, 1.0, 0), Vector3.UP)
		return
	cam.position = c + cam_offset
	cam.look_at(c, Vector3.UP)


# ---------- joystick (Roblox shig) ----------

## Yavj boloh gazar uu? (udamshuulj bichne: aral, guur, laboratoriin shal)
func _can_walk(p: Vector3) -> bool:
	if rect.size != Vector2.ZERO:
		return rect.has_point(Vector2(p.x, p.z))
	return Vector2(p.x, p.z).length() <= radius


## Dur oir baigaa zuil: {"text": "Лаб руу орох", "cb": Callable} esvel {}
func _nearby() -> Dictionary:
	return {}


func _joy_move(delta: float) -> void:
	var v := joy.value if joy else Vector2.ZERO
	# komp'yuter deer WASD / sum
	var k := Vector2(
		float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if k != Vector2.ZERO:
		v = k.normalized()
	if v.length() > 0.08:
		_arrive = Callable()   # joystick ashiglaval avtomat yavalt zogsono
		var mv := Vector3(v.x, 0, v.y) * speed * delta
		var p := player.position
		# hana/ireg murguvul hajuu tiish gulsna
		if _can_walk(p + mv):
			p += mv
		elif _can_walk(p + Vector3(mv.x, 0, 0)):
			p.x += mv.x
		elif _can_walk(p + Vector3(0, 0, mv.z)):
			p.z += mv.z
		player.position = Vector3(p.x, player.position.y, p.z)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(v.x, v.y), 0.25)
		_walk_t += delta * 12.0
		player.position.y = floor_y + absf(sin(_walk_t)) * 0.12
		_target = player.position
	_update_action()


func _update_action() -> void:
	var n := _nearby()
	var txt: String = n.get("text", "")
	if txt == _act_text:
		return
	_act_text = txt
	_act_cb = n.get("cb", Callable())
	if _act_btn:
		_act_btn.visible = txt != ""
		_act_btn.text = txt


func _build_controls() -> void:
	var m := UI.margin(24, 0, 24, 24)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var v := UI.vbox()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var sp := UI.spacer()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	var h := UI.hbox()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	joy = VJoystick.new()
	h.add_child(joy)
	var sp2 := UI.spacer()
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(sp2)
	_act_btn = UI.primary("")
	_act_btn.custom_minimum_size = Vector2(260, 130)
	_act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_act_btn.visible = false
	_act_btn.pressed.connect(func(): if _act_cb.is_valid(): _act_cb.call())
	h.add_child(_act_btn)


## Daraagiin zorilgo deer altan "pin" (prototype shig)
func set_pin(pos: Vector3) -> void:
	if _pin == null:
		_pin = Node3D.new()
		var cone := LP.cyl(0.0, 0.32, 0.7, 10, Color("#f2b705"))
		cone.rotation.x = PI
		_pin.add_child(cone)
		_pin.add_child(LP.sphere(0.34, Color("#f2b705"), Vector3(0, 0.5, 0), 10))
		world.add_child(_pin)
	_pin.position = pos
	_pin.set_meta("base_y", pos.y)


func _on_input(ev: InputEvent) -> void:
	var pressed := false
	var pos := Vector2.ZERO
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
		pos = ev.position
	elif ev is InputEventScreenTouch and ev.pressed:
		pressed = true
		pos = ev.position
	if not pressed:
		return
	var o := cam.project_ray_origin(pos)
	var d := cam.project_ray_normal(pos)
	if absf(d.y) < 0.0001:
		return
	var t := (floor_y - o.y) / d.y
	_on_tap(o + d * t)


# ---------- dood sheet ----------

func build_sheet(k: String, title: String, btn: String, cb: Callable, extra: Array = []) -> void:
	if joystick_mode:
		_top_card(k, title, btn, cb, extra)
		return
	var m := UI.margin(24, 0, 24, 24)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var v := UI.vbox()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var sp := UI.spacer()
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sp)
	if not extra.is_empty():
		var row := UI.hbox(12)
		row.alignment = BoxContainer.ALIGNMENT_END
		for e in extra:
			var b := UI.ghost(e[0], 24)
			b.custom_minimum_size = Vector2(0, 72)
			b.pressed.connect(e[1])
			row.add_child(b)
		v.add_child(row)
	var c := UI.card()
	v.add_child(c)
	var h := UI.hbox(20)
	c.add_child(h)
	var t := UI.vbox(2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_k = UI.label(k, 24, UI.QUIET, 800)
	_sheet_title = UI.label(title, 30, UI.INK, 900)
	t.add_child(_sheet_k)
	t.add_child(_sheet_title)
	h.add_child(t)
	_sheet_btn = UI.primary(btn)
	_sheet_btn.custom_minimum_size.x = 200
	_sheet_btn.disabled = not cb.is_valid()
	if cb.is_valid():
		_sheet_btn.pressed.connect(cb)
	h.add_child(_sheet_btn)


## joystick_mode: zorilgiin kart deed tald (dood tal joystick-d)
func _top_card(k: String, title: String, btn: String, cb: Callable, extra: Array) -> void:
	var m := UI.margin(24, 0, 24, 0)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(m)
	var v := UI.vbox(10)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var c := UI.card(Color(1, 1, 1, 0.93), 28)
	v.add_child(c)
	var h := UI.hbox(14)
	c.add_child(h)
	var t := UI.vbox(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sheet_k = UI.label(k, 22, UI.QUIET, 800)
	_sheet_title = UI.label(title, 26, UI.INK, 900)
	t.add_child(_sheet_k)
	t.add_child(_sheet_title)
	h.add_child(t)
	_sheet_btn = UI.ghost("Очих" if cb.is_valid() else btn, 24)
	_sheet_btn.custom_minimum_size = Vector2(140, 76)
	_sheet_btn.disabled = not cb.is_valid()
	if cb.is_valid():
		_sheet_btn.pressed.connect(cb)
	h.add_child(_sheet_btn)
	if not extra.is_empty():
		var row := UI.hbox(10)
		row.alignment = BoxContainer.ALIGNMENT_END
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for e in extra:
			var b := UI.ghost(e[0], 22)
			b.custom_minimum_size = Vector2(0, 64)
			b.pressed.connect(e[1])
			row.add_child(b)
		v.add_child(row)
