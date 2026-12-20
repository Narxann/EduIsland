class_name ZoneStreamer
extends Node
## Hongon (lite) gorim: toglogchoos hol baigaa bvsiig (lab, park, aral) NUUNA.
## Neg dor 900+ obiekt zurahiin orond oir baigaa 2-3 bvsiig l zurna -> huuchin utsand draw call ih buurna.
##  - Collision, Area3D hevereeree (nuusan bvs ruu alhaj ochij bolno, oirtohod dahiad haragdana)
##  - Gazryn zurag ene 3D ertontsiig huvaaj ashigladag -> map neegdsen vyd bvh bvsiig haruulna (show_all)
##  - 0.25 sek tutam shalgana (frame bvrt bish)

const VIEW := 40.0     # bvsiin hil-ees iim zaid toglogch oirtvol haragdana
const TICK := 0.25

var player: Node3D
var zones: Array = []   # [{node, aabb}]
var paused := false
# Akademi: 68 MultiMesh (300k gurvaljin) barilga dotor tarsan tul bvseer huvaagdahgvi.
# Dotorh (hana, deverees dotogsh) MultiMesh-iig toglogch hashaanii gadna bol nuuna.
var academy_zone: AcademyZone
var interior: Array = []
var yard: Array = []     # hashaanii chimeglel (hos bagana 98k, usan orgiluur 16k...) - hol bol nuuna
const YARD_VIEW := 20.0
var _t := 0.0


static func create(scene: Node3D, player_node: Node3D) -> ZoneStreamer:
	var z := ZoneStreamer.new()
	z.name = "ZoneStreamer"
	z.player = player_node
	var cands: Array = []
	var sd := scene.get_node_or_null("ScienceDistrict")
	if sd:
		cands.append_array(sd.get_children())
	for n in ["MathIsland", "GothicAcademy", "SpawnIslet"]:
		var c := scene.get_node_or_null(n)
		if c:
			cands.append(c)
	var ga := scene.get_node_or_null("GothicAcademy")
	for c in cands:
		if c == ga:
			continue   # Akademiig tusad ni (dotor/gadna)
		z._add(c, player_node, 0)
	scene.add_child(z)
	return z


## Akademiin dotorh MultiMesh/mesh-iig oloh: bvh instance ni barilgyn dotor (hananaas 1.5 m dotogsh)
func setup_academy(az: AcademyZone) -> int:
	academy_zone = az
	if az == null or az.academy == null:
		return 0
	var ac: Node3D = az.academy
	for g in ac.find_children("*", "GeometryInstance3D", true, false):
		var pts: Array = []
		if g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			var mm := (g as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				pts.append(ac.to_local((g as Node3D).global_transform * mm.get_instance_transform(i).origin))
		elif g is MeshInstance3D:
			var ab: AABB = (g as MeshInstance3D).global_transform * (g as MeshInstance3D).get_aabb()
			pts = [ac.to_local(ab.position), ac.to_local(ab.end)]
		else:
			continue
		if pts.is_empty():
			continue
		var all_in := true
		var all_yard := true
		for p in pts:
			if not (p.x > -29.0 and p.x < 23.0 and p.z > -11.0 and p.z < 10.8):
				all_in = false
			# hashaa: barilgyn urd (z > 12.3), hashaanii hvree dotor
			if not (p.x > -31.0 and p.x < 25.0 and p.z > 12.3 and p.z < 37.0):
				all_yard = false
		if all_in:
			interior.append(g)
		elif all_yard:
			yard.append(g)
	return interior.size() + yard.size()


## Akademiin local koordinatad hashaanii tegsh ontsogoos toglogch hvrtel zai
func _yard_dist(p_world: Vector3) -> float:
	var p := academy_zone.academy.to_local(p_world)
	var dx := maxf(maxf(-31.0 - p.x, p.x - 25.0), 0.0)
	var dz := maxf(maxf(12.3 - p.z, p.z - 37.0), 0.0)
	return Vector2(dx, dz).length()


## Tom bvs (Labs = 500 obiekt, Akademi 130 m) bol dotorh hesgeer ni huvaana: jijig heseg = ilvv oir nuuna
func _add(c: Node, player_node: Node, depth: int) -> void:
	if not (c is Node3D) or c == player_node or c is CollisionObject3D:
		return
	var geo := c.find_children("*", "VisualInstance3D", true, false).size()
	if geo == 0:
		return
	var ab := _aabb_of(c)
	if (geo > 40 or ab.size.length() > 90.0) and depth < 3 and c.get_child_count() >= 2:
		for ch in c.get_children():
			_add(ch, player_node, depth + 1)
		return
	if ab.size.length() < 1.0:
		return
	zones.append({"node": c, "aabb": ab})


static func _aabb_of(n: Node) -> AABB:
	var ab := AABB()
	var first := true
	for g in n.find_children("*", "VisualInstance3D", true, false):
		var a: AABB = (g as VisualInstance3D).global_transform * (g as VisualInstance3D).get_aabb()
		if first:
			ab = a
			first = false
		else:
			ab = ab.merge(a)
	return ab


## toglogchoos bvsiin hamgiin oir tseg hvrtel zai (bvsiin dotor bol 0)
static func dist_to(ab: AABB, p: Vector3) -> float:
	var q := Vector3(clampf(p.x, ab.position.x, ab.end.x), clampf(p.y, ab.position.y, ab.end.y), clampf(p.z, ab.position.z, ab.end.z))
	return q.distance_to(p)


func _process(delta: float) -> void:
	if paused or player == null:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	update_now()


func update_now() -> int:
	var shown := 0
	if academy_zone and not interior.is_empty():
		var near := academy_zone.in_area(player.global_position)   # barilga + hashaa
		for g in interior:
			if is_instance_valid(g) and (g as Node3D).visible != near:
				(g as Node3D).visible = near
	if academy_zone and not yard.is_empty():
		var yn := _yard_dist(player.global_position) < YARD_VIEW
		for g in yard:
			if is_instance_valid(g) and (g as Node3D).visible != yn:
				(g as Node3D).visible = yn
	for z in zones:
		var n: Node3D = z["node"]
		if not is_instance_valid(n):
			continue
		var on := dist_to(z["aabb"], player.global_position) < VIEW
		if n.visible != on:
			n.visible = on
		if on:
			shown += 1
	return shown


## Gazryn zurag neegdehed: bvgdiig haruulna
func show_all() -> void:
	paused = true
	for g in interior + yard:
		if is_instance_valid(g):
			(g as Node3D).visible = true
	for z in zones:
		if is_instance_valid(z["node"]):
			(z["node"] as Node3D).visible = true


func resume() -> void:
	paused = false
	update_now()
