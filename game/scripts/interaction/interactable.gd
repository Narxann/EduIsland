class_name Interactable
extends Area3D
## Buh interactive objectiin SUURI (3D ertonts).
## Toglogch ene Area3D dotor orohod InteractionManager (world3d_screen) hamgiin oirhiig songood
## delgets deer neg prompt tovch haruulna:  [E]  <prompt_text()>
## E (eswel delgetsiin tovch) darahad interact(player) duudagdana.
##
## Shine interactive yum hiih:
##   extends Interactable
##   func prompt_text(player) -> String: return "Хаалга нээх"
##   func interact(player) -> void: ...

signal used(by: Node)

@export var prompt := "Харилцах"
@export var enabled := true
@export var pick_priority := 0     # hoyor davhatsval ih ni ehelj songogdono

var player_inside := false


func _ready() -> void:
	add_to_group("interactable")
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body is CharacterBody3D:
		player_inside = true
		_on_player_near(true)


func _on_body_exited(body: Node) -> void:
	if body is CharacterBody3D:
		player_inside = false
		_on_player_near(false)


## Udamshuulj bichne: delgets deer garah ug. "" bol prompt garahgui.
func prompt_text(_player: Node) -> String:
	return prompt


## Udamshuulj bichne: uildel.
func interact(player: Node) -> void:
	used.emit(player)


## Toglogch oirtoh/holdoh uyd (3D shoshgo, gerel g.m.)
func _on_player_near(_near: bool) -> void:
	pass


func can_interact(player: Node) -> bool:
	return enabled and player_inside and prompt_text(player) != ""
