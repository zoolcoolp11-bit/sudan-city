extends Node
# Second Khartoum pass: water shader on the Nile, the big mosque with minaret,
# Arabic shop signs (سوق، شاي، فول، بنك، صيدلية، مسجد), more detailed parked
# vehicles (old sedan, bus, land cruiser), and locals in jalabiya and tobe.
# Plain boxes, cylinders and one cheap shader; built once after the main scene.

var mat_cache: Dictionary = {}
var sign_font = null
var root: Node3D = null
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	call_deferred("_build_extra")


func _build_extra() -> void:
	var scene = get_tree().current_scene
	if scene == null or not (scene is Node3D):
		return
	root = scene
	rng.seed = 20261230
	_build_water_shader()
	_build_mosque()
	_build_shop_signs()
	_build_parked_vehicles()
	_build_locals()


# ---------------------------------------------------------------- helpers

func _mat(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var key := str(color) + "_" + str(rough)
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.0
	mat_cache[key] = m
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO, rough: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mat(color, rough)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, r_top: float, r_bottom: float, h: float, pos: Vector3, color: Color, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = h
	cm.radial_segments = 14
	cm.rings = 2
	mi.mesh = cm
	mi.material_override = _mat(color)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 16
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _block(cx: float, cz: float, w: float, d: float, h: float, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(cx, 0.0, cz)
	body.collision_layer = 1
	root.add_child(body)
	var shape := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, d)
	shape.shape = bs
	shape.position = Vector3(0.0, h * 0.5, 0.0)
	body.add_child(shape)
	_box(body, Vector3(w, h, d), Vector3(0.0, h * 0.5, 0.0), color, Vector3.ZERO, 1.0)


func _get_sign_font():
	if sign_font == null and ResourceLoader.exists("res://fonts/DroidKufi-Arabic.ttf"):
		var f = load("res://fonts/DroidKufi-Arabic.ttf")
		if f != null:
			sign_font = f
	return sign_font


func _sign(pos: Vector3, text: String, font_size: int, rot_y: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = font_size
	l.pixel_size = 0.011
	l.modulate = Color(1.0, 0.94, 0.78)
	l.outline_size = 12
	l.outline_modulate = Color(0.1, 0.07, 0.04, 1.0)
	var f = _get_sign_font()
	if f != null:
		l.font = f
	l.position = pos
	l.rotation.y = rot_y
	root.add_child(l)
	return l


# ---------------------------------------------------------------- water shader

func _build_water_shader() -> void:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded;\nuniform vec4 col_a : source_color = vec4(0.09, 0.33, 0.43, 1.0);\nuniform vec4 col_b : source_color = vec4(0.22, 0.5, 0.58, 1.0);\nvoid fragment() {\n\tvec2 p = UV * vec2(26.0, 160.0);\n\tfloat w = sin(p.x * 0.6 + TIME * 1.1) * 0.5 + sin(p.y * 0.5 - TIME * 0.6) * 0.3 + sin((p.x + p.y) * 0.9 + TIME * 0.4) * 0.2;\n\tALBEDO = mix(col_a.rgb, col_b.rgb, clamp(0.5 + 0.5 * w, 0.0, 1.0));\n\tROUGHNESS = 0.2;\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(26.0, 160.0)
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(67.0, 0.035, 0.0)
	root.add_child(mi)


# ---------------------------------------------------------------- mosque

func _build_mosque() -> void:
	var sand := Color(0.88, 0.82, 0.68)
	var white := Color(0.92, 0.9, 0.84)
	var green := Color(0.16, 0.36, 0.28)
	# prayer hall
	_block(-3.0, 62.0, 11.0, 14.0, 6.0, sand)
	_box(root, Vector3(11.4, 0.3, 14.4), Vector3(-3.0, 6.1, 62.0), white, Vector3.ZERO, 0.8)
	# dome (flattened sphere on a drum)
	_cyl(root, 3.4, 3.4, 1.2, Vector3(-3.0, 6.85, 62.0), white)
	var dome := _sphere(root, 3.6, Vector3(-3.0, 7.4, 62.0), green)
	dome.scale = Vector3(1.0, 0.72, 1.0)
	_cyl(root, 0.08, 0.16, 1.6, Vector3(-3.0, 10.6, 62.0), Color(0.85, 0.75, 0.4))
	# arched doorway (dark panel) and the sign مسجد above it
	_box(root, Vector3(3.0, 3.4, 0.2), Vector3(-3.0, 1.7, 54.95), Color(0.14, 0.2, 0.16), Vector3.ZERO, 0.6)
	_box(root, Vector3(5.0, 1.3, 0.25), Vector3(-3.0, 5.2, 54.9), green, Vector3.ZERO, 0.6)
	_sign(Vector3(-3.0, 5.2, 54.7), "مسجد", 96, PI)
	# minaret at the front corner
	var mx := -9.6
	var mz := 56.0
	_cyl(root, 1.5, 1.7, 3.0, Vector3(mx, 1.5, mz), sand)
	_cyl(root, 1.0, 1.2, 16.0, Vector3(mx, 11.0, mz), sand)
	_cyl(root, 1.7, 1.7, 0.35, Vector3(mx, 19.2, mz), white)
	_cyl(root, 0.9, 1.0, 2.4, Vector3(mx, 20.6, mz), sand)
	_cyl(root, 0.05, 1.0, 2.6, Vector3(mx, 23.0, mz), green)
	# courtyard wall with gate posts on the street side
	_block(-3.0, 54.6, 7.0, 0.4, 2.0, sand)
	_block(-9.4, 54.6, 0.5, 0.5, 3.6, white)
	# a couple of palms in the yard
	_palm(-8.5, 68.5)
	_palm(2.5, 68.5)


func _palm(x: float, z: float) -> void:
	var trunk := Color(0.45, 0.32, 0.18)
	var leaf := Color(0.2, 0.45, 0.18)
	var pr := Node3D.new()
	pr.position = Vector3(x, 0.0, z)
	root.add_child(pr)
	_cyl(pr, 0.16, 0.24, 4.4, Vector3(0.0, 2.2, 0.0), trunk)
	var crown := Node3D.new()
	crown.position = Vector3(0.0, 4.4, 0.0)
	pr.add_child(crown)
	for i in 5:
		var pivot := Node3D.new()
		pivot.rotation.y = float(i) * TAU / 5.0
		crown.add_child(pivot)
		_box(pivot, Vector3(0.5, 0.07, 2.8), Vector3(0.0, -0.15, 1.25), leaf, Vector3(16.0, 0.0, 0.0))


# ---------------------------------------------------------------- shop signs

func _build_shop_signs() -> void:
	var board := Color(0.12, 0.3, 0.24)
	var spots := [
		[Vector3(9.0, 3.3, 9.0), "شاي"],
		[Vector3(-9.0, 3.3, 9.0), "فول"],
		[Vector3(9.0, 3.3, -9.0), "سوق"],
		[Vector3(-9.0, 3.3, -9.0), "صيدلية"],
	]
	for s in spots:
		var p: Vector3 = s[0]
		var text: String = s[1]
		var yaw := atan2(-p.x, -p.z)
		var dir := Vector3(-p.x, 0.0, -p.z).normalized()
		_box(root, Vector3(3.4, 1.0, 0.16), p, board, Vector3(0.0, rad_to_deg(yaw), 0.0), 0.6)
		_sign(p + dir * 0.12, text, 72, yaw)
	# bank sign on the corner building facing the crossroads
	var bank_pos := Vector3(11.1, 3.4, 18.0)
	_box(root, Vector3(0.16, 1.0, 3.4), bank_pos, board, Vector3.ZERO, 0.6)
	_sign(bank_pos + Vector3(-0.12, 0.0, 0.0), "بنك", 72, -PI * 0.5)


# ---------------------------------------------------------------- vehicles

func _wheel(parent: Node3D, x: float, y: float, z: float, r: float) -> void:
	_cyl(parent, r, r, 0.26, Vector3(x, y, z), Color(0.06, 0.06, 0.07), Vector3(0.0, 0.0, 90.0))
	_cyl(parent, r * 0.45, r * 0.45, 0.28, Vector3(x, y, z), Color(0.55, 0.55, 0.58), Vector3(0.0, 0.0, 90.0))


func _car_shell(parent: Node3D, body: Color, glass: Color, w: float, l: float, h: float) -> void:
	# lower body, hood, cabin with glass band, bumpers, lights
	_box(parent, Vector3(w, h * 0.5, l), Vector3(0.0, h * 0.42, 0.0), body, Vector3.ZERO, 0.45)
	_box(parent, Vector3(w * 0.92, h * 0.42, l * 0.5), Vector3(0.0, h * 0.86, -l * 0.04), body, Vector3.ZERO, 0.45)
	_box(parent, Vector3(w * 0.94, h * 0.3, l * 0.44), Vector3(0.0, h * 0.9, -l * 0.04), glass, Vector3.ZERO, 0.2)
	_box(parent, Vector3(w * 1.02, h * 0.14, 0.25), Vector3(0.0, h * 0.28, l * 0.5), Color(0.2, 0.2, 0.22), Vector3.ZERO, 0.6)
	_box(parent, Vector3(w * 1.02, h * 0.14, 0.25), Vector3(0.0, h * 0.28, -l * 0.5), Color(0.2, 0.2, 0.22), Vector3.ZERO, 0.6)
	_box(parent, Vector3(0.34, 0.16, 0.06), Vector3(-w * 0.32, h * 0.48, l * 0.5 + 0.03), Color(1.0, 0.95, 0.7), Vector3.ZERO, 0.3)
	_box(parent, Vector3(0.34, 0.16, 0.06), Vector3(w * 0.32, h * 0.48, l * 0.5 + 0.03), Color(1.0, 0.95, 0.7), Vector3.ZERO, 0.3)
	_box(parent, Vector3(0.34, 0.14, 0.06), Vector3(-w * 0.32, h * 0.48, -l * 0.5 - 0.03), Color(0.8, 0.1, 0.08), Vector3.ZERO, 0.3)
	_box(parent, Vector3(0.34, 0.14, 0.06), Vector3(w * 0.32, h * 0.48, -l * 0.5 - 0.03), Color(0.8, 0.1, 0.08), Vector3.ZERO, 0.3)
	_box(parent, Vector3(0.12, 0.1, 0.2), Vector3(-w * 0.5 - 0.05, h * 0.82, l * 0.28), body.darkened(0.3), Vector3.ZERO, 0.5)
	_box(parent, Vector3(0.12, 0.1, 0.2), Vector3(w * 0.5 + 0.05, h * 0.82, l * 0.28), body.darkened(0.3), Vector3.ZERO, 0.5)


func _build_parked_vehicles() -> void:
	var glass := Color(0.13, 0.19, 0.25)

	# old Toyota-style sedan (white, 1980s shape) parked on the main road
	var sedan := Node3D.new()
	sedan.position = Vector3(3.0, 0.0, 27.0)
	root.add_child(sedan)
	_car_shell(sedan, Color(0.88, 0.87, 0.82), glass, 1.75, 4.3, 1.45)
	_wheel(sedan, -0.86, 0.34, 1.35, 0.34)
	_wheel(sedan, 0.86, 0.34, 1.35, 0.34)
	_wheel(sedan, -0.86, 0.34, -1.35, 0.34)
	_wheel(sedan, 0.86, 0.34, -1.35, 0.34)
	_box(sedan, Vector3(0.6, 0.06, 0.5), Vector3(0.0, 1.62, 0.2), Color(0.35, 0.3, 0.25))

	# bus (blue and white) parked on the cross street
	var bus := Node3D.new()
	bus.position = Vector3(14.0, 0.0, 45.4)
	bus.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	root.add_child(bus)
	_box(bus, Vector3(2.5, 2.5, 9.6), Vector3(0.0, 1.55, 0.0), Color(0.86, 0.86, 0.84), Vector3.ZERO, 0.6)
	_box(bus, Vector3(2.54, 0.55, 9.3), Vector3(0.0, 1.35, 0.0), Color(0.14, 0.36, 0.62), Vector3.ZERO, 0.6)
	_box(bus, Vector3(2.56, 0.6, 8.6), Vector3(0.0, 2.15, 0.0), glass, Vector3.ZERO, 0.2)
	_box(bus, Vector3(2.3, 0.3, 0.2), Vector3(0.0, 2.85, 4.7), Color(0.2, 0.2, 0.22), Vector3.ZERO, 0.6)
	_box(bus, Vector3(2.3, 0.3, 0.2), Vector3(0.0, 2.85, -4.7), Color(0.2, 0.2, 0.22), Vector3.ZERO, 0.6)
	_wheel(bus, -1.2, 0.48, 3.2, 0.48)
	_wheel(bus, 1.2, 0.48, 3.2, 0.48)
	_wheel(bus, -1.2, 0.48, -3.0, 0.48)
	_wheel(bus, 1.2, 0.48, -3.0, 0.48)

	# land cruiser (white 4x4) parked near the corniche
	var cruiser := Node3D.new()
	cruiser.position = Vector3(48.6, 0.0, 36.0)
	cruiser.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	root.add_child(cruiser)
	_car_shell(cruiser, Color(0.9, 0.9, 0.88), glass, 1.95, 4.7, 1.75)
	_box(cruiser, Vector3(1.7, 0.5, 3.3), Vector3(0.0, 1.65, -0.2), Color(0.3, 0.3, 0.32), Vector3.ZERO, 0.6)
	_box(cruiser, Vector3(0.1, 0.35, 0.1), Vector3(-0.8, 1.95, -1.7), Color(0.2, 0.2, 0.22))
	_box(cruiser, Vector3(0.1, 0.35, 0.1), Vector3(0.8, 1.95, -1.7), Color(0.2, 0.2, 0.22))
	_box(cruiser, Vector3(0.1, 0.35, 0.1), Vector3(-0.8, 1.95, 1.3), Color(0.2, 0.2, 0.22))
	_box(cruiser, Vector3(0.1, 0.35, 0.1), Vector3(0.8, 1.95, 1.3), Color(0.2, 0.2, 0.22))
	_wheel(cruiser, -0.96, 0.42, 1.45, 0.42)
	_wheel(cruiser, 0.96, 0.42, 1.45, 0.42)
	_wheel(cruiser, -0.96, 0.42, -1.45, 0.42)
	_wheel(cruiser, 0.96, 0.42, -1.45, 0.42)


# ---------------------------------------------------------------- locals

func _person(pos: Vector3, yaw: float, robe: Color, style: String) -> void:
	var p := Node3D.new()
	p.position = pos
	p.rotation.y = yaw
	root.add_child(p)
	var skin := Color(0.45, 0.3, 0.2)
	if style == "tobe":
		# long flowing tobe: tall cone over a capsule
		_cyl(p, 0.26, 0.5, 1.55, Vector3(0.0, 0.78, 0.0), robe)
	else:
		# jalabiya: straight white/cream robe with a wide sleeve line
		_cyl(p, 0.28, 0.36, 1.5, Vector3(0.0, 0.75, 0.0), robe)
	_box(p, Vector3(0.5, 0.1, 0.3), Vector3(0.0, 1.62, 0.0), robe.darkened(0.1))
	_sphere(p, 0.2, Vector3(0.0, 1.82, 0.0), skin)
	if style == "tobe":
		_box(p, Vector3(0.34, 0.12, 0.34), Vector3(0.0, 1.95, 0.0), robe.darkened(0.15))
	else:
		_box(p, Vector3(0.36, 0.14, 0.36), Vector3(0.0, 1.95, 0.0), Color(0.95, 0.94, 0.9))


func _build_locals() -> void:
	var robes := [Color(0.95, 0.94, 0.9), Color(0.9, 0.86, 0.76), Color(0.86, 0.8, 0.62)]
	var tobes := [Color(0.85, 0.35, 0.2), Color(0.2, 0.45, 0.65), Color(0.75, 0.55, 0.15), Color(0.45, 0.2, 0.5)]
	var spots := [
		[Vector3(7.4, 0.0, 8.0), 2.4, "jalabiya"],
		[Vector3(-7.4, 0.0, 7.6), -2.6, "tobe"],
		[Vector3(-8.2, 0.0, -8.0), 0.8, "jalabiya"],
		[Vector3(7.6, 0.0, -7.4), -0.7, "tobe"],
		[Vector3(51.3, 0.0, 18.0), 1.5, "tobe"],
		[Vector3(51.2, 0.0, 30.0), 1.2, "jalabiya"],
		[Vector3(-6.0, 0.0, 53.0), 0.4, "jalabiya"],
		[Vector3(-1.0, 0.0, 53.2), -0.5, "tobe"],
		[Vector3(-21.5, 0.0, 59.0), 1.6, "tobe"],
		[Vector3(-34.5, 0.0, 58.0), 1.9, "jalabiya"],
	]
	for i in spots.size():
		var s = spots[i]
		var pos: Vector3 = s[0]
		var yaw: float = s[1]
		var style: String = s[2]
		var col: Color = robes[i % robes.size()] if style == "jalabiya" else tobes[i % tobes.size()]
		_person(pos, yaw, col, style)
