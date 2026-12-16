class_name WorldOptimizer
## 3D ertontsiig hurdasgah + Compatibility renderer-t tohiruulah (B-iin scene-iig oorchlohgui, ajillah uyd).
##   - jijig yum holoos haragdahgui (visibility range), jijig yum suuder tusgahgui
##   - Label3D zovhon oirhon haragdana
##   - nar: suudriin zai bagasgana
##   - Compatibility (Android/Web): SSAO baihgui tul ongo, kontrastiig nemj tohiruulna

static func apply(root: Node) -> Dictionary:
	var stats := {"meshes": 0, "culled": 0, "no_shadow": 0, "labels": 0}
	stats["batched"] = batch(root)
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if g is Label3D:
			g.visibility_range_end = 45.0
			g.visibility_range_end_margin = 5.0
			stats["labels"] += 1
			continue
		var aabb := _world_aabb(g)
		var sz := aabb.size.length()
		if sz <= 0.0:
			continue
		stats["meshes"] += 1
		# jijig yum (chuluu, tsetseg, tavilga) - hol bol zurahgui
		if sz < 12.0:
			g.visibility_range_end = clampf(sz * 22.0, 35.0, 180.0)
			g.visibility_range_end_margin = 6.0
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			stats["culled"] += 1
		if sz < 2.5 and g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			stats["no_shadow"] += 1
	for l in root.find_children("*", "DirectionalLight3D", true, false):
		var sun := l as DirectionalLight3D
		sun.directional_shadow_max_distance = 70.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if _is_compat():
		for we in root.find_children("*", "WorldEnvironment", true, false):
			var env: Environment = we.environment
			if env:
				env.ssao_enabled = false
				env.fog_density = 0.0008
				# zarim hesegt heterhii gereltei, nvd gyalbaj bsan -> bagasgav
				env.tonemap_exposure = 0.8
				env.adjustment_enabled = true
				env.adjustment_saturation = 1.05
				env.adjustment_contrast = 1.04
				env.glow_intensity = 0.3
				env.glow_hdr_threshold = 1.5
	return stats


static func _is_compat() -> bool:
	var m := str(ProjectSettings.get_setting("rendering/renderer/rendering_method", ""))
	return m == "gl_compatibility"


static func _world_aabb(g: GeometryInstance3D) -> AABB:
	var a := g.get_aabb()
	var s := g.global_transform.basis.get_scale() if g.is_inside_tree() else g.scale
	return AABB(a.position * s, a.size * s)


## Ijil mesh + ijil material-tai statik yumsiig (hex tile, mod, chuluu) neg MultiMesh bolgono.
## Script-tei node (vvl, bolor, station, toglogch) bolon ted nariin dotorhiig hondohgui.
## Collision tusdaa StaticBody-d baigaa tul mesh-iig nuuhad yu ch evdrehgui.
static func batch(root: Node, min_count := 3) -> int:
	var groups := {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or _has_script_above(mi, root):
			continue
		var has_surf_override := false
		for i in mi.get_surface_override_material_count():
			if mi.get_surface_override_material(i) != null:
				has_surf_override = true
		if has_surf_override:
			continue
		var key := "%d|%d|%d" % [mi.mesh.get_instance_id(), mi.material_override.get_instance_id() if mi.material_override else 0, mi.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(mi)
	var merged := 0
	var holder := Node3D.new()
	holder.name = "BatchedStatic"
	root.add_child(holder)
	for key in groups:
		var arr: Array = groups[key]
		if arr.size() < min_count:
			continue
		var first: MeshInstance3D = arr[0]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = first.mesh
		mm.instance_count = arr.size()
		for i in arr.size():
			mm.set_instance_transform(i, (arr[i] as MeshInstance3D).global_transform)
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = first.material_override
		mmi.cast_shadow = first.cast_shadow
		holder.add_child(mmi)
		for m in arr:
			m.visible = false
		merged += arr.size()
	return merged


static func _has_script_above(n: Node, root: Node) -> bool:
	var p := n
	while p != null and p != root:
		if p.get_script() != null or p is CharacterBody3D:
			return true
		p = p.get_parent()
	return false
