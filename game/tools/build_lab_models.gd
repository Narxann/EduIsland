extends SceneTree
## Mint/Vinish-ees tatsan lab model-uudiig utsand tohiruulj (gurvaljin ~2.5k, zovhon ongonii texture 256, toon gerel)\n## res://assets/lab/models/<kind>.scn bolgoj hadgalna.
## Ajilluulah: godot47 --headless --path . -s res://tools/build_lab_models.gd -- <eh_faile_hawtas>
## Eh faile tuhain hawtsand l baina, repo-d orohgvi (tom).

# kind -> [eh faile, zorilgo gurvaljin]
const LIST := {
	"battery": ["aa-battery", 6000],
	"bulb": ["incandescent-light-bulb", 3500],
	"switch": ["light-switch", 2000],
	"thermal/thermometer": ["glass-lab-thermometer", 2500],
	"thermal/test_tube": ["glass-test-tube", 2500],
	"thermal/flask": ["glass-erlenmeyer-flask", 3000],
	"thermal/spirit_lamp": ["alcohol-spirit-lamp", 3500],
	"thermal/ring_stand": ["laboratory-ring-stand", 3000],
	"thermal/tripod": ["wire-gauze-tripod-stand", 3500],
	"thermal/bunsen_burner": ["bunsen-burner", 4200],
}
const TEX := 256


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var src: String = args[0] if args.size() > 0 else "/home/claude/labsrc"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/lab/models/thermal"))
	for kind in LIST:
		var item: Array = LIST[kind]
		var gs := GLTFState.new()
		var doc := GLTFDocument.new()
		if doc.append_from_file(src + "/" + item[0] + ".glb", gs) != OK:
			print("ALDAA: ", item[0])
			continue
		var before := 0
		var after := 0
		for gm in gs.get_meshes():
			var im: ImporterMesh = gm.mesh
			var r := _simplify(im, item[1])
			before += r[0]
			after += r[1]
		var scene: Node3D = doc.generate_scene(gs)
		_toonify(scene)
		var out: String = "res://assets/lab/models/" + kind + ".scn"
		var ps := PackedScene.new()
		ps.pack(scene)
		var err := ResourceSaver.save(ps, out, ResourceSaver.FLAG_COMPRESS)
		print("%s: %d -> %d gurvaljin, %s" % [kind, before, after, "OK" if err == OK else "save err %d" % err])
	quit()


## generate_lods-oor meshoptimizer ajilluulaad zorilgod oir LOD-iig vndsen mesh bolgono
func _simplify(im: ImporterMesh, target: int) -> Array:
	var total := 0
	for s in im.get_surface_count():
		total += im.get_surface_arrays(s)[Mesh.ARRAY_INDEX].size() / 3
	if total <= target:
		return [total, total]
	im.generate_lods(60.0, 25.0, [])
	var surfaces := []
	var out_total := 0
	for s in im.get_surface_count():
		var arr: Array = im.get_surface_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var want: int = int(float(idx.size()) * target / total)
		var best := idx
		for l in im.get_surface_lod_count(s):
			var li := im.get_surface_lod_indices(s, l)
			if li.size() >= 3 and abs(li.size() - want) < abs(best.size() - want):
				best = li
		arr = _compact(arr, best)
		out_total += best.size() / 3
		surfaces.append([im.get_surface_primitive_type(s), arr, im.get_surface_material(s), im.get_surface_name(s)])
	im.clear()
	for sf in surfaces:
		im.add_surface(sf[0], sf[1], [], {}, sf[2], sf[3])
	return [total, out_total]


## Ashiglagdahgvi bolson vertex-vvdiig hasna (ugvi bol faile tom hevеэрээ)
func _compact(arr: Array, idx: PackedInt32Array) -> Array:
	var remap := {}
	var order := PackedInt32Array()
	var new_idx := PackedInt32Array()
	new_idx.resize(idx.size())
	for i in idx.size():
		var v: int = idx[i]
		if not remap.has(v):
			remap[v] = order.size()
			order.append(v)
		new_idx[i] = remap[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for k in Mesh.ARRAY_MAX:
		var src = arr[k]
		if src == null or k == Mesh.ARRAY_INDEX:
			continue
		var per := 4 if k == Mesh.ARRAY_TANGENT else 1
		var dst = src.duplicate()
		dst.resize(order.size() * per)
		for n in order.size():
			for c in per:
				dst[n * per + c] = src[order[n] * per + c]
		out[k] = dst
	out[Mesh.ARRAY_INDEX] = new_idx
	return out


## Bodit PBR material -> low-poly ertontstei zohitsoh toon material (normal/ORM map hereggvi)
func _toonify(root: Node) -> void:
	var cache := {}
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		mi.owner = root
		var mesh: Mesh = mi.mesh
		for s in mesh.get_surface_count():
			var old := mesh.surface_get_material(s) as BaseMaterial3D
			var key = old if old else "none"
			if not cache.has(key):
				var m := StandardMaterial3D.new()
				m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				m.specular_mode = BaseMaterial3D.SPECULAR_TOON
				m.roughness = 0.9
				m.metallic = 0.0
				if old:
					m.albedo_color = old.albedo_color
					m.transparency = old.transparency
					var t := old.albedo_texture
					if t:
						var img := t.get_image()
						if img.is_compressed():
							img.decompress()
						if img.get_width() > TEX:
							img.resize(TEX, TEX * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
						m.albedo_texture = ImageTexture.create_from_image(img)
				cache[key] = m
			mesh.surface_set_material(s, cache[key])
	for n in root.find_children("*", "", true, false):
		n.owner = root
