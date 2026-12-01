class_name WorldScreen
extends Control
## 3D delgetsuudiin (aral, laboratori) niitleg heseg:
##   SubViewport + gerel + izometr kamer + yavgan dur + delgets deer darj yavah.
## Udamshuulsan script: _build_world() bolon _on_tap(hit) -iig bichne.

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
		cam.position = cam.position.lerp(player.position + cam_offset, 0.08)


func _snap_camera() -> void:
	var c := player.position if (follow and player) else cam_center
	cam.position = c + cam_offset
	cam.look_at(c, Vector3.UP)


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
