class_name AcademyZone
extends Node
## Shine Akademi (Gothic, bake hiigdsen) - araliin holuur tusdaa bvsd bairlana.
## Araliin hvvhed Akademiin tsaizni dergees "Академид орох" -> ene bvs ruu shiljine.
## Bvs dotor baihad aral nuugdana (hurdan), garahad bvgd butsaj haragdana.

const SCENE := "res://assets/academy/academy_v2.scn"
const ORIGIN := Vector3(0, 0, 900)          # araliin holuur (dalai deer)
const CASTLE := Vector3(-12, 0, 0)          # araliin Akademiin tsaiz (MagicAcademyIsle)
const RADIUS := 90.0

var screen: Node
var scene: Node3D
var academy: Node3D
var inside := false
var _hidden: Array = []
var _we: WorldEnvironment
var _env_island: Environment
var _env_academy: Environment


static func attach(world_scene: Node3D, world_screen: Node) -> AcademyZone:
	var z := AcademyZone.new()
	z.name = "AcademyZone"
	z.screen = world_screen
	z.scene = world_scene
	world_scene.add_child(z)
	z._build()
	return z


func _build() -> void:
	# Akademi dotor: dulaan, ivory ongond taarsan gerel (araliin hoh tengeriin gerel saaral bolgoj bsan)
	for c in scene.find_children("*", "WorldEnvironment", true, false):
		_we = c
		break
	if _we and _we.environment:
		_env_island = _we.environment
		_env_academy = _env_island.duplicate()
		_env_academy.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env_academy.ambient_light_color = Color("#EDE3D2")
		_env_academy.ambient_light_energy = 0.42
		_env_academy.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		_env_academy.tonemap_exposure = 0.84
		_env_academy.adjustment_enabled = true
		_env_academy.adjustment_saturation = 1.1
		_env_academy.adjustment_contrast = 1.05
		_env_academy.fog_enabled = false
	academy = load(SCENE).instantiate()
	academy.position = ORIGIN
	academy.visible = false
	scene.add_child(academy)
	# oroh: tsaizni omno
	var enter := PortalSpot.make("Академид орох", 11.0, func(): go_in())
	enter.position = CASTLE + Vector3(0, 1, 0)
	scene.add_child(enter)
	var sign := Label3D.new()
	sign.text = "Академи · Орох"
	sign.font_size = 72
	sign.outline_size = 12
	sign.pixel_size = 0.02
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = CASTLE + Vector3(0, 14, 0)
	sign.modulate = Color("#F3E6C4")
	scene.add_child(sign)
	# garah: hashaanii omnod tald
	var leave := PortalSpot.make("Арал руу буцах", 3.0, func(): go_out())
	leave.position = ORIGIN + (academy.get_node("Exit") as Node3D).position + Vector3(0, 1, 0)
	scene.add_child(leave)


func spawn_pos() -> Vector3:
	return ORIGIN + (academy.get_node("Spawn") as Node3D).position


func go_in() -> void:
	screen.travel_to(spawn_pos())
	var p: Node = screen.player
	p.cam_pivot.rotation.y = 0.0    # fasad ruu (hoid) harna


func go_out() -> void:
	screen.travel_to(CASTLE + Vector3(14, 0.3, 0))


func is_inside(pos: Vector3) -> bool:
	return Vector2(pos.x - ORIGIN.x, pos.z - ORIGIN.z - 10).length() < RADIUS


## Frame bvr: toglogch haana baigaagaas hamaarch aral/akademi-g haruulna (teleport, map bvgdend ajillana)
func sync(pos: Vector3) -> void:
	var now := is_inside(pos)
	if now == inside:
		return
	inside = now
	academy.visible = now
	if _we and _env_academy:
		_we.environment = _env_academy if now else _env_island
	if now:
		_hidden.clear()
		for c in scene.get_children():
			if c == academy or c == self or not (c is Node3D) or c is CharacterBody3D or c is DirectionalLight3D or c is WorldEnvironment or c is Camera3D or c is Interactable:
				continue
			if (c as Node3D).visible:
				(c as Node3D).visible = false
				_hidden.append(c)
	else:
		for c in _hidden:
			if is_instance_valid(c):
				(c as Node3D).visible = true
		_hidden.clear()
