extends WorldScreen
## Neg bulgiin laboratori (barilgiin dotor). Shiree = uruu (station).
## Dur station ruu yavj ochood tuhain uruunii togloom (MiniGame) ehelne.
## Shugaman: umnuh station-oo duusgaagui bol daraagiin ni tsoojtoi.

var subject := ""
var c := 1
var _spos: Array = []

const W := 12.0
const D := 10.0


func _build_world() -> void:
	subject = args.get("subject", "physics")
	c = args.get("c", 1)
	var isl := ContentLoader.get_island(subject)
	var ch := ContentLoader.chapter(subject, c)
	var n := ContentLoader.room_count(subject, c)
	joystick_mode = true
	speed = 3.6
	chase_offset = Vector3(0, 7.5, 8.0)
	cam_size = 13.5
	cam.size = cam_size
	cam_center = Vector3(0, 0, 1.2)
	cam_offset = Vector3(11, 13, 11)
	floor_y = 0.0
	rect = Rect2(-W / 2 + 0.6, -D / 2 + 0.6, W - 1.2, D - 1.2)

	main.set_top(ch.get("name", ""), "%s · %d / %d өрөө" % [isl.get("title", ""), GameState.chapter_done_rooms(subject, c), n],
		func(): main.show_screen("island3d", {"subject": subject}))

	var accent := Color(isl.get("color", "#2f6fde"))
	# shal, hana
	world.add_child(LP.box(Vector3(W, 0.3, D), Color("#b8875a"), Vector3(0, -0.15, 0)))
	world.add_child(LP.box(Vector3(W, 4.0, 0.3), Color("#eadfc8"), Vector3(0, 2.0, -D / 2)))
	world.add_child(LP.box(Vector3(0.3, 4.0, D), Color("#d9cdb2"), Vector3(-W / 2, 2.0, 0)))
	world.add_child(LP.box(Vector3(W, 0.4, 0.34), accent.darkened(0.2), Vector3(0, 0.2, -D / 2 + 0.2)))
	# samvar + tavtsan
	world.add_child(LP.box(Vector3(3.6, 2.0, 0.1), Color("#2f5a46"), Vector3(-2.0, 2.4, -D / 2 + 0.2)))
	var bl := LP.label(ch.get("name", ""), 36, Color("#f4f1e6"))
	bl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	bl.outline_size = 0
	bl.position = Vector3(-2.0, 2.4, -D / 2 + 0.27)
	world.add_child(bl)
	for x in [2.4, 3.4, 4.2]:
		world.add_child(LP.cyl(0.18, 0.2, 0.5, 6, accent.lightened(0.2), Vector3(x, 2.6, -D / 2 + 0.4)))
	world.add_child(LP.box(Vector3(3.0, 0.1, 0.6), Color("#9c6b3e"), Vector3(3.3, 2.3, -D / 2 + 0.35)))
	world.add_child(LP.tree(Vector3(-W / 2 + 0.8, 0, D / 2 - 0.9), Color("#4f9a3c")))

	# station-uud (uruu)
	for r in range(1, n + 1):
		var i := r - 1
		# 3 dasgal = 3 shiree neg egneend
		var p := Vector3(-3.8 + i * 3.8, 0, -1.6)
		_spos.append(p)
		var done: bool = GameState.room_state(subject, c, r)["done"]
		var open := GameState.room_unlocked(subject, c, r)
		var top := Color("#2c8a4f") if done else (Color("#f2b705") if open else Color("#9aa0a6"))
		world.add_child(LP.box(Vector3(2.6, 0.12, 1.3), Color("#b07d4f"), p + Vector3(0, 1.05, 0)))
		for lx in [-1.1, 1.1]:
			for lz in [-0.5, 0.5]:
				world.add_child(LP.box(Vector3(0.1, 1.0, 0.1), Color("#5a3d25"), p + Vector3(lx, 0.5, lz)))
		# shireen deerh bagaj (hicheeleer)
		_equipment(p + Vector3(0, 1.11, 0), open)
		# tuluviin dugui shal deer
		var ring := LP.cyl(0.55, 0.55, 0.04, 16, top, p + Vector3(0, 0.03, 1.3))
		world.add_child(ring)
		var room := ContentLoader.get_room(subject, c, r)
		var st := "✓" if done else ("" if open else "түгжээтэй")
		var lab := LP.label("Өрөө %d · %s\n%s" % [r, room.get("title", ""), st], 34, Color("#1d2733") if open else Color("#4a525c"))
		lab.position = p + Vector3(0, 2.6, 0)
		world.add_child(lab)

	var nx := _next_in_chapter()
	if nx > 0:
		set_pin(_spos[nx - 1] + Vector3(0, 3.6, 0))
	if nx > 0:
		build_sheet("Дараагийн өрөө", "Өрөө %d · %s" % [nx, ContentLoader.get_room(subject, c, nx).get("title", "")], "Орох",
			func(): _go_station(nx))
	else:
		build_sheet("Энэ бүлэг дууслаа", "Арал руу буцаж дараагийн бүлэг рүү оч", "Арал руу",
			func(): main.show_screen("island3d", {"subject": subject}))


## Joystick: shal deer, shireenii dotor bish
func _can_walk(p: Vector3) -> bool:
	if not rect.has_point(Vector2(p.x, p.z)):
		return false
	for sp in _spos:
		if absf(p.x - sp.x) < 1.6 and absf(p.z - sp.z) < 0.95:
			return false
	return true


func _nearby() -> Dictionary:
	if player == null:
		return {}
	for i in _spos.size():
		var front: Vector3 = _spos[i] + Vector3(0, 0, 1.3)
		if player.position.distance_to(front) < 1.2:
			var r := i + 1
			if GameState.room_unlocked(subject, c, r):
				return {"text": "Дасгал эхлэх", "cb": func(): main.show_screen("room", {"subject": subject, "c": c, "r": r, "from": "lab"})}
			return {"text": "Түгжээтэй", "cb": func(): main.toast("Өмнөх дасгалаа дуусгавал энэ ширээ нээгдэнэ.")}
	if player.position.distance_to(_start_pos()) < 1.0:
		return {"text": "Гарах", "cb": func(): main.show_screen("island3d", {"subject": subject})}
	return {}


func _start_pos() -> Vector3:
	return Vector3(0, 0, D / 2 - 0.9)   # haalganaas orj irne


func _equipment(at: Vector3, open: bool) -> void:
	var tint := 1.0 if open else 0.0
	match subject:
		"chemistry":
			world.add_child(LP.sphere(0.32, Color("#4fe07a").lerp(Color("#bbbbbb"), 1 - tint), at + Vector3(-0.5, 0.32, 0), 8))
			world.add_child(LP.cyl(0.1, 0.1, 0.5, 6, Color("#d6f1ee"), at + Vector3(-0.5, 0.75, 0)))
			world.add_child(LP.cyl(0.22, 0.28, 0.5, 8, Color("#b46cff").lerp(Color("#bbbbbb"), 1 - tint), at + Vector3(0.5, 0.25, 0)))
		"informatics":
			world.add_child(LP.box(Vector3(1.0, 0.65, 0.06), Color("#2a3442"), at + Vector3(0, 0.55, -0.25)))
			world.add_child(LP.box(Vector3(0.9, 0.5, 0.02), Color("#5df2ff").lerp(Color("#555555"), 1 - tint), at + Vector3(0, 0.55, -0.21)))
			world.add_child(LP.box(Vector3(0.9, 0.05, 0.35), Color("#3d4a5c"), at + Vector3(0, 0.03, 0.2)))
		"math":
			world.add_child(LP.box(Vector3(0.4, 0.4, 0.4), Color("#e0644a"), at + Vector3(-0.6, 0.2, 0)))
			world.add_child(LP.cyl(0.0, 0.35, 0.6, 4, Color("#f2c94c"), at + Vector3(0, 0.3, 0)))
			world.add_child(LP.sphere(0.25, Color("#4f86c6"), at + Vector3(0.6, 0.25, 0), 8))
		_:
			world.add_child(LP.box(Vector3(0.5, 0.35, 0.35), Color("#2b2f36"), at + Vector3(-0.7, 0.18, 0)))
			world.add_child(LP.box(Vector3(0.52, 0.1, 0.37), Color("#f2b705"), at + Vector3(-0.7, 0.2, 0)))
			world.add_child(LP.sphere(0.2, Color("#fff2b0") if open else Color("#cccccc"), at + Vector3(0.7, 0.35, 0), 8))
			world.add_child(LP.box(Vector3(0.45, 0.4, 0.15), Color("#f4f1e6"), at + Vector3(0, 0.2, -0.2)))


func _next_in_chapter() -> int:
	for r in range(1, ContentLoader.room_count(subject, c) + 1):
		if GameState.room_unlocked(subject, c, r) and not GameState.room_state(subject, c, r)["done"]:
			return r
	return 0


func _on_tap(hit: Vector3) -> void:
	for i in _spos.size():
		var p: Vector3 = _spos[i]
		if absf(hit.x - p.x) < 1.6 and absf(hit.z - p.z) < 1.4:
			_go_station(i + 1)
			return
	walk_to(hit)


func _go_station(r: int) -> void:
	var p: Vector3 = _spos[r - 1]
	if not GameState.room_unlocked(subject, c, r):
		main.toast("Өмнөх өрөөгөө дуусгавал энэ ширээ нээгдэнэ.")
		walk_to(p + Vector3(0, 0, 1.3))
		return
	walk_to(p + Vector3(0, 0, 1.3), func(): main.show_screen("room", {"subject": subject, "c": c, "r": r, "from": "lab"}))
