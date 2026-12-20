class_name IsoMap
extends SubViewportContainer
## Delhiin 3D isometric gazryn zurag: togtmol ontsog (ergehgvi), chirj hodolgono, zoom.
## Togloomyn World3D-g huvaaltsana (dahin achaalahgvi). Zovhon map-d haragdah chimeglel (tvgjeetei aral,
## portal, manan) VISUAL LAYER 20 deer -> togloomyn kamer harahgvi (cull_mask-aas 20-iig hasna).

const MAP_LAYER := 20
const CLOUD_LAYER := 19      # vvl-uud: togloomd haragdana, map-d harahgvi
const YAW := 45.0
const PITCH := -35.264        # jinhene isometric
const ZOOM_MIN := 60.0
const ZOOM_MAX := 260.0

var vp: SubViewport
var cam: Camera3D
var target := Vector3(-25, 0, -60)
var zoom := 175.0
var decor: Node3D
var _drag := false

signal view_changed


func _init(world: World3D, render_size := Vector2i(1280, 720)) -> void:
	stretch = true
	vp = SubViewport.new()
	vp.world_3d = world
	vp.size = render_size
	# utsan deer (Android GLES3) MSAA-tai SubViewport gvniig (depth) aldaj, arlyn doodh heseg
	# deed talyg darj haragddag bsan -> utsan deer MSAA-gvi
	vp.msaa_3d = Viewport.MSAA_DISABLED if Graphics.is_mobile() else Viewport.MSAA_2X
	add_child(vp)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 1200.0
	cam.cull_mask = 0xFFFFF & ~(1 << (CLOUD_LAYER - 1))   # vvl-iig harahgvi, map chimeglel (20) haragdana
	# map-iin oor fon: gvn navy (nuutslag), togloomyn tengert noloohgvi
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#14303a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fb3b8")
	env.ambient_light_energy = 0.3
	cam.environment = env
	vp.add_child(cam)
	_update_cam()


func _update_cam() -> void:
	cam.size = zoom
	var dir := Vector3(0, 0, 1).rotated(Vector3.RIGHT, deg_to_rad(PITCH)).rotated(Vector3.UP, deg_to_rad(YAW))
	cam.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(PITCH), deg_to_rad(YAW), 0)), target + dir * 400.0)
	view_changed.emit()


## Delgetsiin tseg -> delhiin bairlal (markeriig zurahad)
func project(p: Vector3) -> Vector2:
	var sp := cam.unproject_position(p)
	return sp * (size / Vector2(vp.size)) if size.x > 0 else sp


func zoom_by(f: float) -> void:
	zoom = clampf(zoom * f, ZOOM_MIN, ZOOM_MAX)
	_update_cam()


func pan_pixels(d: Vector2) -> void:
	# ortho: 1 pixel = zoom / delgetsiin ondor metr
	var m := zoom / float(vp.size.y)
	var right := cam.transform.basis.x
	var fwd := Vector3(-cam.transform.basis.z.x, 0, -cam.transform.basis.z.z).normalized()
	target -= right * d.x * m
	target += fwd * d.y * m / sin(deg_to_rad(-PITCH))
	_update_cam()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_drag = ev.pressed
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			zoom_by(0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			zoom_by(1.1)
	elif ev is InputEventMouseMotion and _drag:
		pan_pixels(ev.relative)
	elif ev is InputEventScreenDrag:
		pan_pixels(ev.relative)
	elif ev is InputEventMagnifyGesture:
		zoom_by(1.0 / ev.factor)


## Map-d zovhon haragdah nuutslag chimeglel (B-iin hex tile-aar)
func add_decor(root3d: Node3D) -> void:
	# togloomyn gerel/ambient-iig hadgalaad zovhon fon-iig nuutslag navy bolgono
	var we := root3d.find_children("*", "WorldEnvironment", true, false)
	if we.size() > 0 and (we[0] as WorldEnvironment).environment:
		var e := (we[0] as WorldEnvironment).environment.duplicate() as Environment
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("#22495a")
		e.fog_enabled = false
		e.volumetric_fog_enabled = false
		e.background_energy_multiplier = 1.0
		e.glow_enabled = false
		# ongo zasvar (LUT) navy fon-iig tsenher bolgoj bsan -> oorsdiin zoolon zasvar
		e.adjustment_color_correction = null
		e.adjustment_enabled = true
		e.adjustment_saturation = 0.72
		e.adjustment_brightness = 0.96
		cam.environment = e
	# vvl-iig 19-r layer ruu shiljvvlne (togloomyn kamer 1..20 bvgdiig harna -> oorchlolt bish)
	var clouds := root3d.find_child("Clouds", true, false)
	if clouds:
		for g in clouds.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).layers = 1 << (CLOUD_LAYER - 1)
	decor = Node3D.new()
	decor.name = "MapOnlyDecor"
	root3d.add_child(decor)
	var mystery := [
		["magic", Vector3(-150, -4, 10), Color("#5d4f86")],
		["adventure", Vector3(85, -8, 60), Color("#3d6f6a")],
	]
	for m in mystery:
		_island(m[1], m[2])
	# portal (nuutslag) - hoyor aral-iin dund
	var portal := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 6.0
	tor.outer_radius = 7.2
	portal.mesh = tor
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.albedo_color = Color("#b9a6ff")
	portal.material_override = pm
	portal.rotation_degrees = Vector3(90, 0, 0)
	portal.position = Vector3(-125, 14, -140)
	portal.layers = 1 << (MAP_LAYER - 1)
	decor.add_child(portal)
	var core := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 6.0
	disc.bottom_radius = 6.0
	disc.height = 0.2
	core.mesh = disc
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.albedo_color = Color(0.45, 0.35, 0.85, 0.55)
	core.material_override = cm
	core.rotation_degrees = Vector3(90, 0, 0)
	core.position = portal.position
	core.layers = portal.layers
	decor.add_child(core)


func _island(pos: Vector3, tint: Color) -> void:
	var base := load("res://assets/islands/kaykit_hexagon_tiles/base/hex_grass.gltf") as PackedScene
	var bottom := load("res://assets/islands/kaykit_hexagon_tiles/base/hex_grass_bottom.gltf") as PackedScene
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 1.0
	var fog := StandardMaterial3D.new()
	fog.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fog.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fog.albedo_color = Color(0.55, 0.47, 0.78, 0.28)
	var k := 7.0
	var offs := [Vector2.ZERO]
	for i in 6:
		offs.append(Vector2.from_angle(i * PI / 3 + PI / 6) * 1.732)
	for o in offs:
		for sc in [base, bottom]:
			if sc == null:
				continue
			var t: Node3D = sc.instantiate()
			t.scale = Vector3.ONE * k
			t.position = pos + Vector3(o.x, 0, o.y) * k + (Vector3(0, -k * 0.2, 0) if sc == bottom else Vector3.ZERO)
			decor.add_child(t)
			for mi in t.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = mat
				(mi as MeshInstance3D).layers = 1 << (MAP_LAYER - 1)
	# manan (nuuts): hagas tunglag dugui bomboluud
	for i in 7:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 9.0
		sm.height = 10.0
		s.mesh = sm
		s.material_override = fog
		s.position = pos + Vector3(cos(i * 0.9) * 14, 6 + (i % 3) * 2, sin(i * 0.9) * 14)
		s.layers = 1 << (MAP_LAYER - 1)
		decor.add_child(s)
