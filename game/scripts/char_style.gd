class_name CharStyle
extends RefCounted
## Shine dvrvvd = KayKit vndsen dvr (ijil yas, ijil animatsi) + oor ongonii texture + nemelt (gezeg).
## Shine 3D asset tatahgvi: texture-iig tools/make_char_textures.py gargadag.

const KAY := "res://assets/characters/kaykit_adventurers/"
const DIR := "res://assets/characters/eduisland_styles/"

## id -> {base: vndsen glb, hide: nuuh mesh, tex: {mesh-iin togsgol: png}, braids: vsnii ongo}
const STYLES := {
	"Narnaa": {"base": "Rogue", "hide": ["Rogue_Cape"],
		"tex": {"Head": "narnaa_head.png", "Body": "narnaa_body.png", "ArmLeft": "narnaa_body.png", "ArmRight": "narnaa_body.png"},
		"braids": Color("#2a1e1a")},
	"Star": {"base": "Rogue", "hide": [],
		"tex": {"Head": "star_head.png", "Body": "star_body.png", "ArmLeft": "star_body.png", "ArmRight": "star_body.png", "Cape": "star_body.png"}},
	"Engineer": {"base": "Knight", "hide": ["Knight_Helmet", "Knight_Cape"],
		"tex": {"Head": "engineer_head.png", "Body": "engineer_body.png", "ArmLeft": "engineer_body.png", "ArmRight": "engineer_body.png", "LegLeft": "engineer_body.png", "LegRight": "engineer_body.png"}},
}


## Dvriin glb-iin ner (Narnaa -> Rogue)
static func base_of(id: String) -> String:
	return STYLES[id]["base"] if STYLES.has(id) else id


static func glb_path(id: String) -> String:
	return KAY + base_of(id) + ".glb"


## Bie-iin mesh-iin ehlel (Rogue_, Knight_ ...)
static func body_prefix(id: String) -> String:
	return base_of(id).split("_")[0] + "_"


## 1-r hvnii gart: shine dvriin hantsuinii ongo
static func arm_texture(id: String) -> Texture2D:
	if STYLES.has(id) and STYLES[id]["tex"].has("ArmLeft"):
		return load(DIR + STYLES[id]["tex"]["ArmLeft"])
	return null


## Model deer ongo, nuuh, gezeg hiine. Busad tohioldold yu ch hiihgvi.
static func apply(model: Node3D, id: String) -> void:
	if not STYLES.has(id):
		return
	var st: Dictionary = STYLES[id]
	var pre := body_prefix(id)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.name in st["hide"]:
			m.visible = false
			continue
		var part := str(m.name).trim_prefix(pre)
		if st["tex"].has(part):
			var base := m.get_active_material(0) as StandardMaterial3D
			if base:
				var nm := base.duplicate() as StandardMaterial3D
				nm.albedo_texture = load(DIR + st["tex"][part])
				# material_override-iig malgai/nomrogiin ongo ashigladag tul surface override
				m.set_surface_override_material(0, nm)
	if st.has("braids"):
		_add_braids(model, st["braids"])


## Hoyor urt svljsen gezeg: tolgoinii yasand zalgana (tolgoitoi hamt hodolno).
static func _add_braids(model: Node3D, col: Color) -> void:
	var sk := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null or sk.find_bone("head") < 0:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "Braids"
	ba.bone_name = "head"
	sk.add_child(ba)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.75
	var band := StandardMaterial3D.new()
	band.albedo_color = Color("#f2c6d2")   # vsnii jijig yagaan unjaa
	for side in [-1.0, 1.0]:
		# chihnii ard ehleed mor-ruu, omnoh tal-ruu unjina
		var top := Vector3(0.36 * side, 0.30, -0.08)
		var bot := Vector3(0.42 * side, -0.62, 0.16)
		var n := 9
		for i in n:
			var t := float(i) / float(n - 1)
			var seg := MeshInstance3D.new()
			var sp := SphereMesh.new()
			var r := lerpf(0.105, 0.07, t)
			sp.radius = r
			sp.height = r * 2.6
			sp.radial_segments = 8
			sp.rings = 4
			seg.mesh = sp
			seg.set_surface_override_material(0, mat)
			seg.position = top.lerp(bot, t)
			# svljmel haragdah: eelj zvvn/baruun tiish hazailgana
			seg.rotation.z = 0.45 * (1.0 if i % 2 == 0 else -1.0)
			seg.position.x += 0.012 * (1.0 if i % 2 == 0 else -1.0)
			seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ba.add_child(seg)
		# vzvvrt jijig unjaa + gezegnii vzvvr
		var tie := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.06
		cy.bottom_radius = 0.06
		cy.height = 0.05
		cy.radial_segments = 8
		tie.mesh = cy
		tie.set_surface_override_material(0, band)
		tie.position = bot + Vector3(0, -0.06, 0)
		ba.add_child(tie)
		var tip := MeshInstance3D.new()
		var cn := CylinderMesh.new()
		cn.top_radius = 0.055
		cn.bottom_radius = 0.02
		cn.height = 0.16
		cn.radial_segments = 8
		tip.mesh = cn
		tip.set_surface_override_material(0, mat)
		tip.position = bot + Vector3(0, -0.16, 0)
		ba.add_child(tip)
