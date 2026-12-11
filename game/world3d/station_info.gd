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


static func get_info(id: String) -> Dictionary:
	return all().get(id, {})
