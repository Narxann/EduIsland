class_name FPArms
extends Node3D
## 1st person gar: Mage.glb-iin HOYOR DAHI instance-aas zovhon ArmLeft/ArmRight mesh-iig haruulna.
## -> hantsui, ongo yag 3rd person durtei ijil. Arisnii ongo -> beelii (glove.gdshader).
## Bone-oor gariig urd ni chiglvvlne (animation-gvi, energiin hemnelt), hodolgoond bag zereg dolgilno.

const MAGE := "res://assets/characters/kaykit_adventurers/Mage.glb"
var char_id := "Mage"      # songoson dvr (UI v2): ijil yas, oor hantsui

var model: Node3D
var sk: Skeleton3D
var hand_slot: Node3D       # baruun gariin handslot (barisan yum end)
var _t := 0.0
var _reach := 0.0           # 0..1: yum avah/darah uyd gar urgashaa
var _base := {}             # bone -> rest rotation


func _ready() -> void:
	model = load(CharStyle.glb_path(char_id)).instantiate()
	var body := CharStyle.body_prefix(char_id)
	add_child(model)
	model.rotation_degrees.y = 180.0
	var glove := ShaderMaterial.new()
	glove.shader = load("res://assets/effects/glove.gdshader")
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var keep: bool = mi.name in [body + "ArmLeft", body + "ArmRight"]
		mi.visible = keep
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0   # bone-oor hodolgoson skinned mesh culling-d ustahgui baih
		if keep:
			var tex_m := CharStyle.arm_texture(char_id)
			var m := mi.get_active_material(0) as StandardMaterial3D
			var g := glove.duplicate() as ShaderMaterial
			if tex_m:
				g.set_shader_parameter("tex", tex_m)
			elif m:
				g.set_shader_parameter("tex", m.albedo_texture)
			mi.material_override = g
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap:
		ap.stop()
	sk = model.find_child("Skeleton3D", true, false) as Skeleton3D
	var ba := BoneAttachment3D.new()
	ba.bone_name = "handslot.r"
	sk.add_child(ba)
	hand_slot = ba
	# murnii dund hesgiig kameriin dood, bag zereg ard bairluulna
	var l := sk.get_bone_global_rest(sk.find_bone("upperarm.l")).origin
	var r := sk.get_bone_global_rest(sk.find_bone("upperarm.r")).origin
	var mid := (l + r) / 2.0
	model.position = Vector3(mid.x, -mid.y - 0.17, mid.z - 0.12)
	_pose(0.0)


## Gariig urd ni chiglvvleh: upperarm-iig mor -> tohoi chiglel target ruu ergvvlne
func _pose(reach: float) -> void:
	for side in ["l", "r"]:
		var sgn := 1.0 if side == "l" else -1.0
		var ua := sk.find_bone("upperarm." + side)
		var la := sk.find_bone("lowerarm." + side)
		var g_ua := sk.get_bone_global_rest(ua)
		var g_la := sk.get_bone_global_rest(la)
		var cur := (g_la.origin - g_ua.origin).normalized()
		var tgt := Vector3(sgn * (0.22 - reach * 0.12), -0.30 + reach * 0.15, 1.0).normalized()
		var q := Quaternion(cur, tgt)
		var parent := sk.get_bone_parent(ua)
		var pg := sk.get_bone_global_rest(parent).basis if parent >= 0 else Basis()
		var new_global := Basis(q) * g_ua.basis
		sk.set_bone_pose_rotation(ua, (pg.inverse() * new_global).get_rotation_quaternion())
		# tohoinoos doosh (lowerarm) deesh, dotogshoo nugalna -> beelii kamert haragdana
		var hd := sk.find_bone("hand." + side)
		if hd < 0:
			continue
		var g_hd := sk.get_bone_global_rest(hd)
		var cur2: Vector3 = (Basis(q) * (g_hd.origin - g_la.origin)).normalized()
		var tgt2 := Vector3(-sgn * (0.10 + reach * 0.1), 0.10 + reach * 0.15, 1.0).normalized()
		var q2 := Quaternion(cur2, tgt2)
		var la_global := new_global * (g_ua.basis.inverse() * g_la.basis)
		var la_new := Basis(q2) * la_global
		sk.set_bone_pose_rotation(la, (new_global.inverse() * la_new).get_rotation_quaternion())


## Yum avah, tovch darah uyd gar urgashaa sungagdaad butsna
func reach() -> void:
	var tw := create_tween()
	tw.tween_property(self, "_reach", 1.0, 0.15)
	tw.tween_property(self, "_reach", 0.0, 0.3)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var p := get_parent().get_parent().get_parent().get_parent() as CharacterBody3D   # Camera/Spring/Pivot/Player
	var moving := p != null and Vector2(p.velocity.x, p.velocity.z).length() > 0.5
	var bob := sin(_t * 9.0) * 0.012 if moving else sin(_t * 1.5) * 0.004
	position.y = bob
	_pose(_reach)
