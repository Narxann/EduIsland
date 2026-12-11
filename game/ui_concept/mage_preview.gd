class_name MagePreview
extends SubViewportContainer
## Profile/Shop-iin Mage 3D preview: oor SubViewport, udaan ergene. Malgai/nomrogiin ongiig solij harna.

var vp: SubViewport
var mage: Node3D
var _t := 0.0


func _init(hat_col := Color("#9b6bff"), cape_col := Color("#5b7cfa")) -> void:
	stretch = true
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.9, 1.0)
	env.environment.ambient_light_energy = 0.7
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	# tavtsan (dugui ovs)
	var ped := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.9
	cy.bottom_radius = 1.0
	cy.height = 0.2
	ped.mesh = cy
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color("#bdf0b0")
	ped.material_override = pm
	ped.position.y = -0.1
	vp.add_child(ped)
	mage = load("res://assets/characters/kaykit_adventurers/Mage.glb").instantiate()
	vp.add_child(mage)
	for n in ["Spellbook", "Spellbook_open", "2H_Staff"]:
		var m := mage.find_child(n, true, false)
		if m:
			m.visible = false
	set_colors(hat_col, cape_col)
	var ap := mage.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap and ap.has_animation("Idle"):
		ap.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		ap.play("Idle")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.3, 7.4)
	cam.rotation_degrees.x = -13
	cam.fov = 32
	vp.add_child(cam)


## Malgai, nomrogiin ongo (texture-tai vrjij tint hiine)
func set_colors(hat: Color, cape: Color) -> void:
	for pair in [["Mage_Hat", hat], ["Mage_Cape", cape]]:
		var mi := mage.find_child(pair[0], true, false) as MeshInstance3D
		if mi == null:
			continue
		var m := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		m.albedo_color = (pair[1] as Color).lightened(0.25)
		mi.material_override = m


func _process(delta: float) -> void:
	_t += delta
	mage.rotation.y = sin(_t * 0.6) * 0.5
