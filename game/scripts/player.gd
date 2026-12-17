extends CharacterBody3D
## Third-person player (KayKit Mage, CC0).
## Udirdlaga: WASD / joystick - yavah, Shift - guih, Space - usreh, hulgana/huruu chirgeh - kamer,
##            C - kameriin horim (3rd -> mor deeguur -> 1st person), mouse wheel - zoom.
## Uildel (E) ni InteractionManager-aar (world3d_screen.gd) damjina - player ooroo E barihgui.
## Yum barih: carry(node) / drop_to(pos) - bombog g.m. barugiin baruun gart (handslot.r) baina.

signal camera_mode_changed(mode: int)

enum CamMode { THIRD, SHOULDER, FIRST }

@export var walk_speed := 5.0
@export var run_speed := 9.0
@export var jump_velocity := 7.0
@export var mouse_sensitivity := 0.003
@export var turn_speed := 10.0
@export var fall_limit := -60.0   # ene ondroos doosh unaval respawn
@export var step_height := 0.4      # zam/shat-iin jijig ondor ruu avtomat garah
@export var start_yaw_deg := 0.0   # ehlehed kamer ali zug ruu harah (90 = akademi ruu)

@onready var cam_pivot: Node3D = $CamPivot
@onready var spring: SpringArm3D = $CamPivot/SpringArm3D
@onready var camera: Camera3D = $CamPivot/SpringArm3D/Camera3D
@onready var model: Node3D = $Model

var anim: AnimationPlayer
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") * 1.6
var spawn_point := Vector3.ZERO
var current_anim := ""
var body_prefix := "Mage_"

# gadna (joystick, delgetsiin tovch) oroltuud - world3d_screen bichne
var ext_move := Vector2.ZERO
var ext_run := false
var ext_jump := false
var controls_locked := false     # karta/asuult neegdsen uyd hodlohgui

# kamer
var cam_mode := CamMode.THIRD
var _tp_length := 7.0
var _cam_tween: Tween

# yum barih
var carried: Node3D = null
var _hand: Node3D = null
var fp_arms: FPArms = null      # 1st person beeliitei gar

# action animation (PickUp, Interact) toglogdoj baih uyd hodlohgvi
var _action_lock := 0.0

# suuliin ayulgui bairlal (unaval end butsna)
var _safe_pos := Vector3.ZERO
var _safe_t := 0.0


func _ready() -> void:
	spawn_point = global_position
	_safe_pos = global_position
	cam_pivot.rotation.y = deg_to_rad(start_yaw_deg)
	model.rotation.y = deg_to_rad(start_yaw_deg + 180.0)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		# import hiisen animation-uud loop-gui irdeg tul loop bolgono
		for n in ["Idle", "Walking_A", "Running_A", "Jump_Idle", "Sit_Chair_Idle"]:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_hide_props()
	_hand = _make_hand_slot()
	fp_arms = FPArms.new()
	fp_arms.name = "FPArms"
	fp_arms.visible = false
	camera.add_child(fp_arms)
	_tp_length = spring.spring_length
	play_anim("Idle")


## ALDAA ZASVAR: Mage.glb-d taiag, savaa, 2 nom bugd haragdaj baisan.
## Tuurshilt hiihed gar chuluu baih heregtei tul bugdiig nuuna.
func _hide_props() -> void:
	# bie-iin mesh (Mage_*, Knight_* ...)-ees busad (taiag, nom, zevseg) nuugdana
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if not mi.name.begins_with(body_prefix):
			mi.visible = false
	for n in ["Spellbook", "Spellbook_open", "1H_Wand", "2H_Staff"]:
		var p := model.find_child(n, true, false)
		if p:
			p.visible = false


## UI v2: songoson dvr (KayKit Adventurers, Mage-tei ijil yas/animatsi). Gameplay oorchlogdohgvi.
func set_character(id: String) -> void:
	var path := CharStyle.glb_path(id)
	if not ResourceLoader.exists(path):
		return
	var nm: Node3D = load(path).instantiate()
	nm.name = "Model"
	nm.transform = model.transform
	var parent := model.get_parent()
	parent.remove_child(model)
	model.queue_free()
	parent.add_child(nm)
	model = nm
	body_prefix = CharStyle.body_prefix(id)
	anim = CharStyle.ensure_anim(model)
	if anim:
		for n in ["Idle", "Walking_A", "Running_A", "Jump_Idle", "Sit_Chair_Idle"]:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	current_anim = ""
	_hide_props()
	CharStyle.apply(model, id)
	_hand = _make_hand_slot()
	if fp_arms:
		fp_arms.queue_free()
	fp_arms = FPArms.new()
	fp_arms.char_id = id
	fp_arms.name = "FPArms"
	fp_arms.visible = false
	camera.add_child(fp_arms)
	play_anim("Idle")


func _make_hand_slot() -> Node3D:
	# baruun gariin "handslot.r" bone deer yum barina
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("handslot.r") < 0:
		var n := Node3D.new()
		model.add_child(n)
		n.position = Vector3(0.3, 1.0, 0.4)
		return n
	var ba := BoneAttachment3D.new()
	ba.bone_name = "handslot.r"
	sk.add_child(ba)
	return ba


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			# baruun tovch - hulganiig barih (delgetsiin UI-g zuun tovchoor darna)
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom(-0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom(0.5)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(event.relative * mouse_sensitivity)
	if event.is_action_pressed("camera_mode"):
		cycle_camera()


## Kamer ergvvleh (hulgana, huruu chirgeh) - rad
func look(rel: Vector2) -> void:
	cam_pivot.rotate_y(-rel.x)
	var lo := -70.0 if cam_mode != CamMode.FIRST else -80.0
	var hi := 25.0 if cam_mode != CamMode.FIRST else 75.0
	spring.rotation.x = clamp(spring.rotation.x - rel.y, deg_to_rad(lo), deg_to_rad(hi))


func zoom(d: float) -> void:
	if cam_mode != CamMode.THIRD:
		return
	_tp_length = clamp(_tp_length + d, 3.0, 14.0)
	spring.spring_length = _tp_length


# ---------- kameriin 3 horim ----------

func cycle_camera() -> void:
	set_camera_mode((cam_mode + 1) % 3)


func set_camera_mode(m: int) -> void:
	cam_mode = m
	var length := _tp_length
	var off := Vector3(0, 1.6, 0)
	match m:
		CamMode.SHOULDER:
			length = 3.2
			off = Vector3(0, 1.75, 0)
		CamMode.FIRST:
			length = 0.0
			off = Vector3(0, 1.45, 0)
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(spring, "spring_length", length, 0.35)
	_cam_tween.tween_property(cam_pivot, "position", off, 0.35)
	_cam_tween.tween_property(camera, "h_offset", 0.9 if m == CamMode.SHOULDER else 0.0, 0.35)
	# 1st person: 3rd person-iin bie nuugdaj, beeliitei gar haragdana
	var fp := m == CamMode.FIRST
	_body_hidden = fp
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with(body_prefix):
			mi.visible = not fp
	fp_arms.visible = fp
	if carried:
		carried.reparent(hand_slot(), false)
		carried.position = Vector3.ZERO
	camera_mode_changed.emit(m)


## Odoogiin barih gar (1st person bol beeliitei gar)
func hand_slot() -> Node3D:
	return fp_arms.hand_slot if cam_mode == CamMode.FIRST and fp_arms and fp_arms.hand_slot else _hand


# ---------- yum barih ----------

func carry(obj: Node3D) -> void:
	if carried != null:
		return
	carried = obj
	if obj is RigidBody3D:
		obj.freeze = true
	obj.reparent(hand_slot(), false)
	obj.position = Vector3.ZERO
	play_action("PickUp", 0.7)
	AudioManager.play("pickup")


## Barij baigaa yumaa delhiin tseg deer tavina (butsaana)
func drop_to(parent: Node, global_pos: Vector3) -> Node3D:
	if carried == null:
		return null
	var obj := carried
	carried = null
	obj.reparent(parent, false)
	obj.global_position = global_pos
	obj.rotation = Vector3.ZERO
	play_action("Interact", 0.6)
	AudioManager.play("place")
	return obj


## Neg udaagiin uildel (PickUp, Interact, Use_Item, Cheer) - duustal hodlohgui
func play_action(n: String, lock_sec := 0.6) -> void:
	if cam_mode == CamMode.FIRST and fp_arms:
		fp_arms.reach()
	if anim == null or not anim.has_animation(n):
		return
	current_anim = n
	anim.play(n, 0.15)
	_action_lock = lock_sec


## Dotor orchind (lab) kamer hanad tulj toglogchiin tolgoi ruu orood malgai bvten delgetsiig haadag bsan.
## Kamer biend heterhii oirtvol bie-iig tvr nuuna (yum barisan bol tvvniig haruulsaar).
var _body_hidden := false
func _update_near_camera() -> void:
	if cam_mode == CamMode.FIRST:
		return
	# malgai (Mage) tolgoinoos deesh urt tul tseej ba malgainii oroi hoyuulangaas ni zai hemjine.
	# 1.15 baihad dulaanii tuvd malgai delgetsiig bvten haaj bsan (review) -> 1.6 bolgov
	var cp := camera.global_position
	var d := minf(cp.distance_to(global_position + Vector3(0, 1.4, 0)), cp.distance_to(global_position + Vector3(0, 2.1, 0)))
	var hide := d < 1.6
	if hide == _body_hidden:
		return
	_body_hidden = hide
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with(body_prefix):
			mi.visible = not hide


func _physics_process(delta: float) -> void:
	_update_near_camera()
	if not is_on_floor():
		velocity.y -= gravity * delta

	_action_lock = max(0.0, _action_lock - delta)
	var can_move := not controls_locked and _action_lock <= 0.0

	var want_jump := Input.is_action_just_pressed("jump") or ext_jump
	ext_jump = false
	if want_jump and is_on_floor() and can_move:
		velocity.y = jump_velocity
		play_anim("Jump_Start")

	# kameriin chigleld haritsangui hodolgoon (gar + joystick)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_dir += ext_move
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	if not can_move:
		input_dir = Vector2.ZERO
	var dir := cam_pivot.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)
	dir.y = 0
	var strength := clampf(input_dir.length(), 0.0, 1.0)
	dir = dir.normalized()
	var running := Input.is_action_pressed("sprint") or ext_run or strength > 0.95 and ext_move.length() > 0.95
	var speed := (run_speed if running else walk_speed) * (strength if ext_move.length() > 0.01 else 1.0)

	if dir.length() > 0.01:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		# model-iig yavj baigaa chiglel ruu ergvvlne (KayKit model +Z ruu harj bdag)
		var target := atan2(dir.x, dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, turn_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, walk_speed)
		velocity.z = move_toward(velocity.z, 0, walk_speed)
	# 1st person: bie kameriin zug ruu harna
	if cam_mode == CamMode.FIRST:
		model.rotation.y = cam_pivot.rotation.y + PI

	try_step_up(delta)
	move_and_slide()

	if _action_lock <= 0.0:
		if not is_on_floor():
			if current_anim != "Jump_Start" or not anim.is_playing():
				play_anim("Jump_Idle")
		elif dir.length() > 0.01:
			play_anim("Running_A" if running else "Walking_A")
		else:
			play_anim("Idle")

	# ayulgui bairlal hadgalah (0.5 s tutamd, gazar deer bol)
	_safe_t += delta
	if is_on_floor() and _safe_t > 0.5 and global_position.y > -2.0:
		_safe_t = 0.0
		_safe_pos = global_position
	# araliin gadna unaval suuliin ayulgui gazar ruu butsaana
	if global_position.y < fall_limit:
		respawn()


func respawn() -> void:
	var back := _safe_pos if _safe_pos != Vector3.ZERO else spawn_point
	global_position = back + Vector3(0, 0.5, 0)
	velocity = Vector3.ZERO


func play_anim(n: String) -> void:
	if anim == null or current_anim == n or not anim.has_animation(n):
		return
	current_anim = n
	anim.play(n, 0.2)


func try_step_up(delta: float) -> void:
	# Godot-d "step" baihgui tul jijig ondor (shat, zamyn hil) deer gar argaar garna
	if not is_on_floor():
		return
	var motion := Vector3(velocity.x, 0, velocity.z) * delta
	if motion.length() < 0.001:
		return
	if not test_move(global_transform, motion):
		return   # saadgui - yu ch hiihgui
	var up := Vector3(0, step_height, 0)
	if test_move(global_transform, up):
		return   # deer ni taaz bna
	var raised := global_transform.translated(up)
	if test_move(raised, motion):
		return   # hana - garah bolomjgui
	global_position += up + motion
	move_and_collide(Vector3(0, -step_height - 0.05, 0))
