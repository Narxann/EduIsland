extends WorldScreen
## Delhii zurag (3D): tenger deer huvj bui 4 aral. Aral bur yavtsaaraa saaral -> ungutei bolno.
## Aral deer darval tuhain araliin 3D yertunts ruu orno.

const SCREEN_POS := [Vector2(-3.8, 7.5), Vector2(3.8, -2.5)]
# daraagiin shatnii aral (saaral, darj orohgui)
const NEXT := [["Хими", Vector2(4.8, 9.5)], ["Мэдээлэл зүй", Vector2(-4.8, -8.5)]]

var _isl: Array = []     # [{node, base_y, subject, center}]
var _t := 0.0


func _build_world() -> void:
	has_player = false
	cam_size = 21.0
	cam.size = cam_size
	floor_y = 0.0
	main.set_top("EduIsland", "8-р анги · Физик, Математик · %s" % main.sync_text())

	# delgetsiin baruun/deesh chiglel (izometr kamer)
	var right := Vector3(1, 0, -1).normalized()
	var up := Vector3(-1, 0, -1).normalized()
	for i in ContentLoader.islands.size():
		var isl: Dictionary = ContentLoader.islands[i]
		var sp: Vector2 = SCREEN_POS[i % SCREEN_POS.size()]
		var p := right * sp.x + up * sp.y
		var total: int = max(1, ContentLoader.total_rooms(isl["id"]))
		var done: int = GameState.done_count(isl["id"])
		var f := float(done) / total
		var accent := Color(isl.get("color", "#2f6fde"))
		var node := LP.floating_island(4.4, 4.2, f, Color("#5ea443").lerp(accent, 0.15), Color("#9c7759"))
		node.position = p
		world.add_child(node)
		var b := LP.building(isl["id"], Color("#f3efe6") if f > 0 else Color("#d4d7db"), Color("#a3a8ad").lerp(accent, 0.3 + 0.7 * f))
		b.position = Vector3(0, 0.5, 0)
		b.rotation.y = PI / 4
		node.add_child(b)
		for k in 4:
			var a := k * TAU / 4.0 + 0.3
			node.add_child(LP.tree(Vector3(cos(a) * 3.2, 0.5, sin(a) * 3.2), Color("#a3a8ad").lerp(Color("#3f8c34"), 0.3 + 0.7 * f)))
		var lab := LP.label("%s\n%d / %d өрөө" % [isl["name"], done, ContentLoader.total_rooms(isl["id"])], 48)
		lab.position = Vector3(0, 5.2, 0)
		node.add_child(lab)
		_isl.append({"node": node, "base_y": p.y, "subject": isl["id"], "center": p})
	# daraagiin shat: jijig saaral aral
	for nx in NEXT:
		var np: Vector3 = right * nx[1].x + up * nx[1].y + Vector3(0, -1.5, 0)
		var ni := LP.floating_island(2.0, 2.0, 0.0, Color("#5ea443"), Color("#9c7759"), false)
		ni.position = np
		world.add_child(ni)
		var nl := LP.label("%s\nудахгүй" % nx[0], 38, Color("#4a525c"))
		nl.position = np + Vector3(0, 2.2, 0)
		world.add_child(nl)
	# uul
	for c in [Vector3(-7, -9, 5), Vector3(7, -10, -5), Vector3(3, -11, 8), Vector3(-5, -9, -8)]:
		world.add_child(LP.cloud(c, 1.1))

	var subj: String = GameState.last_subject
	var info := ContentLoader.get_island(subj)
	build_sheet("Үргэлжлүүлэх", "%s · %d / %d өрөө" % [info.get("title", subj), GameState.done_count(subj), ContentLoader.total_rooms(subj)],
		"Орох", func(): main.show_screen("island3d", {"subject": subj}), [["Миний дүр", func(): main.show_screen("avatar")]])


func _tick(delta: float) -> void:
	_t += delta
	for i in _isl.size():
		var it: Dictionary = _isl[i]
		it["node"].position.y = it["base_y"] + sin(_t * 0.9 + i * 1.7) * 0.25


func _on_tap(hit: Vector3) -> void:
	var best := -1
	var bd := 5.0
	for i in _isl.size():
		var c: Vector3 = _isl[i]["center"]
		var d := Vector2(hit.x - c.x, hit.z - c.z).length()
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		main.show_screen("island3d", {"subject": _isl[best]["subject"]})
