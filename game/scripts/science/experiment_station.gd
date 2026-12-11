extends Area3D
# Tuurshiltiin tseg (station): toglogch oirtohod "E" prompt garna,
# E darahad daalgavriin tailbar (asuult) holo panel deer garna.
# Daraagiin shatand: E -> first-person mode, gar, bagaj hereglel (TODO)

signal station_used(station_id: String)

@export var station_id := "station"
@export var station_title := "Туршилт"
@export_multiline var task_text := ""

@onready var prompt: Label3D = $Prompt
@onready var info: Label3D = $Info
@onready var ring: MeshInstance3D = $Ring

var player_near := false
var t := 0.0

func _ready():
	prompt.visible = false
	info.visible = false
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)

func _on_enter(body):
	if body is CharacterBody3D:
		player_near = true
		prompt.visible = true

func _on_exit(body):
	if body is CharacterBody3D:
		player_near = false
		prompt.visible = false
		info.visible = false

func _unhandled_input(event):
	if player_near and event.is_action_pressed("interact"):
		info.visible = not info.visible
		station_used.emit(station_id)

func _process(delta):
	# tsagirag udaan anivchina - ene gazar interactive gedgiig haruulna
	t += delta
	ring.rotate_y(delta * 0.6)
	var s = 1.0 + sin(t * 2.0) * 0.04
	ring.scale = Vector3(s, 1, s)
