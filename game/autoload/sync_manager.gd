extends Node
## Offline-first sink.
## Oroldlogo, tuslamj hussen zereg buh uildel ehleed user://queue.json-d orno.
## Internet orj irehed /sync ruu ilgeene. Event burt davtagdashgui event_id baigaa tul
## dahin ilgeesen ch serverdeer davhardahgui.
## Neg utsand olon profile baij boloh tul neg udaad neg suragchiin event-iig ilgeene.

signal status_changed(pending: int, online: bool)

const QUEUE_PATH := "user://queue.json"
const CONFIG_PATH := "user://config.json"
const DEFAULT_API := "http://127.0.0.1:8000"   # deploy hiisnii daraa Render-iin URL-aar solino
const BATCH := 50
const RETRY_SEC := 30.0

var api_base := DEFAULT_API
var queue: Array = []
var online := false
var _busy := false
var _sending_code := ""
var _http: HTTPRequest
var _timer: Timer


func _ready() -> void:
	_load_config()
	var d = _read(QUEUE_PATH)
	if d is Array:
		queue = d
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	_timer = Timer.new()
	_timer.wait_time = RETRY_SEC
	_timer.autostart = true
	_timer.timeout.connect(try_sync)
	add_child(_timer)
	call_deferred("try_sync")


func pending() -> int:
	return queue.size()


## Asuult burt neg udaa (zuv hariulsan uyed). y = anh udaa zuv hariulsan eseh = attempts == 1
func log_attempt(q: Dictionary, subject: String, c: int, r: int, section: String,
		wrong_count: int, hints_used: int, sec: float) -> void:
	_push({
		"type": "attempt",
		"qid": q.get("qid", ""),
		"subject": subject,
		"chapter": c,
		"room": r,
		"skill_id": section,
		"difficulty": int(q.get("difficulty", 1)),
		"correct": true,
		"attempts": wrong_count + 1,
		"hints_used": hints_used,
		"sec": snappedf(sec, 0.1),
	})


func log_help_request(subject: String, c: int, r: int, qid: String) -> void:
	_push({"type": "help", "subject": subject, "chapter": c, "room": r, "qid": qid})


func _push(ev: Dictionary) -> void:
	var p := GameState.profile()
	ev["student_code"] = p.get("student_code", "")
	ev["class_code"] = p.get("class_code", "")
	ev["nickname"] = p.get("nickname", "")
	ev["event_id"] = "%s-%d-%d" % [p.get("id", "x"), Time.get_unix_time_from_system() * 1000, randi() % 100000]
	ev["ts"] = Time.get_unix_time_from_system()
	queue.append(ev)
	_save()
	status_changed.emit(queue.size(), online)
	try_sync()


func try_sync() -> void:
	if _busy:
		return
	# angiin kodgui event-uudiig (bagsh haraahan kod ugugui) daraa ni ilgeene
	var first := -1
	for i in queue.size():
		if str(queue[i].get("class_code", "")) != "":
			first = i
			break
	if first < 0:
		return
	_sending_code = queue[first]["student_code"]
	var batch := queue.filter(func(e): return e["student_code"] == _sending_code).slice(0, BATCH)
	var body := {
		"student_code": _sending_code,
		"class_code": batch[0]["class_code"],
		"nickname": batch[0].get("nickname", ""),
		"avatar": _avatar_of(_sending_code),   # bagshiin angid ijil dureer haragdana
		"events": batch,
	}
	_busy = true
	var err := _http.request(api_base + "/sync", ["Content-Type: application/json"],
		HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		_busy = false
		_set_online(false)


func _on_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_busy = false
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_set_online(false)
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if not (data is Dictionary):
		return
	var ok_ids: Array = data.get("accepted", [])
	queue = queue.filter(func(e): return not ok_ids.has(e["event_id"]))
	# server jinhene student_code ugsun bol profile bolon uldsen event-uudiig shinechilne
	var new_code: String = data.get("student_code", "")
	if new_code != "" and new_code != _sending_code:
		for p in GameState.profiles:
			if p["student_code"] == _sending_code:
				p["student_code"] = new_code
		for e in queue:
			if e["student_code"] == _sending_code:
				e["student_code"] = new_code
		SaveManager.save_profiles()
	_save()
	_set_online(true)
	if not ok_ids.is_empty():
		try_sync()


func _avatar_of(code: String) -> Dictionary:
	for p in GameState.profiles:
		if p["student_code"] == code:
			var av: Dictionary = p.get("avatar", {})
			# zuvhun harah heregtei hesgiig ilgeene
			return {"skin": av.get("skin", 0), "hair": av.get("hair", 0), "hair_col": av.get("hair_col", 0),
				"shirt": av.get("shirt", "#2f6fde"), "wear": av.get("wear", {})}
	return {}


func _set_online(v: bool) -> void:
	online = v
	status_changed.emit(queue.size(), online)


func _save() -> void:
	var f := FileAccess.open(QUEUE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(queue))


func _load_config() -> void:
	var d = _read(CONFIG_PATH)
	if d is Dictionary and d.has("api_base"):
		api_base = d["api_base"]


func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))
