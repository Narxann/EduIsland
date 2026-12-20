class_name AcademyZone
extends Node
## Shine Gothic Akademi - araliin Akademiin hesegt (huuchin KayKit tsaizni orond) zogsono.
## Lab-iin barilguudtai oirolts hemjeetei bolgoj 0.6 dahin jijigrvvlsen, fasad n zvvn tiish (gvvr ruu) harna.
## Araliin scene failiig (B-iin) oorchlohgvi: togloom ajillah vyed huuchin barilga, mod-iig hasna.

const SCENE := "res://assets/academy/academy_v2.scn"
const SCALE := 0.6
const ORIGIN := Vector3(-13.5, 0, -1.8)      # Ih tanhimiin tov
const YAW_DEG := 90.0                        # local +z (fasad) -> world +x (zvvn, gvvr)
## Barilga + hashaanii ezleh talbai (world): ene dotorh huuchin yum hasagdana
const CLEAR_MIN := Vector2(-22.5, -17.5)
const CLEAR_MAX := Vector2(9.0, 17.5)

var screen: Node
var scene: Node3D
var academy: Node3D
var museum: Museum
var inside := false
var _we: WorldEnvironment
var _env_island: Environment
var _env_academy: Environment


## 1) WorldOptimizer-ees OMNO duudna: huuchin barilga, mod-iig hasna (optimizer batch-d orchihoos omno)
static func prepare(world_scene: Node3D, world_screen: Node) -> AcademyZone:
	var z := AcademyZone.new()
	z.name = "AcademyZone"
	z.screen = world_screen
	z.scene = world_scene
	world_scene.add_child(z)
	z._clear_old()
	return z


## 2) WorldOptimizer-iin DARAA: shine akademi (bake hiigdsen MultiMesh-iig optimizer oorchlohgvi)
func attach() -> AcademyZone:
	_build()
	if academy:
		museum = Museum.new(self, screen)
	return self


func _in_clear(p: Vector3) -> bool:
	return p.x > CLEAR_MIN.x and p.x < CLEAR_MAX.x and p.z > CLEAR_MIN.y and p.z < CLEAR_MAX.y


## Barilga/hashaanii talbai (world, gazar deer): ehleed tovchhon tegsh ontsogtoor
const FOOT := [Rect2(-21.3, -16.8, 15.6, 33.6), Rect2(-6.3, -11.2, 15.3, 18.8)]


## Node-iin mesh-iin hemjee (AABB) talbaitai davhtsah eseh (tov tseg n gadna baisan ch mesh n dotogsh orj bolno)
func _overlaps(n: Node3D) -> bool:
	var a := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		a = bb if first else a.merge(bb)
		first = false
	if first:
		return _in_clear(n.global_position)
	var r := Rect2(a.position.x, a.position.z, a.size.x, a.size.z)
	for f in FOOT:
		if (f as Rect2).intersects(r):
			return true
	return false


## Huuchin Akademi (tsaiz, tsamhag, nomiin san, hana, tug, tsagnii tsamhag) + talbai dahi mod, kristal
func _clear_old() -> void:
	var isle := scene.find_child("MagicAcademyIsle", true, false)
	if isle == null:
		return
	var old := isle.get_node_or_null("MagicAcademy")
	if old:
		old.queue_free()
	for grp in ["Forest", "Rocks", "Crystals", "Flora", "Props", "Hills"]:
		var g := isle.get_node_or_null(grp)
		if g == null:
			continue
		for c in g.get_children():
			if c is Node3D and _overlaps(c as Node3D):
				c.queue_free()
	# modnii collision (IslandCollision/TreeN) - vgvi bol barilga dotor vl haragdah hana bolno
	var ic := isle.get_node_or_null("IslandCollision")
	if ic:
		for c in ic.get_children():
			if not (c is CollisionShape3D):
				continue
			var cs := c as CollisionShape3D
			if cs.shape is ConcavePolygonShape3D:
				_flatten_terrain(cs)
			elif _in_clear(cs.global_position):
				cs.queue_free()


## Araliin Terrain collision-d huuchin tsaiz/tsamhgiin hana orson bsan (tanhim dotor vl haragdah saad).
## Talbai dotorh 0.05 m-ees ondor gurvaljnuudiig hasaj shine shape hiine.
func _flatten_terrain(cs: CollisionShape3D) -> void:
	var faces: PackedVector3Array = (cs.shape as ConcavePolygonShape3D).get_faces()
	var xf := cs.global_transform
	var keep := PackedVector3Array()
	var removed := 0
	for i in range(0, faces.size(), 3):
		var a := xf * faces[i]
		var b := xf * faces[i + 1]
		var c := xf * faces[i + 2]
		var cen := (a + b + c) / 3.0
		if _in_clear(cen) and maxf(a.y, maxf(b.y, c.y)) > 0.05:
			removed += 1
			continue
		keep.append(faces[i])
		keep.append(faces[i + 1])
		keep.append(faces[i + 2])
	var ns := ConcavePolygonShape3D.new()
	ns.set_faces(keep)
	cs.shape = ns
	print("academy: terrain tri hasav ", removed)


func _build() -> void:
	# Akademi dotor: dulaan, ivory ongond taarsan gerel (araliin hoh tengeriin gerel saaral bolgoj bsan)
	for c in scene.find_children("*", "WorldEnvironment", true, false):
		_we = c
		break
	if _we and _we.environment:
		_env_island = _we.environment
		_env_academy = _env_island.duplicate()
		_env_academy.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env_academy.ambient_light_color = Color("#EDE3D2")
		_env_academy.ambient_light_energy = 0.45
		_env_academy.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		_env_academy.tonemap_exposure = 0.86
		_env_academy.adjustment_enabled = true
		_env_academy.adjustment_saturation = 1.1
		_env_academy.adjustment_contrast = 1.05
		_env_academy.fog_enabled = false
		if Graphics.is_low():
			_env_academy.glow_enabled = false
	academy = load(SCENE).instantiate()
	academy.name = "GothicAcademy"
	academy.scale = Vector3.ONE * SCALE
	academy.rotation_degrees.y = YAW_DEG
	academy.position = ORIGIN
	scene.add_child(academy)
	# lab-d zoriulsan tom nogoon hawtgai, gazar, hil collision-iig hasna (aral oorii gazartai)
	for mmi in academy.find_children("*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		if mm and mm.mesh and mm.mesh.get_aabb().size.x > 100.0:
			mmi.queue_free()
	var body := academy.get_node_or_null("Collision")
	if body:
		for cs in body.get_children():
			var sh = (cs as CollisionShape3D).shape
			if sh is BoxShape3D and ((sh as BoxShape3D).size.y >= 7.9 or (sh as BoxShape3D).size.x >= 60.0):
				cs.queue_free()


## Akademiin barilga (tanhim + jigvvr) dotor baigaa eseh (hashaa orohgvi)
func is_inside(pos: Vector3) -> bool:
	if academy == null:
		return false
	var local := academy.to_local(pos)
	return local.x > -30.5 and local.x < 24.5 and local.z > -12.5 and local.z < 12.3


## Hashaa orolt (bvsiin ner) - barilga + hashaa
func in_area(pos: Vector3) -> bool:
	if academy == null:
		return false
	var local := academy.to_local(pos)
	return local.x > -31 and local.x < 25 and local.z > -13 and local.z < 37


## Frame bvr: barilga dotor bol dulaan gerel
func sync(pos: Vector3) -> void:
	var now := is_inside(pos)
	if now == inside:
		return
	inside = now
	if _we and _env_academy:
		_we.environment = _env_academy if now else _env_island
