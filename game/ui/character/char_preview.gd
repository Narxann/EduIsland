class_name CharPreview
extends SubViewportContainer
## Dvriin 3D preview (Character delgets): oor SubViewport, zoolon ergene, ard ni gerel.
## KayKit Adventurers: Mage, Rogue, Knight, Barbarian, Rogue_Hooded (neg yasan bvtets, neg animatsi).

const DIR := "res://assets/characters/kaykit_adventurers/"
var vp: SubViewport
var model: Node3D
var _t := 0.0


func _init(char_name := "Mage") -> void:
	stretch = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	# utsan deer (Android GLES3) MSAA-tai SubViewport gvniig (depth) aldaj, arlyn doodh heseg
	# deed talyg darj haragddag bsan -> utsan deer MSAA-gvi
	vp.msaa_3d = Viewport.MSAA_DISABLED if Graphics.is_mobile() else Viewport.MSAA_2X
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("#9fc7c9")
	env.environment.ambient_light_energy = 0.55
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-30, -35, 0)
	key.light_energy = 1.0
	key.light_color = Color("#fff1d6")
	vp.add_child(key)
	# ard talyn altan "rim" gerel
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 160, 0)
	rim.light_energy = 0.9
	rim.light_color = Color("#d5b66b")
	vp.add_child(rim)
	# shal: nimgen dugui runa tavtsan
	var ped := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 1.05
	cy.bottom_radius = 1.12
	cy.height = 0.08
	ped.mesh = cy
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#1f3d48")
	pm.emission_enabled = true
	pm.emission = Color("#245B62")
	pm.emission_energy_multiplier = 0.4
	ped.material_override = pm
	ped.position.y = -0.04
	vp.add_child(ped)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.08
	tm.outer_radius = 1.12
	ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color("#D5B66B")
	ring.material_override = rm
	ring.position.y = 0.01
	vp.add_child(ring)
	set_char(char_name)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 6.0)
	cam.rotation_degrees.x = -9
	cam.fov = 30
	vp.add_child(cam)


func set_char(char_name: String) -> void:
	if model:
		model.queue_free()
	model = load(CharStyle.glb_path(char_name)).instantiate()
	vp.add_child(model)
	# Bolovsrolyn togloom: zevseg (selem, suh, hutga) haruulahgvi. Mage zovhon shidiin savaatai.
	var allow: Array = ["1H_Wand"] if char_name == "Mage" else []
	var body := CharStyle.body_prefix(char_name)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var n: String = mi.name
		if n.begins_with(body):
			continue
		mi.visible = n in allow
	CharStyle.apply(model, char_name)
	var ap := CharStyle.ensure_anim(model)
	if ap and ap.has_animation("Idle"):
		ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		ap.play("Idle")


func _process(delta: float) -> void:
	_t += delta
	if model:
		model.rotation.y = -0.35 + sin(_t * 0.5) * 0.25


## Goyol: malgai / nomrogiin ongo (tsvnhnii tonoglol). Mesh-iin neriin togsgoloor oldono.
static func apply_tints(root: Node, hat: String, cape: String) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var n: String = mi.name
		var col := ""
		if n.ends_with("_Cape"):
			col = cape
		elif n.ends_with("_Hat") or n.ends_with("_Helmet") or n.ends_with("_Hood"):
			col = hat
		if col == "":
			(mi as MeshInstance3D).material_override = null
			continue
		var base := (mi as MeshInstance3D).get_active_material(0) as StandardMaterial3D
		if base == null:
			continue
		var m := base.duplicate() as StandardMaterial3D
		m.albedo_color = Color(col).lightened(0.35)
		(mi as MeshInstance3D).material_override = m


static func tint_of(item_id: String) -> String:
	return str(GameState.item_info(item_id).get("tint", "")) if item_id != "" else ""


func refresh_tints() -> void:
	apply_tints(model, tint_of(GameState.equipped("hat")), tint_of(GameState.equipped("cape")))
