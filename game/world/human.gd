class_name HUMAN
extends RefCounted
## Bodit dur (MakeHuman CC0 + Mixamo animation). Zaavar: docs/makehuman-guide.md
## Neg fail-d buh huvtsas, us tusdaa mesh baidlaar orno. Mesh-iin ner ni ugtvartai:
##   body_*    - bie (urgelj haragdana)
##   hair_*    - us        (neg ni l haragdana)
##   top_*     - deed huvtsas
##   bottom_*  - dood huvtsas
##   shoes_*   - gutal
## Avatar-iin songolt: GameState.avatar()["mh"] = {"hair": "hair_short01", "top": "top_hoodie", ...}
## Fail baihgui bol LP.player() huuchin durig ashiglana (togloom unahgui).

const MODEL := "res://assets/human/human.glb"
const WALK := "res://assets/human/walk.glb"   # Mixamo "Walking" (in place), without skin
const GROUPS := ["hair", "top", "bottom", "shoes"]
const NAMES := {"hair": "Үс", "top": "Дээд хувцас", "bottom": "Доод хувцас", "shoes": "Гутал"}

static var _items := {}   # group -> [mesh ner, ...] (neg udaa unshina)


static func available() -> bool:
	return ResourceLoader.exists(MODEL)


## Tuhain buleg-iin songoltuud (mesh-iin neruud)
static func items(group: String) -> Array:
	if _items.is_empty() and available():
		var n: Node = (load(MODEL) as PackedScene).instantiate()
		for g in GROUPS:
			_items[g] = []
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var nm := String(m.name).to_lower()
			for g in GROUPS:
				if nm.begins_with(g + "_"):
					_items[g].append(String(m.name))
		n.free()
	return _items.get(group, [])


## Hunii neriig (hair_short01 -> "Short 01") haruulahad
static func pretty(item: String) -> String:
	var p := item.split("_", false, 1)
	return p[1].replace("_", " ").capitalize() if p.size() > 1 else item


## Dur uusgene: songoson huvtsas l haragdana, undur 1.75 m, Idle/Walk animation
static func build(av: Dictionary) -> Node3D:
	var root := Node3D.new()
	var m: Node3D = (load(MODEL) as PackedScene).instantiate()
	root.add_child(m)
	var pick: Dictionary = av.get("mh", {})
	for g in GROUPS:
		var list := items(g)
		var want: String = pick.get(g, list[0] if not list.is_empty() else "")
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var nm := String(mi.name)
			if nm.to_lower().begins_with(g + "_"):
				(mi as MeshInstance3D).visible = nm == want
	# undur: Mixamo FBX-iin masshtab uur baij bolno -> 1.75 m bolgono
	var box := AABB()
	var first := true
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).visible:
			continue
		var b: AABB = (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var hmax := maxf(box.size.y, 0.001)
	m.scale *= 1.75 / hmax
	# animation: model dotorh Idle + tusdaa walk.glb
	var aps := m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap: AnimationPlayer = aps[0]
		if ResourceLoader.exists(WALK):
			var wn: Node = (load(WALK) as PackedScene).instantiate()
			var wa := wn.find_children("*", "AnimationPlayer", true, false)
			if not wa.is_empty():
				var src: AnimationPlayer = wa[0]
				var lib := AnimationLibrary.new()
				for an in src.get_animation_list():
					lib.add_animation("walk", src.get_animation(an))
					break
				ap.add_animation_library("extra", lib)
			wn.free()
		root.set_meta("anim", ap)
		var names: PackedStringArray = ap.get_animation_list()
		root.set_meta("walk", LP._pick_anim(names, ["walk", "run"]))
		root.set_meta("idle", LP._pick_anim(names, ["idle", "breath", "stand"]))
	return root
