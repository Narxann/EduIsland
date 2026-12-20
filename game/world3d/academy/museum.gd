class_name Museum
extends RefCounted
## Akademiin muzei + nomiin san (runtime).
## - Uzmer bvr dugaartai sambar, oirtohod "Үзмэр 3 · Оррери" tovch -> medeelliin kart (ezh survaljtai)
## - Uzsen uzmeruudiig hadgalna ("Музей 3/7"), gazriin zurag deer haragdana
## - Nomiin sanch (NPC) zuvluguu ugnu
## Uzmeriin text: content/world3d/museum.json (kod oorchlohgui zasna)

const DATA := "res://content/world3d/museum.json"
const LIB_NPC := "res://assets/characters/kaykit_adventurers/Rogue_Hooded.glb"
## akademiin dotood koordinat (lab): muzei x -30..-6, nomiin san x 6..24, z -6..6
const MUSEUM_RECT := Rect2(-30, -6, 24, 12)
const LIBRARY_RECT := Rect2(6, -6, 18, 12)
const MUSEUM_DOOR := Vector3(-7.5, 0, 0)
const LIBRARY_DOOR := Vector3(7.5, 0, 0)

var screen: Node
var zone: AcademyZone
var data := {}
var _tip := 0


static func load_data() -> Dictionary:
	var f := FileAccess.open(DATA, FileAccess.READ)
	if f == null:
		return {}
	var d = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}


static func seen_ids() -> Array:
	return GameState.load_world("museum").get("seen", [])


static func total() -> int:
	return load_data().get("exhibits", []).size()


func _init(z: AcademyZone, scr: Node) -> void:
	zone = z
	screen = scr
	data = load_data()
	if zone.academy == null or data.is_empty():
		return
	for e in data["exhibits"]:
		_plate(e)
	for k in data["sections"]:
		var s: Dictionary = data["sections"][k]
		_sign(str(s["name"]), Vector3(float(s["x"]), 5.8, 0), 90.0, 64)
	# ih tanhimaas harahad unshigdahaar (hanan dergeh tanhimiin tald)
	_sign("МУЗЕЙ", Vector3(-5.6, 5.4, 0), 90.0, 80)
	_sign("НОМЫН САН", Vector3(5.6, 5.4, 0), -90.0, 80)
	_librarian()


## lab koordinat -> delhii
func to_world(p: Vector3) -> Vector3:
	return zone.academy.to_global(p)


## delhii -> lab koordinat
func to_lab(p: Vector3) -> Vector3:
	return zone.academy.to_local(p)


func where(p: Vector3) -> String:
	if zone.academy == null:
		return ""
	var l := to_lab(p)
	var v := Vector2(l.x, l.z)
	if MUSEUM_RECT.has_point(v):
		return "museum"
	if LIBRARY_RECT.has_point(v):
		return "library"
	return ""


# ---------- uzmer ----------

func _plate(e: Dictionary) -> void:
	var x := float(e["pos"][0])
	var z := float(e["pos"][1])
	# sambar ni uzmeriin zam ruu harsan tald (gol zam z=0)
	var lp: Vector3
	var rot := 0.0
	if absf(z) < 0.1:
		lp = Vector3(x + 2.3, 0, 0)
		rot = 90.0
	else:
		lp = Vector3(x, 0, signf(z) * 1.75)
		rot = 0.0 if z < 0 else 180.0
	# jijig bagana + dugaar
	var post := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.12, 1.1, 0.12)
	post.mesh = bm
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#3a2c22")
	post.material_override = pm
	post.position = lp + Vector3(0, 0.55, 0)
	zone.academy.add_child(post)
	var l := _label("%d" % int(e["n"]), 120, Color("#f3e3b0"))
	l.position = lp + Vector3(0, 1.45, 0)
	l.rotation_degrees.y = rot
	zone.academy.add_child(l)
	var l2 := _label(str(e["title"]), 44, Color("#fff8e6"))
	l2.position = lp + Vector3(0, 1.2, 0)
	l2.rotation_degrees.y = rot
	zone.academy.add_child(l2)
	# oirtohod tovch
	var a := ExhibitSpot.new()
	a.museum = self
	a.ex = e
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.5
	cs.shape = sp
	a.add_child(cs)
	screen.scene.add_child(a)
	a.global_position = to_world(lp) + Vector3(0, 0.8, 0)


func _label(text: String, size: int, col: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.006
	l.modulate = col
	l.outline_size = 14
	l.outline_modulate = Color(0.1, 0.07, 0.05, 0.9)
	l.double_sided = false
	l.width = 900
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _sign(text: String, pos: Vector3, rot: float, size: int) -> void:
	var l := _label(text, size, Color("#f3d98a"))
	l.position = pos
	l.rotation_degrees.y = rot
	zone.academy.add_child(l)


func open_exhibit(e: Dictionary) -> void:
	var seen: Array = seen_ids()
	var first := not seen.has(e["id"])
	if first:
		seen.append(e["id"])
		GameState.save_world("museum", {"seen": seen})
		AudioManager.play("success", -6.0)
	var b: VBoxContainer = screen.card_clear()
	var sec: Dictionary = data["sections"].get(e["section"], {})
	b.add_child(UI.label("ҮЗМЭР %d · %s" % [int(e["n"]), str(sec.get("name", ""))], 18, UI.QUIET, 900))
	b.add_child(UI.label(str(e["title"]), 32, UI.INK, 900))
	b.add_child(UI.label(str(e["text"]), 23, UI.INK, 700))
	b.add_child(UI.label("Мэдсэн үү?", 21, UI.BLUE2, 900))
	b.add_child(UI.label(str(e["fact"]), 22, UI.INK, 700))
	var src := "Эх сурвалж: " + str(e["source"])
	if e.has("model"):
		src += "\n" + str(e["model"])
	b.add_child(UI.label(src, 16, UI.QUIET, 600))
	b.add_child(UI.label("Музей: %d / %d үзмэр үзсэн" % [seen.size(), data["exhibits"].size()], 20, UI.GOLD, 900))
	var close := UI.ghost("Хаах", 22)
	close.pressed.connect(screen.card_close)
	b.add_child(close)
	if first and seen.size() == data["exhibits"].size():
		screen.toast("Музейн бүх үзмэрийг үзлээ!", 3.0)


class ExhibitSpot extends Interactable:
	var museum: Museum
	var ex: Dictionary

	func prompt_text(_p: Node) -> String:
		var mark := " ✓" if Museum.seen_ids().has(ex["id"]) else ""
		return "Үзмэр %d · %s%s" % [int(ex["n"]), str(ex["title"]), mark]

	func interact(_p: Node) -> void:
		museum.open_exhibit(ex)


# ---------- nomiin sanch ----------

func _librarian() -> void:
	var m: Node3D = load(LIB_NPC).instantiate()
	m.name = "Librarian"
	# zevseg nuuna (nomiin sanch)
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var n := str(mi.name).to_lower()
		if n.contains("dagger") or n.contains("crossbow") or n.contains("knife") or n.contains("throwable"):
			mi.visible = false
	screen.scene.add_child(m)
	var lp := Vector3(20.3, 0, -1.6)
	m.global_position = to_world(lp)
	# orolt ruu (-x) harna
	var face := to_world(lp + Vector3(-1, 0, 0)) - m.global_position
	m.rotation.y = atan2(face.x, face.z)
	if screen.player and screen.player.model:
		m.scale = screen.player.model.scale
	var ap := CharStyle.ensure_anim(m)
	if ap and ap.has_animation("Idle"):
		ap.play("Idle")
	var a := LibrarianSpot.new()
	a.museum = self
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.8
	cs.shape = sp
	a.add_child(cs)
	screen.scene.add_child(a)
	a.global_position = m.global_position + Vector3(0, 0.8, 0)


func librarian_talk() -> void:
	var tips: Array = data.get("librarian_tips", [])
	if tips.is_empty():
		return
	var b: VBoxContainer = screen.card_clear()
	b.add_child(UI.label("НОМЫН САНЧ", 18, UI.QUIET, 900))
	b.add_child(UI.label(str(tips[_tip % tips.size()]), 25, UI.INK, 800))
	b.add_child(UI.label("Музей: %d / %d үзмэр үзсэн" % [seen_ids().size(), total()], 20, UI.GOLD, 900))
	_tip += 1
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var more := UI.ghost("Өөр зөвлөгөө", 22)
	more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	more.pressed.connect(librarian_talk)
	row.add_child(more)
	var close := UI.ghost("Хаах", 22)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(screen.card_close)
	row.add_child(close)
	b.add_child(row)


class LibrarianSpot extends Interactable:
	var museum: Museum

	func prompt_text(_p: Node) -> String:
		return "Номын санчтай ярих"

	func interact(_p: Node) -> void:
		museum.librarian_talk()
