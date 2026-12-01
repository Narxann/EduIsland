extends Node
## Togloomiin tuluv.
## Neg utsiig hed hed huuhed huvaaj heregledeg tul "profile" olon baij bolno.
## Odoo togloj bui profile-iin coin, medleg, yavts end baina.
## Coin bolon medlegiin onoog HEZEE CH holihgui (coin = delguur, medleg = bagshid haragdana).

signal changed

const DAILY_COIN_LIMIT := 200   # udurt avah coin-ii deed hyazgaar (eruul gamification)
const COIN_PER_QUESTION := 5
const COIN_PER_ROOM := 10
const AVATAR_COLORS := ["#2f6fde", "#c2378a", "#2c8a4f", "#e07a1f", "#7b52c7", "#0f8b8d"]

# profiles: [{id, nickname, class_code, student_code, color}]
var profiles: Array = []
var current_id := ""

# --- odoogiin profile-iin ugugdul ---
var coins := 0
var knowledge := 0
var coins_today := 0
var coins_day := ""
var last_subject := "physics"
# progress["physics"]["1.2"] = {"done": true, "stars": 3}   (buleg.uruu)
var progress := {}


func has_profile() -> bool:
	return current_id != ""


func profile() -> Dictionary:
	for p in profiles:
		if p["id"] == current_id:
			return p
	return {}


func add_profile(nickname: String, class_code: String) -> String:
	var id := "p%d%03d" % [Time.get_unix_time_from_system(), randi() % 1000]
	profiles.append({
		"id": id,
		"nickname": nickname,
		"class_code": class_code,
		"student_code": "local-%s" % id,   # serverd burtgegdehed jinhene kod irne
		"color": AVATAR_COLORS[profiles.size() % AVATAR_COLORS.size()],
	})
	SaveManager.save_profiles()
	switch_profile(id)
	return id


func switch_profile(id: String) -> void:
	current_id = id
	SaveManager.save_profiles()
	from_dict(SaveManager.load_progress(id))


# ---------- yavts ----------

func room_state(subject: String, c: int, r: int) -> Dictionary:
	return progress.get(subject, {}).get("%d.%d" % [c, r], {"done": false, "stars": 0})


func chapter_done(subject: String, c: int) -> bool:
	var n := ContentLoader.room_count(subject, c)
	if n == 0:
		return false
	for r in range(1, n + 1):
		if not room_state(subject, c, r)["done"]:
			return false
	return true


func chapter_done_rooms(subject: String, c: int) -> int:
	var k := 0
	for r in range(1, ContentLoader.room_count(subject, c) + 1):
		if room_state(subject, c, r)["done"]:
			k += 1
	return k


## Umnuh bulgee duusgahad guur zasagdaj daraagiin buleg neegdene
## Uruugui (haraahan belen bish) buleg-iig algasna.
func chapter_unlocked(subject: String, c: int) -> bool:
	for k in range(1, c):
		if ContentLoader.room_count(subject, k) > 0 and not chapter_done(subject, k):
			return false
	return true


## Uruu shugaman neegdene: umnuh uruugee duusgasan bol l neegdene
func room_unlocked(subject: String, c: int, r: int) -> bool:
	if not chapter_unlocked(subject, c):
		return false
	return r <= 1 or room_state(subject, c, r - 1)["done"]


func done_count(subject: String) -> int:
	var n := 0
	for k in progress.get(subject, {}):
		if progress[subject][k]["done"]:
			n += 1
	return n


## Daraagiin hiih uruu: {"c": 1, "r": 2} esvel {} (buh belen uruu duussan)
func next_room(subject: String) -> Dictionary:
	var chs := ContentLoader.chapters(subject)
	for c in range(1, chs.size() + 1):
		for r in range(1, ContentLoader.room_count(subject, c) + 1):
			if room_unlocked(subject, c, r) and not room_state(subject, c, r)["done"]:
				return {"c": c, "r": r}
	return {}


func complete_room(subject: String, c: int, r: int, stars: int) -> int:
	if not progress.has(subject):
		progress[subject] = {}
	var key := "%d.%d" % [c, r]
	var old: Dictionary = room_state(subject, c, r)
	progress[subject][key] = {"done": true, "stars": max(stars, old["stars"])}
	last_subject = subject
	var bonus := 0
	if not old["done"]:
		bonus = _give_coins(COIN_PER_ROOM)
	changed.emit()
	SaveManager.save_progress()
	return bonus


## Asuultad zuv hariulsan uyed. Medlegiin onoo: hurdaar bish, zuv hariult + hed oroldson-oor
func add_question_result(first_try: bool, used_hint: bool) -> Dictionary:
	var k := 10 if first_try else 5
	if used_hint:
		k = 3
	knowledge += k
	var c := _give_coins(COIN_PER_QUESTION)
	changed.emit()
	return {"knowledge": k, "coins": c}


func _give_coins(want: int) -> int:
	var today := Time.get_date_string_from_system()
	if coins_day != today:
		coins_day = today
		coins_today = 0
	var c: int = clampi(DAILY_COIN_LIMIT - coins_today, 0, want)
	coins += c
	coins_today += c
	return c


func to_dict() -> Dictionary:
	return {
		"coins": coins, "knowledge": knowledge, "coins_today": coins_today,
		"coins_day": coins_day, "progress": progress, "last_subject": last_subject,
	}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	knowledge = int(d.get("knowledge", 0))
	coins_today = int(d.get("coins_today", 0))
	coins_day = str(d.get("coins_day", ""))
	progress = d.get("progress", {})
	last_subject = str(d.get("last_subject", "physics"))
	changed.emit()
