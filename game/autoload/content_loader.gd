extends Node
## res://content/ dotorh JSON-uudiig unshina.
## Butets: aral -> buleg (chapter) -> uruu (room). Shine uruu nemehed kod uurchlohgui:
## JSON fail nemeed islands.json-ii tuhain bulgiin "rooms" jagsaaltad nerijg ni bichne.

const ROOT := "res://content/"

var islands: Array = []
var _cache := {}


func _ready() -> void:
	var data = _read_json(ROOT + "islands.json")
	if data is Dictionary:
		islands = data.get("islands", [])
		islands.sort_custom(func(a, b): return a.get("order", 0) < b.get("order", 0))
	else:
		push_error("islands.json unshij chadsangui")


func get_island(subject: String) -> Dictionary:
	for isl in islands:
		if isl["id"] == subject:
			return isl
	return {}


func chapters(subject: String) -> Array:
	return get_island(subject).get("chapters", [])


## c ni 1-ees ehelne
func chapter(subject: String, c: int) -> Dictionary:
	var chs := chapters(subject)
	return chs[c - 1] if c >= 1 and c <= chs.size() else {}


func room_count(subject: String, c: int) -> int:
	return chapter(subject, c).get("rooms", []).size()


func total_rooms(subject: String) -> int:
	var n := 0
	for ch in chapters(subject):
		n += ch.get("rooms", []).size()
	return n


## Neg uruunii asuultuud (c, r ni 1-ees ehelne)
func get_room(subject: String, c: int, r: int) -> Dictionary:
	var key := "%s/%d/%d" % [subject, c, r]
	if _cache.has(key):
		return _cache[key]
	var files: Array = chapter(subject, c).get("rooms", [])
	if r < 1 or r > files.size():
		return {}
	var data = _read_json(ROOT + subject + "/" + str(files[r - 1]))
	if not (data is Dictionary):
		return {}
	_cache[key] = data
	return data


## Arlyn oldvoruud (content/<subject>/artifacts.json). chapter > 0 bol tuhain bulgiinh l
func artifacts(subject: String, chapter_ := 0) -> Array:
	var key := "art/" + subject
	if not _cache.has(key):
		var path := ROOT + subject + "/artifacts.json"
		var d = _read_json(path) if FileAccess.file_exists(path) else null
		_cache[key] = d.get("items", []) if d is Dictionary else []
	if chapter_ == 0:
		return _cache[key]
	return _cache[key].filter(func(a): return int(a.get("chapter", 0)) == chapter_)


func artifact(subject: String, id: String) -> Dictionary:
	for a in artifacts(subject):
		if a["id"] == id:
			return a
	return {}


## Buleg gadaa uruutei yu (zone.outdoor = uruunii dugaar, 0 = baihgui)
func outdoor_room(subject: String, c: int) -> int:
	return int(chapter(subject, c).get("zone", {}).get("outdoor", 0))


func _read_json(path: String):
	if not FileAccess.file_exists(path):
		push_error("fail alga: " + path)
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))
