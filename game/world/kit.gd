class_name KIT
extends RefCounted
## KayKit (CC0) 3D zagvaruudiig achaalna. assets/kit/<bagts>/<ner>.gltf
## Jishee: KIT.make("hex/trees_A_large", Vector3(1, 0, 2), 1.5, 30)

static var _cache := {}


static func scene(path: String) -> PackedScene:
	if not _cache.has(path):
		var f := "res://assets/kit/%s.gltf" % path
		_cache[path] = load(f) if ResourceLoader.exists(f) else null
	return _cache[path]


## zagvar uusgeed bairluulna. Oldohgui bol hooson Node3D butsaana (togloom unahgui)
static func make(path: String, pos := Vector3.ZERO, scale_ := 1.0, rot_deg := 0.0) -> Node3D:
	var ps := scene(path)
	var n: Node3D = ps.instantiate() if ps else Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * scale_
	n.rotation_degrees.y = rot_deg
	return n


## Zagvariin hemjee (AABB) - bairluulahad heregtei
static func aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Ungu urjuuleh (jishee: tsaivar tsagaan chuluug baraan bolgoh)
static func tint(n: Node, c: Color) -> Node:
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i)
			if base is StandardMaterial3D:
				var d := (base as StandardMaterial3D).duplicate() as StandardMaterial3D
				d.albedo_color = d.albedo_color * c
				mi.set_surface_override_material(i, d)
	return n
