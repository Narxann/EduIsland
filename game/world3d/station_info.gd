class_name StationInfo
## content/world3d/stations.json-iig neg udaa unshij station-ii medeelel ogno.

const PATH := "res://content/world3d/stations.json"
static var _data := {}


static func all() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary:
				_data = j.get("stations", {})
	return _data


## Zuvhun belen ("ready") station-uud. Gazriin zurag, yavts hoyulaa ene toog hereglene
## (umnu ni gazriin zurag 10, yavts 8 gej uur uur too haruulj bsan)
static func ready_ids() -> Array:
	var ids := []
	for id in all():
		if all()[id].get("status", "") == "ready":
			ids.append(id)
	return ids


static func done_ready() -> int:
	var n := 0
	for id in ready_ids():
		if GameState.done_stations.has(id):
			n += 1
	return n


static func get_info(id: String) -> Dictionary:
	return all().get(id, {})
