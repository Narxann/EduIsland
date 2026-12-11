extends Node3D
# Agaard hovj baigaa bolor - udaan ergeed deesh doosh hovno

@export var spin_speed := 0.4      # radian / sec
@export var bob_height := 0.6      # deesh doosh hovoh hemjee
@export var bob_speed := 1.2

var start_y := 0.0
var t := 0.0

func _ready():
	start_y = position.y
	t = randf() * 10.0  # buh bolor neg zereg hodlohgui baihaar

func _process(delta):
	t += delta
	rotate_y(spin_speed * delta)
	position.y = start_y + sin(t * bob_speed) * bob_height
