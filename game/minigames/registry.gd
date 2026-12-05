class_name MiniGames
extends RefCounted
## Uruunii JSON-ii "game" talbariin ner -> togloomiin script.
## Shine togloom nemehdee end neg mor nemne. Ner ni baihgui bol "quiz" ajillana.

const REG := {
	"quiz": preload("res://minigames/quiz.gd"),
	"physics_circuit": preload("res://minigames/physics_circuit.gd"),
	"lab3d": preload("res://minigames/lab3d.gd"),
	"physics_ramp": preload("res://minigames/physics_ramp.gd"),
	"chem_neutralize": preload("res://minigames/chem_neutralize.gd"),
	"info_robot": preload("res://minigames/info_robot.gd"),
	"math_numberline": preload("res://minigames/math_numberline.gd"),
}


static func script_for(room: Dictionary) -> Script:
	return REG.get(str(room.get("game", "quiz")), REG["quiz"])
