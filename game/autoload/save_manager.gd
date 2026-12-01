extends Node
## Offline hadgalalt.
##   user://profiles.json      -> profile-uudiin jagsaalt + odoo hen togloj baigaa
##   user://save_<id>.json     -> tuhain profile-iin coin, medleg, yavts

const PROFILES_PATH := "user://profiles.json"


func _ready() -> void:
	var d = _read(PROFILES_PATH)
	if d is Dictionary:
		GameState.profiles = d.get("profiles", [])
		var cur: String = d.get("current", "")
		if cur != "":
			GameState.current_id = cur
			GameState.from_dict(load_progress(cur))


func save_profiles() -> void:
	_write(PROFILES_PATH, {"profiles": GameState.profiles, "current": GameState.current_id})


func save_progress() -> void:
	if GameState.current_id != "":
		_write("user://save_%s.json" % GameState.current_id, GameState.to_dict())


func load_progress(id: String) -> Dictionary:
	var d = _read("user://save_%s.json" % id)
	return d if d is Dictionary else {}


## Testend ashiglana: buh hadgalaltiig ustgana
func reset_all() -> void:
	var dir := DirAccess.open("user://")
	if dir:
		for f in dir.get_files():
			if f.ends_with(".json"):
				dir.remove(f)
	GameState.profiles = []
	GameState.current_id = ""
	GameState.from_dict({})


func _write(path: String, data) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("hadgalj chadsangui: %s" % path)
		return
	f.store_string(JSON.stringify(data, "  "))


func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))
