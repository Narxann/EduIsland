extends CharacterBody3D
# Third-person player: WASD, mouse-aar kamer, Space - usreh, Shift - guih
# Model ni KayKit Mage (CC0). Animation: Idle / Walking_A / Running_A / Jump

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
@onready var model: Node3D = $Model

var anim: AnimationPlayer
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity") * 1.6
var spawn_point := Vector3.ZERO
var current_anim := ""

func _ready():
	spawn_point = global_position
	cam_pivot.rotation.y = deg_to_rad(start_yaw_deg)
	model.rotation.y = deg_to_rad(start_yaw_deg + 180.0)
	anim = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anim:
		# import hiisen animation-uud loop-gui irdeg tul loop bolgono
		for n in ["Idle", "Walking_A", "Running_A", "Jump_Idle"]:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	play_anim("Idle")

func _unhandled_input(event):
	# click hiihed mouse-iig barina, Esc - suldlene
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cam_pivot.rotate_y(-event.relative.x * mouse_sensitivity)
		spring.rotation.x = clamp(spring.rotation.x - event.relative.y * mouse_sensitivity, deg_to_rad(-70), deg_to_rad(25))
	# mouse wheel - kamer oirtuulah/holduulah
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			spring.spring_length = max(3.0, spring.spring_length - 0.5)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			spring.spring_length = min(14.0, spring.spring_length + 0.5)

func _physics_process(delta):
	if not is_on_floor():
		velocity.y -= gravity * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		play_anim("Jump_Start")

	# kameriin chigleld haritsangui hodolgoon
	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir = (cam_pivot.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y))
	dir.y = 0
	dir = dir.normalized()
	var running = Input.is_action_pressed("sprint")
	var speed = run_speed if running else walk_speed

	if dir.length() > 0.01:
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		# model-iig yavj baigaa chiglel ruu ergvvlne (KayKit model +Z ruu harj bdag)
		var target = atan2(dir.x, dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, turn_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, speed * 0.5)
		velocity.z = move_toward(velocity.z, 0, speed * 0.5)

	try_step_up(delta)
	move_and_slide()

	# animation songoh
	if not is_on_floor():
		if current_anim != "Jump_Start" or not anim.is_playing():
			play_anim("Jump_Idle")
	elif dir.length() > 0.01:
		play_anim("Running_A" if running else "Walking_A")
	else:
		play_anim("Idle")

	# araliin gadna unaval ehleh tseg ruu butsaana
	if global_position.y < fall_limit:
		global_position = spawn_point
		velocity = Vector3.ZERO

func play_anim(n: String):
	if anim == null or current_anim == n or not anim.has_animation(n):
		return
	current_anim = n
	anim.play(n, 0.2)

func try_step_up(delta):
	# Godot-d "step" baihgui tul jijig ondor (shat, zamyn hil) deer gar argaar garna
	if not is_on_floor():
		return
	var motion = Vector3(velocity.x, 0, velocity.z) * delta
	if motion.length() < 0.001:
		return
	if not test_move(global_transform, motion):
		return   # saadgui - yu ch hiihgui
	var up = Vector3(0, step_height, 0)
	if test_move(global_transform, up):
		return   # deer ni taaz bna
	var raised = global_transform.translated(up)
	if test_move(raised, motion):
		return   # hana - garah bolomjgui
	global_position += up + motion
	move_and_collide(Vector3(0, -step_height - 0.05, 0))
