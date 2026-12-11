extends Node
## Dyy (Kenney Interface + Impact Sounds, CC0).
##   AudioManager.play("click")  - ner -> file. Olon variant baival sanamsargui songono.
## Buh Button daragdahad avtomataar "click" dyy garna (SceneTree.node_added).

const UI := "res://assets/audio/kenney_interface/"
const IM := "res://assets/audio/kenney_impact/"
const SOUNDS := {
	"click": [UI + "click_001.ogg", UI + "click_002.ogg"],
	"open": [UI + "maximize_006.ogg"],
	"close": [UI + "minimize_006.ogg"],
	"select": [UI + "select_002.ogg"],
	"success": [UI + "confirmation_002.ogg"],
	"wrong": [UI + "error_004.ogg"],
	"hint": [UI + "question_002.ogg"],
	"toggle": [UI + "switch_002.ogg"],
	"beep": [UI + "tick_002.ogg"],
	"pickup": [IM + "impactSoft_medium_000.ogg", IM + "impactSoft_medium_001.ogg"],
	"place": [IM + "impactWood_light_000.ogg", IM + "impactWood_light_001.ogg"],
	"ball": [IM + "impactPlate_light_000.ogg", IM + "impactPlate_light_001.ogg"],
	"step": [IM + "footstep_grass_000.ogg", IM + "footstep_grass_001.ogg", IM + "footstep_grass_002.ogg"],
	"teleport": [UI + "glass_002.ogg"],
	"spark": [UI + "glitch_002.ogg"],
}
const POOL := 6

var enabled := true
var _players: Array = []
var _cache := {}
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	get_tree().node_added.connect(_on_node_added)


func play(name: String, volume_db := -6.0, pitch := 1.0) -> void:
	if not enabled or not SOUNDS.has(name):
		return
	var list: Array = SOUNDS[name]
	var path: String = list[randi() % list.size()]
	if not _cache.has(path):
		_cache[path] = load(path)
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % POOL
	p.stream = _cache[path]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()


func _on_node_added(n: Node) -> void:
	if n is BaseButton and not n.has_meta("no_click"):
		(n as BaseButton).pressed.connect(func(): play("click", -10.0))
