extends Node
# Khartoum theme layer, built once after the main scene is ready.
# Adds: the Nile on the east side, the corniche شارع النيل with a palm row,
# Tuti island (توتي) with a short bridge, the برج الفاتح landmark tower with
# blocks around it, and the walled جامعة الخرطوم campus with a gate and a sign.
# Plain boxes and cylinders only, so the scene stays cheap to draw.

var mat_cache: Dictionary = {}
var sign_font = null
var root: Node3D = null


func _ready() -> void:
	await get_tree().process_frame
	call_deferred("_build_city")


func _build_city() -> void:
	var scene = get_tree().current_scene
	if scene == null or not (scene is Node3D):
		return
	root = scene
	_build_streets()
	_build_nile()
	_build_tuti()
	_build_tower()
	_build_university()
	_finish()


func _finish() -> void:
	var mm = root.get("minimap")
	if mm != null:
		mm.half = 80.0
		mm.queue_redraw()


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


func _tex_mat(tex_name: String, fallback_color: Color, uv_scale: float, rough: float = 0.95) -> StandardMaterial3D:
	var path := "res://textures/%s_color.jpg" % tex_name
	if not ResourceLoader.exists(path):
		return _mat(fallback_color, rough)
	var key := "t_" + tex_name + "_" + str(uv_scale)
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.albedo_color = Color(1.0, 0.95, 0.86)
	m.roughness = rough
	m.metallic = 0.0
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat_cache[key] = m
	return m


func _box_tex(parent: Node3D, size: Vector3, pos: Vector3, material_override: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material_override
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
	cm.radial_segments = 16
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
	sm.radial_segments = 20
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = _mat(color)
	mi.position = pos
	parent.add_child(mi)
	return mi


func _plane(size: Vector2, pos: Vector3, color: Color, rough: float, alpha: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = rough
	m.metallic = 0.0
	if alpha < 0.999:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	return mi


func _block_collider(cx: float, cz: float, w: float, d: float, h: float, color: Color) -> void:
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


func _cylinder_collider(cx: float, cz: float, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(cx, 0.0, cz)
	body.collision_layer = 1
	root.add_child(body)
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = r
	cs.height = h
	shape.shape = cs
	shape.position = Vector3(0.0, h * 0.5, 0.0)
	body.add_child(shape)


func _palm(x: float, z: float) -> void:
	var trunk := Color(0.45, 0.32, 0.18)
	var leaf := Color(0.2, 0.45, 0.18)
	var palm_root := Node3D.new()
	palm_root.position = Vector3(x, 0.0, z)
	root.add_child(palm_root)
	_cyl(palm_root, 0.16, 0.24, 4.4, Vector3(0.0, 2.2, 0.0), trunk)
	var crown := Node3D.new()
	crown.position = Vector3(0.0, 4.4, 0.0)
	palm_root.add_child(crown)
	for i in 5:
		var pivot := Node3D.new()
		pivot.rotation.y = float(i) * TAU / 5.0
		crown.add_child(pivot)
		_box(pivot, Vector3(0.5, 0.07, 2.8), Vector3(0.0, -0.15, 1.25), leaf, Vector3(16.0, 0.0, 0.0))


func _building_block(cx: float, cz: float, w: float, d: float, h: float, color: Color) -> void:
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
	_box(body, Vector3(w + 0.3, 0.25, d + 0.3), Vector3(0.0, h + 0.1, 0.0), color.darkened(0.25), Vector3.ZERO, 1.0)
	var win := Color(0.16, 0.2, 0.24)
	var floors := mini(3, maxi(1, int(h / 2.6)))
	var fx := -signf(cx) if absf(cx) > 0.01 else 1.0
	var fz := -signf(cz)
	for fl in floors:
		var wy := 1.6 + float(fl) * 2.6
		_box(body, Vector3(0.1, 0.9, 1.3), Vector3(fx * (w * 0.5 + 0.03), wy, -d * 0.5 + 2.0), win, Vector3.ZERO, 0.4)
		_box(body, Vector3(0.1, 0.9, 1.3), Vector3(fx * (w * 0.5 + 0.03), wy, d * 0.5 - 2.0), win, Vector3.ZERO, 0.4)
		_box(body, Vector3(1.3, 0.9, 0.1), Vector3(-w * 0.5 + 2.0, wy, fz * (d * 0.5 + 0.03)), win, Vector3.ZERO, 0.4)
		_box(body, Vector3(1.3, 0.9, 0.1), Vector3(w * 0.5 - 2.0, wy, fz * (d * 0.5 + 0.03)), win, Vector3.ZERO, 0.4)
	var rects = root.get("building_rects")
	if rects != null:
		rects.append(Rect2(cx - w * 0.5, cz - d * 0.5, w, d))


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


# ---------------------------------------------------------------- streets

func _build_streets() -> void:
	var road_color := Color(0.42, 0.4, 0.37)
	var dash_color := Color(0.85, 0.8, 0.65)
	# corniche شارع النيل along the river on the east side
	_box_tex(root, Vector3(7.0, 0.08, 160.0), Vector3(47.0, 0.04, 0.0), _tex_mat("asphalt", road_color, 8.0, 1.0))
	# paved corniche walkway beside the palm row
	_box_tex(root, Vector3(3.4, 0.12, 158.0), Vector3(51.6, 0.07, 0.0), _tex_mat("paving", Color(0.72, 0.68, 0.6), 10.0, 1.0))
	for i in range(-76, 77, 8):
		_box(root, Vector3(0.22, 0.02, 2.2), Vector3(47.0, 0.085, float(i)), dash_color, Vector3.ZERO, 1.0)
	# cross street from the old block to the corniche and the bridge
	_box(root, Vector3(100.0, 0.08, 7.0), Vector3(0.0, 0.035, 47.0), road_color, Vector3.ZERO, 1.0)
	for i in range(-44, 45, 8):
		if abs(i) > 8:
			_box(root, Vector3(2.2, 0.02, 0.22), Vector3(float(i), 0.085, 47.0), dash_color, Vector3.ZERO, 1.0)
	var rects = root.get("road_rects")
	if rects != null:
		rects.append(Rect2(43.5, -80.0, 7.0, 160.0))
		rects.append(Rect2(-50.0, 43.5, 100.0, 7.0))
	# street sign for شارع النيل
	_box(root, Vector3(0.16, 2.6, 0.16), Vector3(51.9, 1.3, -20.0), Color(0.3, 0.3, 0.32))
	_box(root, Vector3(0.14, 1.0, 5.6), Vector3(51.9, 2.9, -20.0), Color(0.1, 0.35, 0.25))
	_sign(Vector3(51.8, 2.9, -20.0), "شارع النيل", 72, -PI * 0.5)


# ---------------------------------------------------------------- the Nile

func _build_nile() -> void:
	_plane(Vector2(26.0, 160.0), Vector3(67.0, 0.03, 0.0), Color(0.1, 0.36, 0.48), 0.18, 0.92)
	for i in 6:
		var wz := -60.0 + float(i) * 24.0
		_box(root, Vector3(17.0, 0.012, 0.8), Vector3(67.5 + (2.0 if i % 2 == 0 else -2.0), 0.05, wz), Color(0.72, 0.84, 0.88), Vector3.ZERO, 0.3)
	# palm row on the river bank beside the corniche
	for i in 12:
		var pz := -72.0 + float(i) * 12.0
		if absf(pz - 47.0) < 7.0:
			continue
		_palm(52.1, pz)


# ---------------------------------------------------------------- Tuti island

func _build_tuti() -> void:
	_cyl(root, 9.5, 9.5, 0.12, Vector3(67.5, 0.06, 47.0), Color(0.82, 0.74, 0.52))
	_cyl(root, 8.2, 8.2, 0.16, Vector3(67.5, 0.1, 47.0), Color(0.26, 0.52, 0.2))
	# short bridge from the corniche
	_box(root, Vector3(9.0, 0.16, 4.4), Vector3(54.5, 0.12, 47.0), Color(0.55, 0.55, 0.56), Vector3.ZERO, 0.8)
	_box(root, Vector3(9.0, 0.55, 0.18), Vector3(54.5, 0.48, 44.85), Color(0.78, 0.78, 0.76))
	_box(root, Vector3(9.0, 0.55, 0.18), Vector3(54.5, 0.48, 49.15), Color(0.78, 0.78, 0.76))
	_cyl(root, 0.4, 0.4, 1.0, Vector3(57.0, 0.2, 47.0), Color(0.5, 0.5, 0.5))
	_cyl(root, 0.4, 0.4, 1.0, Vector3(61.0, 0.2, 47.0), Color(0.5, 0.5, 0.5))
	# a few tukul huts and palms on Tuti
	for p in [Vector3(69.0, 0.5, 43.5), Vector3(70.5, 0.5, 49.5), Vector3(64.5, 0.5, 50.5)]:
		var hut: Vector3 = p
		_cyl(root, 1.8, 1.8, 2.0, hut, Color(0.85, 0.72, 0.45))
		_cyl(root, 0.1, 2.2, 1.4, Vector3(hut.x, 2.2, hut.z), Color(0.58, 0.42, 0.22))
	_palm(64.0, 44.0)
	_palm(70.0, 46.5)


# ---------------------------------------------------------------- برج الفاتح + blocks

func _build_tower() -> void:
	var sandstone := Color(0.86, 0.78, 0.6)
	var tx := 32.0
	var tz := 62.0
	_cyl(root, 6.2, 6.6, 5.0, Vector3(tx, 2.5, tz), sandstone)
	_cylinder_collider(tx, tz, 6.4, 5.0)
	# slender shaft
	_cyl(root, 1.6, 2.3, 34.0, Vector3(tx, 22.0, tz), Color(0.2, 0.36, 0.42))
	# rounded / lens-shaped top
	var lens := _sphere(root, 4.4, Vector3(tx, 41.5, tz), Color(0.78, 0.68, 0.5))
	lens.scale = Vector3(1.0, 0.42, 1.0)
	# spire
	_cyl(root, 0.12, 0.28, 7.0, Vector3(tx, 46.5, tz), Color(0.85, 0.85, 0.82))
	# landmark blocks near the tower
	_building_block(14.0, 62.0, 12.0, 14.0, 10.0, Color(0.8, 0.74, 0.6))
	_building_block(22.0, 74.5, 12.0, 8.0, 13.0, Color(0.72, 0.53, 0.34))
	_building_block(40.0, 72.0, 7.0, 11.0, 7.5, Color(0.66, 0.47, 0.3))


# ---------------------------------------------------------------- جامعة الخرطوم

func _build_university() -> void:
	var cx0 := -28.0
	var wall_col := Color(0.78, 0.7, 0.55)
	var gate_col := Color(0.72, 0.6, 0.42)
	# paved campus yard and the path from the gate
	_box(root, Vector3(24.0, 0.06, 18.0), Vector3(cx0, 0.03, 64.0), Color(0.82, 0.78, 0.68), Vector3.ZERO, 1.0)
	_box(root, Vector3(3.0, 0.05, 9.0), Vector3(cx0, 0.075, 59.5), Color(0.72, 0.66, 0.54), Vector3.ZERO, 1.0)
	# perimeter wall (front wall leaves a gate gap at x -30..-26)
	_block_collider(cx0 - 6.75, 55.0, 10.5, 0.5, 2.2, wall_col)
	_block_collider(cx0 + 6.75, 55.0, 10.5, 0.5, 2.2, wall_col)
	_block_collider(-40.0, 64.0, 0.5, 18.0, 2.2, wall_col)
	_block_collider(-16.0, 64.0, 0.5, 18.0, 2.2, wall_col)
	_block_collider(cx0, 73.0, 24.5, 0.5, 2.2, wall_col)
	# gate: two pillars, a lintel and the sign board reading جامعة الخرطوم
	_block_collider(-30.0, 55.0, 1.1, 1.1, 3.8, gate_col)
	_block_collider(-26.0, 55.0, 1.1, 1.1, 3.8, gate_col)
	_box(root, Vector3(5.2, 0.6, 1.2), Vector3(cx0, 4.1, 55.0), gate_col, Vector3.ZERO, 0.9)
	_box(root, Vector3(7.2, 1.9, 0.35), Vector3(cx0, 5.4, 55.0), Color(0.12, 0.24, 0.18), Vector3.ZERO, 0.6)
	_sign(Vector3(cx0, 5.4, 54.8), "جامعة الخرطوم", 84, PI)
	# main campus block and two side wings
	_building_block(cx0, 68.5, 16.0, 8.0, 9.0, Color(0.82, 0.76, 0.64))
	_building_block(cx0 - 8.6, 60.0, 5.5, 7.0, 5.5, Color(0.78, 0.72, 0.6))
	_building_block(cx0 + 8.6, 60.0, 5.5, 7.0, 5.5, Color(0.78, 0.72, 0.6))
	_palm(-24.5, 57.5)
	_palm(-31.5, 57.5)
