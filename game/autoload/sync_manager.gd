extends Node
## Offline-first sink.
## Oroldlogo, tuslamj hussen zereg buh uildel ehleed user://queue.json-d orno.
## Internet orj irehed /sync ruu ilgeene. Event burt davtagdashgui event_id baigaa tul
## dahin ilgeesen ch serverdeer davhardahgui.
## Neg utsand olon profile baij boloh tul neg udaad neg suragchiin event-iig ilgeene.

signal status_changed(pending: int, online: bool)
## Bagshiin daalgavar (Teacher Web v2, Phase 3) shinechlegdehed
signal assignments_changed
## Angid elselt: "pending" (bagsh batlahyg huleej baina), "active", "rejected", "removed"
signal enrollment_changed(status: String)
## Shine APK garsan (info = {"version_code", "version_name", "url", "notes"})
signal update_available(info: Dictionary)

const QUEUE_PATH := "user://queue.json"
# server "ene angi/suragch buruu" (4xx) gej butsaasan event-uud. Ustgahgui, tusad ni hadgalna
const PARKED_PATH := "user://queue_parked.json"
# dahin ilgeeh utgagui aldaanuud: 400 buruu ugugdul, 404 angi alga, 409, 422
const PARK_CODES := [400, 404, 409, 422]
const ASSIGN_PATH := "user://assignments.json"         # suragch bureer suuld tatsan daalgavar (offline-d haragdana)
const OUTBOX_PATH := "user://assignment_outbox.json"   # internetgui uyed ilgeesen hariult
const ASSIGN_REFRESH_SEC := 60.0
const HEARTBEAT_SEC := 30.0      # server 90 sek dotor heartbeat ireegui bol offline gej uzne
const CONFIG_PATH := "user://config.json"
const DEFAULT_API := "https://eduisland-api.onrender.com"   # Render backend. Local test: user://config.json-d api_base
const BATCH := 50
const RETRY_SEC := 30.0
## Ene APK-iin huvilbar. export_presets.cfg-iin version/code, version/name-tei IJIL baih yostoi.
const APP_VERSION_CODE := 2
const APP_VERSION_NAME := "1.0.0"

var api_base := DEFAULT_API
var queue: Array = []
var parked: Array = []        # gatssan event-uud, apk neeh burt neg udaa dahin oroldono
var online := false
var _busy := false
var _sending_code := ""
var _http: HTTPRequest
var _timer: Timer
# ---- daalgavar ----
var assignments := {}        # student_code -> {"list": [...], "fetched_at": unix}
var outbox: Array = []       # [{assignment_id, class_code, student_code, answers, ts}]
var _ahttp: HTTPRequest
var _abusy := false
var _areq := {}              # odoo yavj bui huselt: {"kind": "fetch"/"submit", ...}
var _last_fetch := 0.0
# ---- heartbeat (bagshiin virtual angiin online tuluv) ----
var _hhttp: HTTPRequest
var _htimer: Timer
var _session := {}           # {"id", "student_code", "class_code"} - togloom neelt/profile bureer shine
var _paused := false
# ---- shine huvilbar shalgah ----
var _uhttp: HTTPRequest
var update_info := {}        # hooson = shine huvilbar baihgvi


func _ready() -> void:
	_load_config()
	var d = _read(QUEUE_PATH)
	if d is Array:
		queue = d
	# umnuh udaa gatssan event-uudyg dahin neg oroldono (bagsh angiig dahin uusgesen gh met)
	var pk = _read(PARKED_PATH)
	if pk is Array and not pk.is_empty():
		queue.append_array(pk)
		_save_json(PARKED_PATH, [])
		_save()
	_http = HTTPRequest.new()
	_http.timeout = 15.0
	add_child(_http)
	_http.request_completed.connect(_on_done)
	_ahttp = HTTPRequest.new()
	_ahttp.timeout = 15.0
	add_child(_ahttp)
	_ahttp.request_completed.connect(_on_assign_done)
	_hhttp = HTTPRequest.new()
	_hhttp.timeout = 10.0
	add_child(_hhttp)
	_htimer = Timer.new()
	_htimer.wait_time = HEARTBEAT_SEC
	_htimer.autostart = true
	_htimer.timeout.connect(heartbeat)
	add_child(_htimer)
	call_deferred("heartbeat")
	var a = _read(ASSIGN_PATH)
	if a is Dictionary:
		assignments = a
	var o = _read(OUTBOX_PATH)
	if o is Array:
		outbox = o
	_timer = Timer.new()
	_timer.wait_time = RETRY_SEC
	_timer.autostart = true
	_timer.timeout.connect(func():
		try_sync()
		try_assignments())
	add_child(_timer)
	call_deferred("try_sync")
	_uhttp = HTTPRequest.new()
	_uhttp.timeout = 10.0
	add_child(_uhttp)
	_uhttp.request_completed.connect(_on_version)
	call_deferred("check_update")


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
	if result == HTTPRequest.RESULT_SUCCESS and PARK_CODES.has(code):
		# server holbogdson ch ene suragchiin event-uudyg huleej avahgui baina.
		# Umnu ni ene event daraallyn ehend gatsaj, busad suragchiin sync-iig buten zogsoodog baisan.
		# Odoo tedgeeriig parked ruu zuuj, uldsen daraallyg urgeljluulne.
		var bad_code := _sending_code
		var bad_class := ""
		for e in queue:
			if e["student_code"] == bad_code and str(e.get("class_code", "")) != "":
				bad_class = str(e["class_code"])
				break
		var stuck := queue.filter(func(e): return e["student_code"] == bad_code and str(e.get("class_code", "")) == bad_class)
		parked.append_array(stuck)
		queue = queue.filter(func(e): return not (e["student_code"] == bad_code and str(e.get("class_code", "")) == bad_class))
		_save_json(PARKED_PATH, parked)
		_save()
		push_warning("SyncManager: %d event parked (server %d)" % [stuck.size(), code])
		_set_online(true)
		try_sync()
		return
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
		for o in outbox:
			if o["student_code"] == _sending_code:
				o["student_code"] = new_code
		_save_json(OUTBOX_PATH, outbox)
		SaveManager.save_profiles()
	# elseltiin tuluv (server: Phase 6). Huuchin server ilgeedeggui bol "active" gej uzne
	var enr := str(data.get("enrollment", "active"))
	var code_now := new_code if new_code != "" else _sending_code
	for p in GameState.profiles:
		if p["student_code"] == code_now and str(p.get("enrollment", "active")) != enr:
			p["enrollment"] = enr
			SaveManager.save_profiles()
			if p["id"] == GameState.current_id:
				enrollment_changed.emit(enr)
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
	if v:
		try_assignments()


# ---------- heartbeat ----------
# Togloom idevhtei neegdsen baih uyed 30 sek tutamd ilgeene. Haagdah, ard garah (Android) uyed "ended".
# Offline queue-d oruulahgui: online tuluv zuvhun odoo baigaa holbolttoi uyed utgatai.
# Suragchiin huviin medeelel ilgeehgui: zuvhun kod, session id.

func heartbeat(state := "active") -> void:
	if _paused and state == "active":
		return
	var p := GameState.profile()
	var code := str(p.get("student_code", ""))
	var cls := str(p.get("class_code", ""))
	var ok := cls != "" and code != "" and not code.begins_with("local-") and str(p.get("enrollment", "active")) == "active"
	# profile solison bol umnuh session-iig duusgana
	if not _session.is_empty() and _session["student_code"] != code:
		_post_heartbeat(_session, "ended")
		_session = {}
	if not ok:
		return
	if _session.is_empty():
		_session = {"id": "%s-%d-%06d" % [str(p.get("id", "p")), Time.get_unix_time_from_system(), randi() % 1000000],
			"student_code": code, "class_code": cls}
	_post_heartbeat(_session, state)


func _post_heartbeat(sess: Dictionary, state: String) -> void:
	if _hhttp.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_hhttp.cancel_request()
	var body := {"student_code": sess["student_code"], "class_code": sess["class_code"], "session_id": sess["id"], "state": state}
	_hhttp.request(api_base + "/presence/heartbeat", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			if not _session.is_empty():
				_post_heartbeat(_session, "ended")
			_paused = what == NOTIFICATION_APPLICATION_PAUSED
		NOTIFICATION_APPLICATION_RESUMED:
			_paused = false
			heartbeat()


# ---------- bagshiin daalgavar ----------
# Teacher Web-ees ilgeesen daalgavriig tatna. Internetgui bol suuld tatsan jagsaalt haragdana,
# ilgeesen hariult outbox-d hadgalagdaj internet orj irehed yavna (event_id shig davhardahgui:
# server (assignment_id, student_code)-oor neg l hariult hadgalna).

## Odoogiin suragchiin daalgavar (cache). Outbox-d baigaa bol "pending" tuluvtei.
func my_assignments() -> Array:
	var p := GameState.profile()
	var code := str(p.get("student_code", ""))
	var list: Array = assignments.get(code, {}).get("list", [])
	var out := []
	for a in list:
		var x: Dictionary = a.duplicate(true)
		for o in outbox:
			if o["assignment_id"] == x["assignment_id"] and o["student_code"] == code:
				x["status"] = "pending"
		out.append(x)
	return out


func assignments_fetched_at() -> float:
	var code := str(GameState.profile().get("student_code", ""))
	return float(assignments.get(code, {}).get("fetched_at", 0.0))


## Server-ees daalgavar tatah bolomjtoi yu (angiin kod, server ugsun suragchiin kod heregtei)
func can_fetch_assignments() -> bool:
	var p := GameState.profile()
	var code := str(p.get("student_code", ""))
	return str(p.get("class_code", "")) != "" and code != "" and not code.begins_with("local-") and enrollment() == "active"


## Odoogiin suragchiin angid elseltiin tuluv (sync hiigdeegui bol "active" gej uzne)
func enrollment() -> String:
	return str(GameState.profile().get("enrollment", "active"))


func try_assignments(force := false) -> void:
	if _abusy:
		return
	if not outbox.is_empty():
		_send_outbox()
		return
	if not can_fetch_assignments():
		return
	var now := Time.get_unix_time_from_system()
	if not force and now - _last_fetch < ASSIGN_REFRESH_SEC:
		return
	var p := GameState.profile()
	var url := "%s/student/assignments?class_code=%s&student_code=%s" % [api_base,
		str(p["class_code"]).uri_encode(), str(p["student_code"]).uri_encode()]
	_areq = {"kind": "fetch", "student_code": str(p["student_code"])}
	_abusy = true
	_last_fetch = now
	if _ahttp.request(url) != OK:
		_abusy = false


## Hariult ilgeeh. Ehleed outbox-d hadgalna (internetgui ch aldagdahgui), daraa ni ilgeene.
func submit_assignment(assignment_id: String, answers: Array) -> void:
	var p := GameState.profile()
	var code := str(p.get("student_code", ""))
	outbox = outbox.filter(func(o): return not (o["assignment_id"] == assignment_id and o["student_code"] == code))
	outbox.append({"assignment_id": assignment_id, "class_code": str(p.get("class_code", "")),
		"student_code": code, "answers": answers.map(func(x): return str(x).substr(0, 300)),
		"ts": Time.get_unix_time_from_system()})
	_save_json(OUTBOX_PATH, outbox)
	assignments_changed.emit()
	try_assignments()


func _send_outbox() -> void:
	# server jinhene kod ugugduugui (local-) hariultyg daraa ni ilgeene
	var o: Dictionary = {}
	for x in outbox:
		if not str(x["student_code"]).begins_with("local-") and str(x["class_code"]) != "":
			o = x
			break
	if o.is_empty():
		return
	_areq = {"kind": "submit", "assignment_id": o["assignment_id"], "student_code": o["student_code"]}
	_abusy = true
	var body := {"class_code": o["class_code"], "student_code": o["student_code"], "answers": o["answers"]}
	var err := _ahttp.request("%s/student/assignments/%s/submit" % [api_base, str(o["assignment_id"]).uri_encode()],
		["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body))
	if err != OK:
		_abusy = false


func _on_assign_done(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_abusy = false
	var req := _areq
	_areq = {}
	if result != HTTPRequest.RESULT_SUCCESS:
		return   # internetgui: outbox, cache hevee uldene
	var data = JSON.parse_string(body.get_string_from_utf8())
	if req.get("kind") == "fetch":
		if code == 200 and data is Dictionary:
			assignments[req["student_code"]] = {"list": data.get("assignments", []), "fetched_at": Time.get_unix_time_from_system()}
			_save_json(ASSIGN_PATH, assignments)
			assignments_changed.emit()
		return
	# submit: 200 = hadgalagdsan. 404/409/422 = dahin ilgeeh utgagui (daalgavar ustsan, bagsh unelsen) -> outbox-oos hasna
	if code == 200 or code == 404 or code == 409 or code == 422:
		outbox = outbox.filter(func(o): return not (o["assignment_id"] == req["assignment_id"] and o["student_code"] == req["student_code"]))
		_save_json(OUTBOX_PATH, outbox)
		_last_fetch = 0.0
		assignments_changed.emit()
		try_assignments(true)


func _save_json(path: String, v) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(v))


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


# ---------- shine huvilbar ----------
# APK-g Play Store-oos gadna suulgasan tul Android chimeegvi shinechilj chadahgvi.
# Internet baival server-ees suuliin huvilbaryg asuugaad, shine bol "Tatah" tovch haruulna.
# Suragch ooroo suulgana. Neg keystore-oor gariin vseg zursan bol ugugdul hevereeree vldene.

func check_update() -> void:
	if OS.has_feature("web") or OS.has_feature("editor"):
		return   # web demo vrgelj shine, editor-t shalgah heregtei
	if _uhttp.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return
	_uhttp.request(api_base + "/app/version")


func _on_version(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		return   # offline - daraa dahin (togloom dahin neehed)
	var d = JSON.parse_string(body.get_string_from_utf8())
	if d is Dictionary:
		handle_version(d)


## Test-d ch duudna
func handle_version(d: Dictionary) -> void:
	if int(d.get("version_code", 0)) > APP_VERSION_CODE and str(d.get("url", "")) != "":
		update_info = d
		update_available.emit(d)
