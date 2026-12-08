class_name PH
extends RefCounted
## Poly Haven (CC0) bodit model, PBR texture achaalna.
## Fail: assets/polyhaven/models/<ner>/<ner>.gltf, assets/polyhaven/textures/<ner>/<ner>_diff_1k.jpg
## Tatah: python3 tools/fetch_polyhaven.py
## Model-uud bodit hemjeetei (metr), tiim bolohoor scale = 1 bol jinhene hemjee.

static var _scenes := {}
static var _mats := {}


static func scene(name_: String) -> PackedScene:
	if not _scenes.has(name_):
		var f := "res://assets/polyhaven/models/%s/%s.gltf" % [name_, name_]
		_scenes[name_] = load(f) if ResourceLoader.exists(f) else null
	return _scenes[name_]


## Model uusgene. Oldohgui bol hooson Node3D (togloom unahgui)
static func make(name_: String, pos := Vector3.ZERO, scale_ := 1.0, rot_deg := 0.0) -> Node3D:
	var ps := scene(name_)
	var n: Node3D = ps.instantiate() if ps else Node3D.new()
	n.position = pos
	n.scale = Vector3.ONE * scale_
	n.rotation_degrees.y = rot_deg
	return n


## PBR material: ungu + normal + barzgar (roughness). uv = havtangiin davtalt
static func mat(tex: String, uv := Vector2.ONE, tint := Color.WHITE) -> StandardMaterial3D:
	var key := "%s_%s_%s" % [tex, uv, tint]
	if _mats.has(key):
		return _mats[key]
	var base := "res://assets/polyhaven/textures/%s/%s_" % [tex, tex]
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	if ResourceLoader.exists(base + "diff_1k.jpg"):
		m.albedo_texture = load(base + "diff_1k.jpg")
	if ResourceLoader.exists(base + "nor_gl_1k.jpg"):
		m.normal_enabled = true
		m.normal_texture = load(base + "nor_gl_1k.jpg")
	if ResourceLoader.exists(base + "rough_1k.jpg"):
		m.roughness_texture = load(base + "rough_1k.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.uv1_scale = Vector3(uv.x, uv.y, 1)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m


## Texture-tei hairtsag (shal, hana, shiree). Triplanar: hemjeenees ul hamaaran
## texture ijil tom haragdana (1 davtalt = 'tile' metr)
static func box(size: Vector3, tex: String, pos := Vector3.ZERO, tile := 2.0, tint := Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	var key := "%s_tri_%s_%s" % [tex, tile, tint]
	if not _mats.has(key):
		var m: StandardMaterial3D = mat(tex, Vector2.ONE, tint).duplicate()
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / tile
		_mats[key] = m
	mi.material_override = _mats[key]
	return mi
