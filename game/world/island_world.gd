extends WorldScreen
## Neg hicheeliin aral (3D). 4 barilga = 4 buleg (laboratori).
## Dur delgets deer darsan gazar luu yavna. Barilga deer darval haalga ruu yavj ochood laboratori ruu orno.
## Tsoojtoi barilga saaral, "umnuh bulgee duusga" gej helne.

var subject := ""
var _bpos: Array = []     # barilga buriin bairlal (Vector3)
var _doors: Array = []    # haalganii umnuh tseg


func _build_world() -> void:
	subject = args.get("subject", "physics")
	var isl := ContentLoader.get_island(subject)
	var chs := ContentLoader.chapters(subject)
	cam_size = 25.0
	cam.size = cam_size
	cam_center = Vector3(0, -2.0, 2.0)   # aral + dood chuluu + dood sheet-d zai
	floor_y = 0.6
	radius = 9.6

	main.set_top(isl.get("title", subject), "%d бүлэг · %d/%d өрөө" % [chs.size(), GameState.done_count(subject), ContentLoader.total_rooms(subject)],
		func(): main.show_screen("world"))

	# aral: yavts ihsehed saaral -> nogoon
	var total: int = max(1, ContentLoader.total_rooms(subject))
	var f := float(GameState.done_count(subject)) / total
	var gray := Color("#9ea4aa")
	var grass := gray.lerp(Color("#5ea443"), 0.3 + 0.7 * f)
	world.add_child(LP.cyl(11.0, 11.5, 0.6, 14, grass, Vector3(0, 0.3, 0)))
	world.add_child(LP.cyl(11.5, 10.8, 0.5, 14, gray.lerp(Color("#87593a"), 0.3 + 0.7 * f), Vector3(0, -0.25, 0)))
	world.add_child(LP.cyl(10.8, 1.5, 7.0, 10, gray.lerp(Color("#9c7759"), 0.3 + 0.7 * f), Vector3(0, -4.0, 0)))
	# uul, chuluu
	for i in 6:
		var a := i * TAU / 6.0 + 0.4
		world.add_child(LP.sphere(0.5 + (i % 3) * 0.2, Color("#a69c8e"), Vector3(cos(a) * 9.5, 0.7, sin(a) * 9.5), 5))
	for i in 10:
		var a := i * TAU / 10.0 + 0.15
		var rr := 7.6 + (i % 2) * 1.3
		world.add_child(LP.tree(Vector3(cos(a) * rr, 0.6, sin(a) * rr), gray.lerp(Color("#3f8c34"), 0.3 + 0.7 * f)))
	# tuv talbai
	world.add_child(LP.cyl(1.8, 1.8, 0.06, 12, Color("#d8cfc0"), Vector3(0, 0.63, 0)))

	# 4 barilga
	var accent := Color(isl.get("color", "#2f6fde"))
	for c in range(1, chs.size() + 1):
		var a := -PI / 4 + (c - 1) * TAU / chs.size()
		var p := Vector3(cos(a) * 5.4, 0.6, sin(a) * 5.4)
		_bpos.append(p)
		var to_center := (Vector3(0, 0.6, 0) - p).normalized()
		_doors.append(p + to_center * 1.9)
		var unlocked := GameState.chapter_unlocked(subject, c) and ContentLoader.room_count(subject, c) > 0
		var done := GameState.chapter_done(subject, c)
		var wall := Color("#f3efe6") if unlocked else Color("#c9cdd2")
		var roof := accent if unlocked else Color("#9ea4aa")
		var b := LP.building(subject, wall, roof)
		b.position = p
		b.rotation.y = atan2(to_center.x, to_center.z)
		world.add_child(b)
		# zam: tuvees haalga hurtel
		for k in 5:
			var t := (k + 1) / 6.0
			var q: Vector3 = Vector3(0, 0.62, 0).lerp(_doors[c - 1], t)
			world.add_child(LP.cyl(0.32, 0.34, 0.05, 6, Color("#cfc4b2"), q))
		# deerh bichig
		var ch := ContentLoader.chapter(subject, c)
		var n := ContentLoader.room_count(subject, c)
		var st := "✓ сэргэсэн" if done else ("%d / %d өрөө" % [GameState.chapter_done_rooms(subject, c), n] if unlocked else ("удахгүй" if n == 0 else "түгжээтэй"))
		var lab := LP.label("%s\n%s" % [ch.get("name", "Бүлэг %d" % c), st], 40, Color("#1d2733") if unlocked else Color("#4a525c"))
		lab.position = p + Vector3(0, 4.4, 0)
		world.add_child(lab)
		if done:
			world.add_child(LP.cyl(0.04, 0.04, 1.4, 4, Color("#6b4a30"), p + Vector3(1.0, 3.2, 0)))
			world.add_child(LP.box(Vector3(0.6, 0.35, 0.04), Color("#2c8a4f"), p + Vector3(1.3, 3.7, 0)))

	# dood sheet
	var nx := GameState.next_room(subject)
	if nx.is_empty():
		build_sheet("Бэлэн өрөөнүүд дууслаа", "Шинэ өрөө удахгүй нэмэгдэнэ", "Орох", Callable(), [["Жагсаалтаар", _open_list]])
	else:
		var ch := ContentLoader.chapter(subject, nx["c"])
		build_sheet("Дараагийн өрөө · " + str(ch.get("semester", "")), "%s · Өрөө %d" % [ch.get("name", ""), nx["r"]], "Орох",
			func(): _go_building(nx["c"]), [["Жагсаалтаар", _open_list]])


func _open_list() -> void:
	main.show_screen("island", {"subject": subject})


func _on_tap(hit: Vector3) -> void:
	# barilga deer darsan uu?
	for i in _bpos.size():
		var p: Vector3 = _bpos[i]
		if Vector2(hit.x - p.x, hit.z - p.z).length() < 1.8:
			_go_building(i + 1)
			return
	walk_to(hit)


func _go_building(c: int) -> void:
	var n := ContentLoader.room_count(subject, c)
	if n == 0:
		main.toast("Энэ бүлгийн өрөөнүүд бэлдэгдэж байна.")
		walk_to(_doors[c - 1])
		return
	if not GameState.chapter_unlocked(subject, c):
		main.toast("Өмнөх бүлгээ дуусгахад гүүр засагдаж энэ лаборатори нээгдэнэ.")
		walk_to(_doors[c - 1])
		return
	walk_to(_doors[c - 1], func(): main.show_screen("lab", {"subject": subject, "c": c}))
