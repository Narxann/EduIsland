class_name MiniGames
extends RefCounted
## Uruunii JSON-ii "game" talbariin ner -> togloomiin script.
## Shine togloom nemehdee end neg mor nemne. Ner ni baihgui bol "quiz" ajillana.

const REG := {
	"quiz": preload("res://minigames/quiz.gd"),
	"physics_circuit": preload("res://minigames/physics_circuit.gd"),
}


static func script_for(room: Dictionary) -> Script:
	return REG.get(str(room.get("game", "quiz")), REG["quiz"])
