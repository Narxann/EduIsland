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
const SKINS := ["#f1c9a5", "#e0a77a", "#c98d62", "#a86f48"]
const HAIR_COLORS := ["#1f1a17", "#3a2418", "#6b4226", "#c9a24a", "#9aa0a6"]
const HAIR_STYLES := ["Богино", "Урт", "Боодолтой", "Сэгсгэр"]

## Delguur: coin-oor avna. Uniin dun togtmol, sanamsargui (gacha) zuil BAIHGUI, jinhene mungu BAIHGUI.
## unlock: medlegiin onoo hureltsehed neegdene (unegui). "Erdemtnii halat" = shiidver #7.
const SHOP := [
	{"id": "glasses", "name": "Нүдний шил", "slot": "face", "price": 40},
	{"id": "goggles", "name": "Хамгаалалтын шил", "slot": "face", "price": 70},
	{"id": "cap", "name": "Бейсболк", "slot": "hat", "price": 50},
	{"id": "mongol_hat", "name": "Монгол малгай", "slot": "hat", "price": 120},
	{"id": "headphones", "name": "Чихэвч", "slot": "hat", "price": 90},
	{"id": "lab_coat", "name": "Эрдэмтний халат", "slot": "body", "price": 0, "unlock": 200},
	{"id": "deel", "name": "Хүүхдийн дээл", "slot": "body", "price": 150},
	{"id": "backpack_gold", "name": "Алтан цүнх", "slot": "back", "price": 80},
]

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
# suuld duussan uruu: aral deer butsaj irehed "sergeh" animation togloh (hadgalahgui)
var last_restore := {}
# olson oldvor: artifacts["physics"] = ["rock_art", ...]
var artifacts := {}
# sudlaachiin temdeglel (avtomataar bugluugdunu, suragch yu ch bichihgui):
# journal["physics"]["1.1"] = {"cols": [...], "rows": [[...], ...]}
var journal := {}
const COIN_PER_ARTIFACT := 5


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


# ---------- dur (avatar) ba delguur ----------

func default_avatar(i := 0) -> Dictionary:
	return {"skin": i % SKINS.size(), "hair": i % HAIR_STYLES.size(), "hair_col": 0,
		"shirt": AVATAR_COLORS[i % AVATAR_COLORS.size()], "owned": [], "wear": {}}


func avatar() -> Dictionary:
	var p := profile()
	if p.is_empty():
		return default_avatar()
	if not p.has("avatar"):
		p["avatar"] = default_avatar()
	return p["avatar"]


func set_avatar(key: String, value) -> void:
	avatar()[key] = value
	SaveManager.save_profiles()
	changed.emit()


func shop_item(id: String) -> Dictionary:
	for it in SHOP:
		if it["id"] == id:
			return it
	return {}


## "owned" | "buy" | "locked" | "poor"
func item_state(id: String) -> String:
	var it := shop_item(id)
	if avatar()["owned"].has(id):
		return "owned"
	if it.has("unlock"):
		return "owned" if knowledge >= int(it["unlock"]) else "locked"
	return "buy" if coins >= int(it["price"]) else "poor"


func buy(id: String) -> bool:
	if item_state(id) != "buy":
		return false
	coins -= int(shop_item(id)["price"])
	avatar()["owned"].append(id)
	SaveManager.save_profiles()
	SaveManager.save_progress()
	changed.emit()
	return true


## Umsuh / tailah. Neg slot-d neg l zuil.
func toggle_wear(id: String) -> void:
	if item_state(id) != "owned":
		return
	var slot: String = shop_item(id)["slot"]
	var wear: Dictionary = avatar()["wear"]
	if wear.get(slot, "") == id:
		wear.erase(slot)
	else:
		wear[slot] = id
	SaveManager.save_profiles()
	changed.emit()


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
	if not old["done"]:
		last_restore = {"subject": subject, "c": c, "r": r, "chapter_done": chapter_done(subject, c)}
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


# ---------- oldvor ba temdeglel ----------

func has_artifact(subject: String, id: String) -> bool:
	return artifacts.get(subject, []).has(id)


## Shine oldvor olbol coin ugnu (gacha bish: hailt hiij oldog). Butsaj ugnu: avsan coin
func find_artifact(subject: String, id: String) -> int:
	if has_artifact(subject, id):
		return 0
	if not artifacts.has(subject):
		artifacts[subject] = []
	artifacts[subject].append(id)
	var c := _give_coins(COIN_PER_ARTIFACT)
	SaveManager.save_progress()
	changed.emit()
	return c


## Uruunii hemjiltiin husnegtiig temdeglelt hadgalna (suuliin oroldlogo)
func save_records(subject: String, c: int, r: int, cols: Array, rows: Array) -> void:
	if rows.is_empty():
		return
	if not journal.has(subject):
		journal[subject] = {}
	journal[subject]["%d.%d" % [c, r]] = {"cols": cols, "rows": rows}
	SaveManager.save_progress()


func records(subject: String, c: int, r: int) -> Dictionary:
	return journal.get(subject, {}).get("%d.%d" % [c, r], {})


func to_dict() -> Dictionary:
	return {
		"coins": coins, "knowledge": knowledge, "coins_today": coins_today,
		"coins_day": coins_day, "progress": progress, "last_subject": last_subject,
		"artifacts": artifacts, "journal": journal,
	}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	knowledge = int(d.get("knowledge", 0))
	coins_today = int(d.get("coins_today", 0))
	coins_day = str(d.get("coins_day", ""))
	progress = d.get("progress", {})
	last_subject = str(d.get("last_subject", "physics"))
	artifacts = d.get("artifacts", {})
	journal = d.get("journal", {})
	changed.emit()
