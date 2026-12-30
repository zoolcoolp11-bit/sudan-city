extends Node3D
# Main scene: builds the whole Sudanese city block in code, wires input, camera, HUD and audio.

const AudioGen = preload("res://scripts/audio_gen.gd")
const PlayerScript = preload("res://scripts/player.gd")
const VehicleScript = preload("res://scripts/vehicle.gd")
const NpcScript = preload("res://scripts/npc.gd")
const TouchControls = preload("res://scripts/touch_controls.gd")
const MinimapScript = preload("res://scripts/minimap.gd")

var mat_cache: Dictionary = {}
var audio_gen
var player
var vehicles: Array = []
var npcs: Array = []
var camera_rig: Node3D
var spring: SpringArm3D
var cam: Camera3D
var controls
var minimap
var cash_label: Label
var speed_label: Label
var hint_label: Label
var active_vehicle = null
var near_vehicle = null
var cash: int = 250
var ambient_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer
var building_rects: Array = []
var road_rects: Array = []
var time_alive: float = 0.0


func _ready() -> void:
	audio_gen = AudioGen.new()
	build_environment()
	build_ground()
	build_roads()
	build_buildings()
	build_palms()
	build_stalls()
	build_audio()
	build_player()
	build_vehicles()
	build_npcs()
	build_camera()
	build_ui()


# ---------------------------------------------------------------- helpers

func mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var key := str(color) + "_" + str(rough)
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.0
	mat_cache[key] = m
	return m


func add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(color, rough)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func add_cyl(parent: Node3D, r_top: float, r_bottom: float, height: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 2
	mi.mesh = cm
	mi.material_override = mat(color)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func add_sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.material_override = mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


# ---------------------------------------------------------------- environment

func build_environment() -> void:
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.32, 0.55, 0.86)
	sm.sky_horizon_color = Color(0.93, 0.84, 0.66)
	sm.ground_bottom_color = Color(0.55, 0.42, 0.27)
	sm.ground_horizon_color = Color(0.93, 0.84, 0.66)
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.9, 0.8, 0.62)
	env.fog_density = 0.0035
	env_node.environment = env
	add_child(env_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.95, 0.85)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


func build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.position = Vector3(0.0, -1.0, 0.0)
	ground.collision_layer = 1
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(160.0, 2.0, 160.0)
	shape.shape = bs
	ground.add_child(shape)
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160.0, 160.0)
	mi.mesh = pm
	mi.material_override = mat(Color(0.83, 0.68, 0.44), 1.0)
	mi.position = Vector3(0.0, 1.0, 0.0)
	ground.add_child(mi)
	add_child(ground)


func build_roads() -> void:
	var road_color := Color(0.42, 0.4, 0.37)
	add_box(self, Vector3(9.0, 0.08, 100.0), Vector3(0.0, 0.02, 0.0), road_color, Vector3.ZERO, 1.0)
	add_box(self, Vector3(100.0, 0.08, 9.0), Vector3(0.0, 0.025, 0.0), road_color, Vector3.ZERO, 1.0)
	road_rects.append(Rect2(-4.5, -50.0, 9.0, 100.0))
	road_rects.append(Rect2(-50.0, -4.5, 100.0, 9.0))
	var dash_color := Color(0.85, 0.8, 0.65)
	for i in range(-44, 45, 8):
		if abs(i) > 8:
			add_box(self, Vector3(0.22, 0.02, 2.2), Vector3(0.0, 0.07, float(i)), dash_color, Vector3.ZERO, 1.0)
			add_box(self, Vector3(2.2, 0.02, 0.22), Vector3(float(i), 0.075, 0.0), dash_color, Vector3.ZERO, 1.0)


func build_buildings() -> void:
	var palette := [
		Color(0.72, 0.52, 0.33),
		Color(0.66, 0.46, 0.28),
		Color(0.78, 0.6, 0.4),
		Color(0.84, 0.77, 0.62),
		Color(0.6, 0.42, 0.27),
	]
	var window_col := Color(0.16, 0.2, 0.24)
	var door_col := Color(0.32, 0.19, 0.1)
	var centers := [18.0, 36.0]
	var sizes := [12.0, 13.5]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for i in 2:
				for j in 2:
					var cx: float = sx * float(centers[i])
					var cz: float = sz * float(centers[j])
					var w: float = float(sizes[i])
					var d: float = float(sizes[j])
					var h: float = 3.8
					if (i + j) % 2 == 0:
						h = 6.2
					var rv: int = int(absf(cx) * 7.0 + absf(cz) * 13.0) % 5
					var c: Color = palette[rv]
					_add_building(cx, cz, w, d, h, c, window_col, door_col)


func _add_building(cx: float, cz: float, w: float, d: float, h: float, color: Color, window_col: Color, door_col: Color) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(cx, 0.0, cz)
	body.collision_layer = 1
	add_child(body)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, d)
	shape.shape = bs
	shape.position = Vector3(0.0, h * 0.5, 0.0)
	body.add_child(shape)
	add_box(body, Vector3(w, h, d), Vector3(0.0, h * 0.5, 0.0), color, Vector3.ZERO, 1.0)
	add_box(body, Vector3(w + 0.3, 0.25, d + 0.3), Vector3(0.0, h + 0.1, 0.0), color.darkened(0.25), Vector3.ZERO, 1.0)
	var fx := -signf(cx)
	var fz := -signf(cz)
	var xpos := fx * (w * 0.5 + 0.03)
	add_box(body, Vector3(0.12, 2.1, 1.1), Vector3(xpos, 1.05, d * 0.5 - 1.6), door_col)
	add_box(body, Vector3(0.12, 1.0, 1.3), Vector3(xpos, 1.6, -d * 0.5 + 2.0), window_col, Vector3.ZERO, 0.4)
	if h > 5.0:
		add_box(body, Vector3(0.12, 1.0, 1.3), Vector3(xpos, 4.4, -d * 0.5 + 2.0), window_col, Vector3.ZERO, 0.4)
		add_box(body, Vector3(0.12, 1.0, 1.3), Vector3(xpos, 4.4, d * 0.5 - 1.6), window_col, Vector3.ZERO, 0.4)
	var zpos := fz * (d * 0.5 + 0.03)
	add_box(body, Vector3(1.3, 1.0, 0.12), Vector3(-w * 0.5 + 2.0, 1.6, zpos), window_col, Vector3.ZERO, 0.4)
	add_box(body, Vector3(1.3, 1.0, 0.12), Vector3(w * 0.5 - 2.0, 1.6, zpos), window_col, Vector3.ZERO, 0.4)
	if h > 5.0:
		add_box(body, Vector3(1.3, 1.0, 0.12), Vector3(-w * 0.5 + 2.0, 4.4, zpos), window_col, Vector3.ZERO, 0.4)
		add_box(body, Vector3(1.3, 1.0, 0.12), Vector3(w * 0.5 - 2.0, 4.4, zpos), window_col, Vector3.ZERO, 0.4)
	building_rects.append(Rect2(cx - w * 0.5, cz - d * 0.5, w, d))


func build_palms() -> void:
	var trunk_col := Color(0.45, 0.32, 0.18)
	var leaf_col := Color(0.2, 0.45, 0.18)
	var spots := [
		Vector2(6.7, 20.0), Vector2(-6.7, 20.0), Vector2(6.7, -20.0), Vector2(-6.7, -20.0),
		Vector2(6.7, 33.0), Vector2(-6.7, 33.0), Vector2(6.7, -33.0), Vector2(-6.7, -33.0),
		Vector2(20.0, 6.7), Vector2(-20.0, 6.7), Vector2(20.0, -6.7), Vector2(-20.0, -6.7),
		Vector2(33.0, 6.7), Vector2(-33.0, 6.7), Vector2(33.0, -6.7), Vector2(-33.0, -6.7),
	]
	for sp in spots:
		var v2: Vector2 = sp
		_add_palm(v2.x, v2.y, trunk_col, leaf_col)


func _add_palm(x: float, z: float, trunk_col: Color, leaf_col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, z)
	add_child(root)
	add_cyl(root, 0.16, 0.24, 4.4, Vector3(0.0, 2.2, 0.0), trunk_col)
	var crown := Node3D.new()
	crown.position = Vector3(0.0, 4.4, 0.0)
	root.add_child(crown)
	for i in 5:
		var ang := float(i) * TAU / 5.0
		var pivot := Node3D.new()
		pivot.rotation.y = ang
		crown.add_child(pivot)
		add_box(pivot, Vector3(0.5, 0.07, 2.8), Vector3(0.0, -0.15, 1.25), leaf_col, Vector3(16.0, 0.0, 0.0))
	add_sphere(root, 0.22, Vector3(0.0, 4.35, 0.0), Color(0.3, 0.22, 0.1))


func build_stalls() -> void:
	var canopy_cols := [Color(0.75, 0.15, 0.12), Color(0.9, 0.55, 0.1), Color(0.15, 0.45, 0.65), Color(0.85, 0.75, 0.2)]
	var wood := Color(0.42, 0.28, 0.15)
	var spots := [Vector2(9.0, 9.0), Vector2(-9.0, 9.0), Vector2(9.0, -9.0), Vector2(-9.0, -9.0)]
	for i in 4:
		var sp: Vector2 = spots[i]
		var cc: Color = canopy_cols[i]
		_add_stall(sp.x, sp.y, cc, wood)


func _add_stall(x: float, z: float, canopy_col: Color, wood: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(x, 0.0, z)
	add_child(root)
	for px in [-1.5, 1.5]:
		for pz in [-1.0, 1.0]:
			add_box(root, Vector3(0.12, 2.4, 0.12), Vector3(float(px), 1.2, float(pz)), wood)
	add_box(root, Vector3(3.5, 0.12, 2.5), Vector3(0.0, 2.45, 0.0), canopy_col)
	add_box(root, Vector3(2.8, 0.14, 1.4), Vector3(0.0, 0.9, 0.0), wood.lightened(0.15))
	add_box(root, Vector3(0.5, 0.3, 0.5), Vector3(-0.9, 1.12, 0.0), Color(0.85, 0.2, 0.15))
	add_box(root, Vector3(0.5, 0.3, 0.5), Vector3(-0.25, 1.12, 0.1), Color(0.9, 0.55, 0.12))
	add_box(root, Vector3(0.5, 0.3, 0.5), Vector3(0.45, 1.12, -0.05), Color(0.35, 0.6, 0.2))
	add_box(root, Vector3(0.5, 0.3, 0.5), Vector3(1.05, 1.12, 0.1), Color(0.7, 0.2, 0.45))


func build_audio() -> void:
	ambient_player = AudioStreamPlayer.new()
	ambient_player.stream = audio_gen.ambient_wind()
	ambient_player.volume_db = -17.0
	ambient_player.autoplay = true
	add_child(ambient_player)
	footstep_player = AudioStreamPlayer.new()
	footstep_player.stream = audio_gen.footstep()
	footstep_player.volume_db = -12.0
	add_child(footstep_player)


func _add_person_model(parent: Node3D, color: Color) -> void:
	var skin := Color(0.45, 0.3, 0.2)
	add_box(parent, Vector3(0.42, 0.85, 0.3), Vector3(0.0, 0.43, 0.0), Color(0.2, 0.22, 0.28))
	add_capsule(parent, 0.3, 1.1, Vector3(0.0, 1.1, 0.0), color)
	add_sphere(parent, 0.21, Vector3(0.0, 1.82, 0.0), skin)
	add_box(parent, Vector3(0.14, 0.8, 0.14), Vector3(-0.42, 1.25, 0.0), color)
	add_box(parent, Vector3(0.14, 0.8, 0.14), Vector3(0.42, 1.25, 0.0), color)


func build_player() -> void:
	player = CharacterBody3D.new()
	player.set_script(PlayerScript)
	player.collision_layer = 2
	player.collision_mask = 1
	player.position = Vector3(-2.0, 0.2, 14.0)
	player.footstep_player = footstep_player
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0.0, 0.9, 0.0)
	player.add_child(col)
	var model := Node3D.new()
	model.name = "Model"
	player.add_child(model)
	_add_person_model(model, Color(0.2, 0.45, 0.8))
	add_child(player)


func _setup_vehicle_extras(v) -> void:
	var label := Label3D.new()
	label.text = "ENTER"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 64
	label.pixel_size = 0.006
	label.outline_size = 16
	label.modulate = Color(1.0, 0.9, 0.3)
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	label.position = Vector3(0.0, 2.6, 0.0)
	label.no_depth_test = true
	label.visible = false
	v.add_child(label)
	v.prompt_label = label
	var ep := AudioStreamPlayer.new()
	ep.stream = audio_gen.engine_loop()
	ep.volume_db = -28.0
	ep.autoplay = true
	v.add_child(ep)
	v.engine_player = ep


func build_vehicles() -> void:
	# --- old yellow taxi ---
	var taxi = CharacterBody3D.new()
	taxi.set_script(VehicleScript)
	taxi.collision_layer = 4
	taxi.collision_mask = 1
	taxi.position = Vector3(2.6, 0.05, 8.0)
	taxi.vehicle_title = "Taxi"
	taxi.max_speed = 15.0
	var tcol := CollisionShape3D.new()
	var tbs := BoxShape3D.new()
	tbs.size = Vector3(2.0, 1.5, 4.3)
	tcol.shape = tbs
	tcol.position = Vector3(0.0, 0.75, 0.0)
	taxi.add_child(tcol)
	add_child(taxi)
	_build_taxi_model(taxi)
	_setup_vehicle_extras(taxi)
	vehicles.append(taxi)

	# --- rickshaw (raksha) ---
	var raksha = CharacterBody3D.new()
	raksha.set_script(VehicleScript)
	raksha.collision_layer = 4
	raksha.collision_mask = 1
	raksha.position = Vector3(-2.6, 0.05, -4.0)
	raksha.rotation.y = PI
	raksha.vehicle_title = "Rickshaw"
	raksha.max_speed = 11.0
	raksha.accel = 8.5
	raksha.turn_rate = 2.4
	raksha.brake_power = 14.0
	var rcol := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(1.5, 1.7, 2.6)
	rcol.shape = rbs
	rcol.position = Vector3(0.0, 0.85, 0.0)
	raksha.add_child(rcol)
	add_child(raksha)
	_build_raksha_model(raksha)
	_setup_vehicle_extras(raksha)
	vehicles.append(raksha)


func _build_taxi_model(root: Node3D) -> void:
	var yellow := Color(0.95, 0.78, 0.1)
	var dark := Color(0.07, 0.07, 0.08)
	var glass := Color(0.14, 0.2, 0.26)
	add_box(root, Vector3(1.9, 0.7, 4.2), Vector3(0.0, 0.72, 0.0), yellow, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.62, 0.62, 1.9), Vector3(0.0, 1.36, 0.1), yellow, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.66, 0.4, 1.5), Vector3(0.0, 1.4, 0.1), glass, Vector3.ZERO, 0.2)
	add_box(root, Vector3(1.4, 0.4, 0.08), Vector3(0.0, 1.4, -0.88), glass, Vector3.ZERO, 0.2)
	add_box(root, Vector3(1.4, 0.4, 0.08), Vector3(0.0, 1.4, 1.08), glass, Vector3.ZERO, 0.2)
	add_box(root, Vector3(1.94, 0.22, 0.18), Vector3(0.0, 0.42, -2.16), dark, Vector3.ZERO, 0.6)
	add_box(root, Vector3(1.94, 0.22, 0.18), Vector3(0.0, 0.42, 2.16), dark, Vector3.ZERO, 0.6)
	add_box(root, Vector3(0.7, 0.2, 0.3), Vector3(0.0, 1.78, 0.1), Color(0.98, 0.97, 0.9), Vector3.ZERO, 0.4)
	add_box(root, Vector3(0.32, 0.16, 0.06), Vector3(-0.62, 0.8, -2.12), Color(1.0, 0.95, 0.7), Vector3.ZERO, 0.3)
	add_box(root, Vector3(0.32, 0.16, 0.06), Vector3(0.62, 0.8, -2.12), Color(1.0, 0.95, 0.7), Vector3.ZERO, 0.3)
	add_box(root, Vector3(0.32, 0.14, 0.06), Vector3(-0.62, 0.8, 2.12), Color(0.8, 0.1, 0.08), Vector3.ZERO, 0.3)
	add_box(root, Vector3(0.32, 0.14, 0.06), Vector3(0.62, 0.8, 2.12), Color(0.8, 0.1, 0.08), Vector3.ZERO, 0.3)
	for wx in [-0.95, 0.95]:
		for wz in [-1.35, 1.35]:
			add_cyl(root, 0.38, 0.38, 0.28, Vector3(float(wx), 0.38, float(wz)), dark, Vector3(0.0, 0.0, 90.0))


func _build_raksha_model(root: Node3D) -> void:
	var blue := Color(0.1, 0.35, 0.7)
	var red := Color(0.75, 0.15, 0.12)
	var dark := Color(0.07, 0.07, 0.08)
	var glass := Color(0.14, 0.2, 0.26)
	add_box(root, Vector3(1.4, 0.25, 2.2), Vector3(0.0, 0.55, 0.0), blue, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.35, 1.0, 1.2), Vector3(0.0, 1.15, 0.4), red, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.5, 0.1, 2.4), Vector3(0.0, 1.85, 0.0), blue, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.3, 0.8, 0.12), Vector3(0.0, 1.1, -0.75), blue, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.1, 0.38, 0.06), Vector3(0.0, 1.5, -0.82), glass, Vector3.ZERO, 0.2)
	add_box(root, Vector3(0.12, 0.95, 0.12), Vector3(0.0, 1.0, -0.9), dark, Vector3.ZERO, 0.5)
	add_box(root, Vector3(0.7, 0.08, 0.08), Vector3(0.0, 1.38, -0.9), dark, Vector3.ZERO, 0.5)
	add_box(root, Vector3(1.0, 0.5, 0.6), Vector3(0.0, 0.85, 0.2), Color(0.2, 0.2, 0.22), Vector3.ZERO, 0.7)
	add_box(root, Vector3(0.22, 0.16, 0.08), Vector3(0.0, 1.0, -1.18), Color(1.0, 0.95, 0.7), Vector3.ZERO, 0.3)
	add_cyl(root, 0.33, 0.33, 0.16, Vector3(0.0, 0.33, -1.15), dark, Vector3(0.0, 0.0, 90.0))
	add_cyl(root, 0.33, 0.33, 0.2, Vector3(-0.72, 0.33, 0.75), dark, Vector3(0.0, 0.0, 90.0))
	add_cyl(root, 0.33, 0.33, 0.2, Vector3(0.72, 0.33, 0.75), dark, Vector3(0.0, 0.0, 90.0))


func build_npcs() -> void:
	var clothes := [
		Color(0.92, 0.92, 0.88),
		Color(0.85, 0.82, 0.6),
		Color(0.25, 0.45, 0.7),
		Color(0.75, 0.3, 0.25),
		Color(0.3, 0.55, 0.4),
		Color(0.55, 0.35, 0.65),
	]
	var lines := [
		[Vector3(7.0, 0.0, -42.0), Vector3(7.0, 0.0, 42.0)],
		[Vector3(-7.0, 0.0, -42.0), Vector3(-7.0, 0.0, 42.0)],
		[Vector3(-42.0, 0.0, 7.0), Vector3(42.0, 0.0, 7.0)],
		[Vector3(-42.0, 0.0, -7.0), Vector3(42.0, 0.0, -7.0)],
	]
	var count := 6
	for i in count:
		var line: Array = lines[i % lines.size()]
		var a: Vector3 = line[0]
		var b: Vector3 = line[1]
		var t := 0.5 - 0.31 * float(i)
		var start := a.lerp(b, clampf(t, 0.08, 0.92))
		var npc = Node3D.new()
		npc.set_script(NpcScript)
		add_child(npc)
		npc.position = start
		npc.waypoints = line
		npc.direction = 1 if i % 2 == 0 else -1
		npc.wp_index = 1 if i % 2 == 0 else 0
		npc.speed = 1.15 + 0.12 * float(i % 3)
		var c: Color = clothes[i % clothes.size()]
		_add_person_model(npc, c)
		npcs.append(npc)
	# two stall keepers standing by the souq
	var keeper_spots := [Vector2(9.0, 8.0), Vector2(-9.0, 8.0)]
	for i in keeper_spots.size():
		var sp: Vector2 = keeper_spots[i]
		var npc = Node3D.new()
		npc.set_script(NpcScript)
		add_child(npc)
		npc.position = Vector3(sp.x, 0.0, sp.y)
		npc.waypoints = []
		npc.rotation.y = PI
		var c2: Color = clothes[(i + 2) % clothes.size()]
		_add_person_model(npc, c2)
		npcs.append(npc)


func build_camera() -> void:
	camera_rig = Node3D.new()
	camera_rig.position = Vector3(-2.0, 2.0, 16.0)
	add_child(camera_rig)
	spring = SpringArm3D.new()
	spring.spring_length = 5.6
	spring.margin = 0.3
	spring.rotation_degrees = Vector3(-17.0, 0.0, 0.0)
	spring.collision_mask = 1
	camera_rig.add_child(spring)
	cam = Camera3D.new()
	cam.fov = 65.0
	cam.near = 0.1
	cam.far = 220.0
	spring.add_child(cam)
	cam.current = true


func build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	cash_label = Label.new()
	cash_label.text = "Cash: 250 SDG"
	cash_label.position = Vector2(26.0, 16.0)
	cash_label.add_theme_font_size_override("font_size", 30)
	cash_label.add_theme_color_override("font_color", Color(1, 1, 1))
	cash_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	cash_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(cash_label)

	hint_label = Label.new()
	hint_label.text = ""
	hint_label.position = Vector2(26.0, 62.0)
	hint_label.add_theme_font_size_override("font_size", 22)
	hint_label.add_theme_color_override("font_color", Color(1, 1, 1))
	hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	hint_label.add_theme_constant_override("outline_size", 7)
	layer.add_child(hint_label)

	speed_label = Label.new()
	speed_label.text = ""
	speed_label.add_theme_font_size_override("font_size", 30)
	speed_label.add_theme_color_override("font_color", Color(1, 0.95, 0.7))
	speed_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	speed_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(speed_label)

	minimap = Control.new()
	minimap.set_script(MinimapScript)
	minimap.size = Vector2(200.0, 200.0)
	layer.add_child(minimap)
	minimap.half = 50.0
	minimap.roads = road_rects
	minimap.buildings = building_rects

	var controls_layer := CanvasLayer.new()
	controls_layer.layer = 2
	add_child(controls_layer)
	controls = Control.new()
	controls.set_script(TouchControls)
	controls_layer.add_child(controls)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	time_alive += delta
	var screen := get_viewport().get_visible_rect().size
	minimap.position = Vector2(screen.x - 216.0, 16.0)
	speed_label.position = Vector2(screen.x * 0.5 - 110.0, screen.y - 82.0)

	if controls.action_pressed:
		controls.action_pressed = false
		_toggle_vehicle()

	if active_vehicle == null:
		near_vehicle = _find_near_vehicle()
		controls.show_action = near_vehicle != null
		controls.action_label = "ENTER"
		for v in vehicles:
			if v.prompt_label != null:
				v.prompt_label.visible = (v == near_vehicle)
		controls.set_mode("walk")
		player.input_move = controls.move
		player.input_run = controls.run_pressed
	else:
		near_vehicle = null
		controls.show_action = true
		controls.action_label = "EXIT"
		for v in vehicles:
			if v.prompt_label != null:
				v.prompt_label.visible = false
		controls.set_mode("drive")
		active_vehicle.input_steer = controls.steer
		active_vehicle.input_gas = controls.gas_pressed
		active_vehicle.input_brake = controls.brake_pressed

	_update_camera(delta)

	cash_label.text = "Cash: %d SDG" % cash
	if active_vehicle != null:
		var kmh := int(round(absf(active_vehicle.speed) * 3.6))
		speed_label.text = "%d km/h  -  %s" % [kmh, active_vehicle.vehicle_title]
		speed_label.position = Vector2(screen.x * 0.5 - 190.0, screen.y - 82.0)
		hint_label.text = "LEFT / RIGHT to steer, GAS to go, BRAKE to stop"
	elif time_alive < 8.0:
		speed_label.text = ""
		hint_label.text = "Left side: walk  -  RUN: run  -  walk up to a car and tap ENTER"
	else:
		speed_label.text = ""
		hint_label.text = ""

	if active_vehicle == null:
		minimap.player_pos = player.global_position
		minimap.player_yaw = player.rotation.y
	else:
		minimap.player_pos = active_vehicle.global_position
		minimap.player_yaw = active_vehicle.rotation.y
	var blips: Array = []
	for v in vehicles:
		if v != active_vehicle:
			blips.append({"pos": v.global_position, "color": Color(1.0, 0.85, 0.2)})
	minimap.blips = blips
	minimap.queue_redraw()


func _find_near_vehicle():
	var best = null
	var best_d := 4.2
	for v in vehicles:
		var d: float = v.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = v
	return best


func _toggle_vehicle() -> void:
	if active_vehicle == null:
		if near_vehicle == null:
			return
		active_vehicle = near_vehicle
		near_vehicle = null
		active_vehicle.occupied = true
		player.input_move = Vector2.ZERO
		player.input_run = false
		player.velocity = Vector3.ZERO
		player.visible = false
		player.set_physics_process(false)
	else:
		var v = active_vehicle
		v.occupied = false
		v.input_gas = false
		v.input_brake = false
		v.input_steer = 0.0
		v.speed = 0.0
		var side: Vector3 = v.global_transform.basis.x * -2.4
		var pos: Vector3 = v.global_position + side
		pos.y = maxf(pos.y, 0.0) + 0.3
		player.global_position = pos
		player.rotation.y = v.rotation.y
		player.velocity = Vector3.ZERO
		player.visible = true
		player.set_physics_process(true)
		active_vehicle = null
		controls.set_mode("walk")


func _update_camera(delta: float) -> void:
	var focus = active_vehicle if active_vehicle != null else player
	var height := 2.3 if active_vehicle != null else 1.7
	var target: Vector3 = focus.global_position + Vector3(0.0, height, 0.0)
	var k := 1.0 - exp(-9.0 * delta)
	camera_rig.global_position = camera_rig.global_position.lerp(target, k)
	var yaw_k := 1.0 - exp(-5.0 * delta)
	camera_rig.rotation.y = lerp_angle(camera_rig.rotation.y, focus.rotation.y, yaw_k)
	var want_len := 9.0 if active_vehicle != null else 5.6
	var want_pitch := -10.0 if active_vehicle != null else -17.0
	var s_k := 1.0 - exp(-3.0 * delta)
	spring.spring_length = lerpf(spring.spring_length, want_len, s_k)
	spring.rotation_degrees.x = lerpf(spring.rotation_degrees.x, want_pitch, s_k)
