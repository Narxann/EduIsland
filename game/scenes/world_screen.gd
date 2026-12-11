extends WorldScreen
## Delhii zurag (3D): tenger deer huvj bui 4 aral. Aral bur yavtsaaraa saaral -> ungutei bolno.
## Aral deer darval tuhain araliin 3D yertunts ruu orno.

# delgets deer: fizik zuun deed, matematik baruun dood (concept zurag 2)
const ISL_POS := [Vector3(-4.0, 0.5, -9.5), Vector3(3.6, -1.5, 6.0)]
# daraagiin shatnii aral (saaral, manantai, darj orohgui)
const NEXT := [["Хими", Vector3(8.0, -4.0, -6.0)], ["Мэдээлэл зүй", Vector3(-8.0, -4.5, 4.0)]]

var _isl: Array = []     # [{node, base_y, subject, center}]
var _t := 0.0


func _init() -> void:
	outdoor = true


func _env_ready(env: Environment) -> void:
	env.fog_density = 0.0012   # holoos harah tul manan bag


func _build_world() -> void:
	has_player = false
	floor_y = 0.5
	# deereesh, bag zereg naluu perspective kamer
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.fov = 64
	cam_center = Vector3(0, -1.5, -1.0)
	cam_offset = Vector3(0, 15.5, 16.0)
	main.set_top("EduIsland", "8-р анги · %s" % main.sync_text())

	for i in ContentLoader.islands.size():
		var isl: Dictionary = ContentLoader.islands[i]
		var sid: String = isl["id"]
		var p: Vector3 = ISL_POS[i % ISL_POS.size()]
		var total: int = max(1, ContentLoader.total_rooms(sid))
		var done: int = GameState.done_count(sid)
		var accent := Color(isl.get("color", "#2f6fde"))
		var node := Node3D.new()
		node.position = p
		world.add_child(node)
		node.add_child(SCN.island(5.6, 1.0, 21 + i * 17, 2.4 + i * 1.3))
		# gol barilguud (bulguudiin barilgaas tsugluulsan "kampus")
		var b1 := SCN.campus(sid, 1, accent)
		b1.position = Vector3(-0.8, 0.5, -0.6)
		b1.rotation.y = PI / 5
		node.add_child(b1)
		var b3 := SCN.campus(sid, 3, accent)
		b3.position = Vector3(2.2, 0.5, 1.6)
		b3.scale = Vector3.ONE * 0.6
		b3.rotation.y = -PI / 6
		node.add_child(b3)
		SCN.decorate(node, Vector3.ZERO, 5.6, [[Vector3(-0.8, 0, -0.6), 3.2], [Vector3(2.2, 0, 1.6), 2.4]], 31 + i * 5)
		var lab := LP.label("%s  %d/%d" % [isl["name"], done, total], 64, Color.WHITE)
		lab.outline_modulate = Color(0.06, 0.1, 0.17, 0.9)
		lab.outline_size = 16
		lab.position = Vector3(0, 7.5, 0)
		node.add_child(lab)
		_isl.append({"node": node, "base_y": p.y, "subject": sid, "center": p})
	# daraagiin shat: saaral, manantai aral
	for nx in NEXT:
		var np: Vector3 = nx[1]
		var ni := SCN.island(3.2, 0.0, 77 + int(np.x), 0.0)
		ni.position = np
		world.add_child(ni)
		var nb := KIT.make("hex/building_tower_A_blue", np + Vector3(0, 0.5, 0), 1.8)
		SCN.gray_out(nb)
		world.add_child(nb)
		var fog := SCN.mist(np + Vector3(0, 1.0, 0), 3.6)
		world.add_child(fog)
		var nl := LP.label("%s · удахгүй" % nx[0], 44, Color("#e6ebf1"))
		nl.outline_modulate = Color(0.2, 0.25, 0.32, 0.8)
		nl.position = np + Vector3(0, 4.2, 0)
		world.add_child(nl)
	SCN.cloud_sea(world, Vector3(0, 0, -3), 34.0, -15.0, 16, 5)

	var subj: String = GameState.last_subject
	var info := ContentLoader.get_island(subj)
	build_sheet("Үргэлжлүүлэх", "%s · %d / %d өрөө" % [info.get("title", subj), GameState.done_count(subj), ContentLoader.total_rooms(subj)],
		"Орох", func(): main.show_screen("island3d", {"subject": subj}), [["Миний дүр", func(): main.show_screen("avatar")], ["3D Академи", func(): main.show_screen("world3d", {"spawn": "academy"})]])


func _tick(delta: float) -> void:
	_t += delta
	for i in _isl.size():
		var it: Dictionary = _isl[i]
		it["node"].position.y = it["base_y"] + sin(_t * 0.9 + i * 1.7) * 0.25


func _on_tap(hit: Vector3) -> void:
	var best := -1
	var bd := 6.5
	for i in _isl.size():
		var c: Vector3 = _isl[i]["center"]
		var d := Vector2(hit.x - c.x, hit.z - c.z).length()
		if d < bd:
			bd = d
			best = i
	if best >= 0:
		main.show_screen("island3d", {"subject": _isl[best]["subject"]})
