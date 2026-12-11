extends Node3D
# Uulnuud araliig toirch udaan hodolno (todorhoi tseg toiroh)

@export var center := Vector3.ZERO
@export var orbit_speed := 0.01   # radian / sec, mash udaan
@export var bob_height := 0.8

var radius := 0.0
var angle := 0.0
var base_y := 0.0
var t := 0.0

func _ready():
	var flat = Vector2(position.x - center.x, position.z - center.z)
	radius = flat.length()
	angle = atan2(flat.y, flat.x)
	base_y = position.y
	t = randf() * 20.0

func _process(delta):
	t += delta
	angle += orbit_speed * delta
	position.x = center.x + cos(angle) * radius
	position.z = center.z + sin(angle) * radius
	position.y = base_y + sin(t * 0.3) * bob_height
