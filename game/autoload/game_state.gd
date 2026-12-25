extends Node
## Togloomiin tuluv.
## Neg utsiig hed hed huuhed huvaaj heregledeg tul "profile" olon baij bolno.
## Odoo togloj bui profile-iin coin, medleg, yavts end baina.
## Coin bolon medlegiin onoog HEZEE CH holihgui (coin = delguur, medleg = bagshid haragdana).

signal changed

const DAILY_COIN_LIMIT := 200   # udurt avah coin-ii deed hyazgaar (eruul gamification)
const COIN_PER_QUESTION := 5
const COIN_PER_ROOM := 10
## Zuvlumjiin durem (2026-12-11, bagiin shiidver): neg dasgald 4 hurtel zuvlumj,
## 1-r ni unegui, 2-4 ni coin (Game Points)-oor. Hyazgaargui zuvlumj hvvhdiig boduulahgui bolgodog.
const HINT_MAX := 4
const HINT_COSTS := [0, 5, 10, 15]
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

## 3D tuurshiltiin tolov (sambar deer tavisan ed angi, hemjilt) - butsaj irehed hevereeree baina.
## Zovhon NEMELT talbar: huuchin save-d baihgvi bol hooson.
var world_state := {}


func save_world(key: String, data: Dictionary) -> void:
	world_state[key] = data
	SaveManager.save_progress()


func load_world(key: String) -> Dictionary:
	return world_state.get(key, {})


# ---------- Dvrvvd ba tsvnh (UI v2, 2026-12-12) ----------
## Dvr: Game Points (coin)-oor l neegdene, jinhene mongo BAIHGVI. Zovhon goyol, davuu tal ogohgvi.
## unlock_level: tvvnees deesh tvvshind vnegvi neegdene. Mage = vndsen dvr (oorchlohgvi).
const CHARACTERS := [
	{"id": "Mage", "name": "Шидтэн", "rarity": "common", "price": 0},
	{"id": "Rogue", "name": "Мөрдөгч", "rarity": "common", "price": 0, "unlock_level": 3},
	# demo review: bvh dasgal ~250 onoo ogdog tul 300/500/1200 hvrch bolomjgvi bsan -> 100/160/220
	{"id": "Knight", "name": "Хамгаалагч", "rarity": "common", "price": 100},
	{"id": "Barbarian", "name": "Уулын баатар", "rarity": "rare", "price": 160},
	{"id": "Rogue_Hooded", "name": "Сүүдрийн судлаач", "rarity": "legendary", "price": 220},
	# Shine dvrvvd (KayKit + oor ongo, scripts/char_style.gd). 2 er + 2 emegtei anhnaasaa songogdono.
	{"id": "Narnaa", "name": "Ухаалаг",   # 2026-12-25: hvnii ner bish (id hevereeree - save evdrehgvi)
	  "rarity": "common", "price": 0},
	{"id": "Star", "name": "Оддын судлаач", "rarity": "common", "price": 0},
	{"id": "Ranger", "name": "Тал нутгийн аялагч", "rarity": "common", "price": 0},
	{"id": "Engineer", "name": "Залуу инженер", "rarity": "common", "price": 200},
]
## Tsvnhnii ed: "earn" = yamar ajlaar oldoh (yavtsaas tootsno, shine logic bish), "price" = delgvvreer.
## tint: dvriin malgai/nomrog-iin ongo (goyol). Bvgd gameplay-d noloohgvi.
const ITEMS := [
	{"id": "lantern", "name": "Судлаачийн дэнлүү", "icon": "gi/lantern-flame", "rarity": "common", "slot": "tool", "earn": "start", "desc": "Шинэ судлаач бүрт өгөгдөнө."},
	{"id": "compass", "name": "Зүг заагч", "icon": "gi/compass", "rarity": "common", "slot": "tool", "earn": "station:1", "desc": "Анхны станцаа дуусгахад олдоно."},
	{"id": "speed_cup", "name": "Хурдны цом", "icon": "gi/trophy-cup", "rarity": "epic", "slot": "relic", "earn": "station:motion_compare", "desc": "Motion Park-ийн хоёр туршилтыг дуусгасны шагнал."},
	{"id": "rune_volt", "name": "Цахилгааны рун", "icon": "gi/rune-stone", "rarity": "rare", "slot": "relic", "earn": "station:circuit_1", "desc": "Анхны хэлхээгээ угсарсны дурсгал."},
	{"id": "lens", "name": "Томруулдаг шил", "icon": "gi/magnifying-glass", "rarity": "common", "slot": "tool", "earn": "knowledge:5", "desc": "5 мэдлэгийн оноо цуглуулахад олдоно."},
	{"id": "scroll_newton", "name": "Ньютоны товхимол", "icon": "gi/scroll-unfurled", "rarity": "rare", "slot": "relic", "earn": "chapter:physics:1", "desc": "Физикийн 1-р бүлгийг дуусгасны шагнал."},
	{"id": "cape_storm", "name": "Аянгын нөмрөг", "icon": "gi/cape", "rarity": "rare", "slot": "cape", "price": 120, "tint": "#4C9B91", "desc": "Нөмрөгийн өнгийг маргад ногоон болгоно."},
	{"id": "cape_night", "name": "Шөнийн нөмрөг", "icon": "gi/cape", "rarity": "epic", "slot": "cape", "price": 260, "tint": "#2b3a67", "desc": "Гүн хөх, нууцлаг нөмрөг."},
	{"id": "hat_star", "name": "Оддын малгай", "icon": "gi/pointy-hat", "rarity": "legendary", "slot": "hat", "price": 600, "tint": "#D5B66B", "desc": "Алтан гялбаатай домогт малгай."},
	{"id": "hat_violet", "name": "Нил малгай", "icon": "gi/pointy-hat", "rarity": "rare", "slot": "hat", "price": 150, "tint": "#796C9C", "desc": "Нууцлаг нил ягаан малгай."},
	{"id": "staff_sage", "name": "Мэргэдийн таяг", "icon": "gi/wizard-staff", "rarity": "epic", "slot": "tool", "earn": "stations:4", "desc": "4 станц дуусгахад олдоно. Гоёл."},
	{"id": "crystal", "name": "Болор бөмбөлөг", "icon": "gi/crystal-ball", "rarity": "epic", "slot": "relic", "price": 300, "desc": "Нууцлаг арлын тухай сэжүүр агуулдаг гэдэг."},
]


func level() -> int:
	# tvvshin = medlegiin onoonoos (5 onoo tutamd 1)
	return 1 + int(knowledge / 5)


func char_info(id: String) -> Dictionary:
	for c in CHARACTERS:
		if c["id"] == id:
			return c
	return {}


## "active" | "owned" | "buy" | "poor" | "locked"
func char_state(id: String) -> String:
	var c := char_info(id)
	var av := avatar()
	if av.get("char", "Mage") == id:
		return "active"
	if id == "Mage" or av.get("chars", []).has(id):
		return "owned"
	# une 0, tvvshin shaardlagagvi dvr anhnaasaa songogdono (Narnaa, Engineer)
	if int(c.get("price", -1)) == 0 and not c.has("unlock_level"):
		return "owned"
	if c.has("unlock_level"):
		return "owned" if level() >= int(c["unlock_level"]) else "locked"
	return "buy" if coins >= int(c.get("price", 0)) else "poor"


func buy_char(id: String) -> bool:
	if char_state(id) != "buy":
		return false
	coins -= int(char_info(id)["price"])
	var av := avatar()
	if not av.has("chars"):
		av["chars"] = []
	av["chars"].append(id)
	SaveManager.save_profiles()
	SaveManager.save_progress()
	changed.emit()
	return true


func set_char(id: String) -> bool:
	if not char_state(id) in ["owned", "active"]:
		return false
	avatar()["char"] = id
	SaveManager.save_profiles()
	changed.emit()
	return true


func active_char() -> String:
	return str(avatar().get("char", "Mage"))


func item_info(id: String) -> Dictionary:
	for it in ITEMS:
		if it["id"] == id:
			return it
	return {}


## Oldoh ed: yavtsaas tootsno (hadgalahgvi, shine logic bish)
func _earned(it: Dictionary) -> bool:
	var e: String = it.get("earn", "")
	if e == "start":
		return true
	var p := e.split(":")
	match p[0]:
		"station":
			if p[1].is_valid_int():
				return done_stations.size() >= int(p[1])
			return done_stations.has(p[1])
		"stations":
			return done_stations.size() >= int(p[1])
		"knowledge":
			return knowledge >= int(p[1])
		"chapter":
			return chapter_done(p[1], int(p[2]))
	return false


## "owned" | "buy" | "poor" | "earn" (oldoogvi)
func inv_state(id: String) -> String:
	var it := item_info(id)
	if it.has("earn"):
		return "owned" if _earned(it) else "earn"
	if avatar().get("items", []).has(id):
		return "owned"
	return "buy" if coins >= int(it.get("price", 0)) else "poor"


func buy_item(id: String) -> bool:
	if inv_state(id) != "buy":
		return false
	coins -= int(item_info(id)["price"])
	var av := avatar()
	if not av.has("items"):
		av["items"] = []
	av["items"].append(id)
	SaveManager.save_profiles()
	SaveManager.save_progress()
	changed.emit()
	return true


## Tonoglol: slot bvrt neg. Dahin darval tailna.
func toggle_equip(id: String) -> void:
	if inv_state(id) != "owned":
		return
	var av := avatar()
	if not av.has("equip"):
		av["equip"] = {}
	var slot: String = item_info(id)["slot"]
	if av["equip"].get(slot, "") == id:
		av["equip"].erase(slot)
	else:
		av["equip"][slot] = id
	SaveManager.save_profiles()
	changed.emit()


func equipped(slot: String) -> String:
	return str(avatar().get("equip", {}).get(slot, ""))


# profiles: [{id, nickname, class_code, student_code, color}]
var profiles: Array = []
var current_id := ""

# --- odoogiin profile-iin ugugdul ---
var coins := 0
var knowledge := 0                                  # niit (huuchin talbar, bagshiin vebd)
var knowledge_by := {"physics": 0, "math": 0}      # hicheel bureer tusdaa medleg
var coins_today := 0
var coins_day := ""
var last_subject := "physics"
# 3D ertontsiin yavts: dussan station-uud (station_id)
var done_stations: Array = []
# Aldaanii devter: buruu hariulsan asuult [{subject, c, r, qid, q}] -> daraa ni davtana (demo review)
var mistakes: Array = []
# progress["physics"]["1.2"] = {"done": true, "stars": 3}   (buleg.uruu)
var progress := {}
# suuld duussan uruu: aral deer butsaj irehed "sergeh" animation togloh (hadgalahgui)
var last_restore := {}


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


## Profile vvsgesnii daraa angiin kod oruulah (bagshiin daalgavar delgetsees).
## Kodgui hadgalagdsan event-uud ch ene kodtoi bolj serverd ochino.
func set_class_code(code: String) -> void:
	code = code.strip_edges().to_upper()
	var p := profile()
	if p.is_empty() or code == "":
		return
	p["class_code"] = code
	SaveManager.save_profiles()
	for e in SyncManager.queue:
		if e.get("student_code", "") == p.get("student_code", "") and str(e.get("class_code", "")) == "":
			e["class_code"] = code
	SyncManager._save()
	SyncManager.try_sync()
	changed.emit()


## Neg utsaar olon hvvhed toglodog tul 4 orontoi nuuts kod (zaaval bish).
## Kodiig shuud hadgalahgvi, hash-iig n hadgalna.
func pin_hash(id: String, pin: String) -> String:
	return (id + ":" + pin).sha256_text()


func set_pin(id: String, pin: String) -> void:
	for p in profiles:
		if p["id"] == id:
			if pin == "":
				p.erase("pin")
			else:
				p["pin"] = pin_hash(id, pin)
	SaveManager.save_profiles()


func has_pin(id: String) -> bool:
	for p in profiles:
		if p["id"] == id:
			return str(p.get("pin", "")) != ""
	return false


func check_pin(id: String, pin: String) -> bool:
	for p in profiles:
		if p["id"] == id:
			return str(p.get("pin", "")) == "" or p["pin"] == pin_hash(id, pin)
	return false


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
func add_question_result(first_try: bool, used_hint: bool, subject := "") -> Dictionary:
	var k := 10 if first_try else 5
	if used_hint:
		k = 3
	knowledge += k
	if subject != "":
		knowledge_by[subject] = int(knowledge_by.get(subject, 0)) + k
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


## Buruu hariulsan asuultyg devterd nemne (qid-aar davhardahgvi, hamgiin ihdee 30)
func add_mistake(subj: String, ch: int, rm: int, qid: String, q: Dictionary) -> void:
	if qid == "":
		return
	for m in mistakes:
		if m.get("qid", "") == qid:
			return
	mistakes.append({"subject": subj, "c": ch, "r": rm, "qid": qid, "q": q.duplicate(true)})
	if mistakes.size() > 30:
		mistakes.pop_front()
	SaveManager.save_progress()


## Davtlagad zuv hariulsan -> devterees arilna
func remove_mistake(qid: String) -> void:
	mistakes = mistakes.filter(func(m): return m.get("qid", "") != qid)
	SaveManager.save_progress()


## Davtlagyn asuultuud (hamgiin ehnii n aldsan ehend), n hvrtel
func review_set(n := 3) -> Array:
	return mistakes.slice(0, n)


func mark_station_done(id: String) -> void:
	if not done_stations.has(id):
		done_stations.append(id)
		SaveManager.save_progress()
		changed.emit()


## n = ene dasgald ali hediin avsan zuvlumjiin too. -1 = dahiad avah bolomjgui.
func hint_cost(n: int) -> int:
	if n >= HINT_MAX:
		return -1
	return HINT_COSTS[n]


## Zuvlumj avah: coin hureltsvel hasaad true. (1-r zuvlumj unegui)
func buy_hint(n: int) -> bool:
	var cost := hint_cost(n)
	if cost < 0 or coins < cost:
		return false
	coins -= cost
	changed.emit()
	SaveManager.save_progress()
	return true


func to_dict() -> Dictionary:
	return {
		"knowledge_by": knowledge_by,
		"done_stations": done_stations,
		"coins": coins, "knowledge": knowledge, "coins_today": coins_today,
		"coins_day": coins_day, "progress": progress, "last_subject": last_subject,
		"world_state": world_state,
		"mistakes": mistakes,
	}


func from_dict(d: Dictionary) -> void:
	coins = int(d.get("coins", 0))
	knowledge = int(d.get("knowledge", 0))
	knowledge_by = d.get("knowledge_by", {"physics": 0, "math": 0})
	done_stations = d.get("done_stations", [])
	coins_today = int(d.get("coins_today", 0))
	coins_day = str(d.get("coins_day", ""))
	progress = d.get("progress", {})
	last_subject = str(d.get("last_subject", "physics"))
	world_state = d.get("world_state", {})
	mistakes = d.get("mistakes", [])
	changed.emit()
