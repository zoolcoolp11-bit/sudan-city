extends Node3D
# Main scene: builds Khartoum in code, wires input, camera, HUD, audio,
# the player's house interior, the souq shop screen and the start menu.

const AudioGen = preload("res://scripts/audio_gen.gd")
const AudioBankScript = preload("res://scripts/audio_bank.gd")
const PlayerScript = preload("res://scripts/player.gd")
const VehicleScript = preload("res://scripts/vehicle.gd")
const NpcScript = preload("res://scripts/npc.gd")
const TouchControls = preload("res://scripts/touch_controls.gd")
const MinimapScript = preload("res://scripts/minimap.gd")
const MenuScript = preload("res://scripts/menu.gd")

const INTERIOR_ORIGIN := Vector3(300.0, 0.0, 0.0)

var mat_cache: Dictionary = {}
var audio_gen
var audio_bank
var player
var vehicles: Array = []
var npcs: Array = []
var camera_rig: Node3D
var spring: SpringArm3D
var cam: Camera3D
var controls
var minimap
var cash_label: Label
var day_label: Label
var speed_label: Label
var hint_label: Label
var toast_label: Label
var fade_rect: ColorRect
var active_vehicle = null
var near_vehicle = null
var cash: int = 250
var ambient_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer
var ui_player: AudioStreamPlayer
var sun_light: DirectionalLight3D
var building_rects: Array = []
var road_rects: Array = []
var time_alive: float = 0.0

var menu
var ui_font = null
var state: String = "menu"
var inside_house: bool = false
var day: int = 1
var inventory: Dictionary = {}
var interactables: Array = []
var near_interactable = null
var toast_timer: float = 0.0
var interior_root: Node3D

var shop_items: Array = [
    {"name": "مياه", "price": 5},
    {"name": "عصير", "price": 10},
    {"name": "شاي", "price": 15},
    {"name": "فول", "price": 25},
    {"name": "سندوتش", "price": 40},
    {"name": "شاحن", "price": 90},
]
var shop_layer: CanvasLayer
var shop_root: Control
var shop_cash_label: Label
var shop_msg_label: Label
var settings: Dictionary = {"sound": true, "shadows": true}


func _ready() -> void:
    audio_gen = AudioGen.new()
    audio_bank = AudioBankScript.new()
    ui_font = _load_ui_font()
    load_settings()
    build_environment()
    build_ground()
    build_roads()
    build_buildings()
    build_palms()
    build_stalls()
    build_house()
    build_interior()
    build_shop_ui()
    build_audio()
    build_player()
    build_vehicles()
    build_npcs()
    build_camera()
    build_ui()
    build_menu()
    apply_settings()
    enter_menu()


# ---------------------------------------------------------------- helpers

func _load_ui_font():
    if ResourceLoader.exists("res://fonts/DroidKufi-Arabic.ttf"):
        var f = load("res://fonts/DroidKufi-Arabic.ttf")
        if f != null:
            return f
    return ThemeDB.fallback_font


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


func textured_mat(tex_name: String, fallback_color: Color, uv_scale: float = 3.0, rough: float = 0.95, tint: Color = Color(1, 1, 1)) -> StandardMaterial3D:
    var path := "res://textures/%s_color.jpg" % tex_name
    if not ResourceLoader.exists(path):
        return mat(fallback_color, rough)
    var key := "t_" + tex_name + "_" + str(uv_scale) + "_" + str(rough) + "_" + str(tint)
    if mat_cache.has(key):
        return mat_cache[key]
    var m := StandardMaterial3D.new()
    m.albedo_texture = load(path)
    m.albedo_color = tint
    m.roughness = rough
    m.metallic = 0.0
    m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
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


func add_box_tex(parent: Node3D, size: Vector3, pos: Vector3, material_override: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    mi.mesh = bm
    mi.material_override = material_override
    mi.position = pos
    mi.rotation_degrees = rot_deg
    parent.add_child(mi)
    return mi


func add_static_box(parent: Node3D, size: Vector3, pos: Vector3, material_override: Material, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = pos
    body.collision_layer = 1
    parent.add_child(body)
    var shape := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    shape.shape = bs
    body.add_child(shape)
    if material_override != null:
        add_box_tex(body, size, Vector3.ZERO, material_override)
    else:
        add_box(body, size, Vector3.ZERO, color)
    return body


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


func add_prompt(pos: Vector3, radius: float, text: String, action_id: String, label_y: float = 2.1) -> void:
    var lbl := Label3D.new()
    lbl.text = text
    lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    lbl.font_size = 56
    lbl.pixel_size = 0.006
    lbl.outline_size = 14
    lbl.modulate = Color(1.0, 0.92, 0.45)
    lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
    lbl.position = pos + Vector3(0.0, label_y, 0.0)
    lbl.no_depth_test = true
    lbl.visible = false
    if ui_font != null:
        lbl.font = ui_font
    add_child(lbl)
    interactables.append({"pos": pos, "radius": radius, "label": text, "action": action_id, "node": lbl})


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

    sun_light = DirectionalLight3D.new()
    sun_light.rotation_degrees = Vector3(-52.0, 35.0, 0.0)
    sun_light.light_energy = 1.25
    sun_light.light_color = Color(1.0, 0.95, 0.85)
    sun_light.shadow_enabled = true
    sun_light.directional_shadow_max_distance = 45.0
    add_child(sun_light)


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
    mi.material_override = textured_mat("sand", Color(0.83, 0.68, 0.44), 40.0, 1.0, Color(1.0, 0.94, 0.82))
    mi.position = Vector3(0.0, 1.0, 0.0)
    ground.add_child(mi)
    add_child(ground)


func build_roads() -> void:
    var road_color := Color(0.42, 0.4, 0.37)
    var road_mat := textured_mat("asphalt", road_color, 6.0, 1.0, Color(0.95, 0.92, 0.88))
    add_box_tex(self, Vector3(9.0, 0.08, 100.0), Vector3(0.0, 0.02, 0.0), road_mat)
    add_box_tex(self, Vector3(100.0, 0.08, 9.0), Vector3(0.0, 0.025, 0.0), road_mat)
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
                    var tex := "mud_brick"
                    if rv == 3 or rv == 1:
                        tex = "plaster"
                    _add_building(cx, cz, w, d, h, c, window_col, door_col, tex)


func _add_building(cx: float, cz: float, w: float, d: float, h: float, color: Color, window_col: Color, door_col: Color, tex: String = "mud_brick") -> void:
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
    var wall_mat := textured_mat(tex, color, 3.0, 1.0, Color(1.0, 0.95, 0.86))
    add_box_tex(body, Vector3(w, h, d), Vector3(0.0, h * 0.5, 0.0), wall_mat)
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
        Vector2(6.7, 20.0), Vector2(-6.7, 26.8), Vector2(6.7, -20.0), Vector2(-6.7, -20.0),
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


# ---------------------------------------------------------------- player's house (exterior)

func build_house() -> void:
    var cx := -8.2
    var cz := 18.0
    var w := 5.4
    var d := 5.4
    var h := 3.0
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
    add_box_tex(body, Vector3(w, h, d), Vector3(0.0, h * 0.5, 0.0), textured_mat("plaster", Color(0.84, 0.77, 0.62), 2.0, 1.0, Color(1.0, 0.94, 0.84)))
    add_box(body, Vector3(w + 0.4, 0.28, d + 0.4), Vector3(0.0, h + 0.12, 0.0), Color(0.66, 0.5, 0.33), Vector3.ZERO, 1.0)
    add_box(body, Vector3(0.14, 2.2, 1.2), Vector3(w * 0.5 + 0.03, 1.1, 0.0), Color(0.36, 0.22, 0.12), Vector3.ZERO, 0.8)
    add_box(body, Vector3(0.14, 0.9, 1.1), Vector3(w * 0.5 + 0.04, 1.8, 1.7), Color(0.16, 0.2, 0.24), Vector3.ZERO, 0.3)
    add_box(body, Vector3(0.14, 0.9, 1.1), Vector3(w * 0.5 + 0.04, 1.8, -1.7), Color(0.16, 0.2, 0.24), Vector3.ZERO, 0.3)
    add_box(body, Vector3(1.0, 0.12, 2.0), Vector3(w * 0.5 + 0.5, 2.45, 0.0), Color(0.55, 0.2, 0.14), Vector3.ZERO, 0.8)
    add_prompt(Vector3(cx + w * 0.5 + 0.7, 0.0, cz), 2.3, "ادخل", "enter_house", 2.7)


# ---------------------------------------------------------------- house interior

func _interior_wall(pos: Vector3, size: Vector3, wall_mat: Material) -> void:
    var body := StaticBody3D.new()
    body.position = pos
    body.collision_layer = 1
    interior_root.add_child(body)
    var shape := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = size
    shape.shape = bs
    body.add_child(shape)
    add_box_tex(body, size, Vector3.ZERO, wall_mat)


func build_interior() -> void:
    interior_root = Node3D.new()
    interior_root.position = INTERIOR_ORIGIN
    add_child(interior_root)
    var wall_col := Color(0.87, 0.81, 0.68)
    var floor_mat := textured_mat("sand", Color(0.6, 0.45, 0.3), 4.0, 1.0, Color(0.8, 0.62, 0.44))
    var wall_mat := textured_mat("plaster", wall_col, 2.0, 1.0, Color(0.96, 0.9, 0.8))

    var floor_body := StaticBody3D.new()
    floor_body.position = Vector3(0.0, -0.25, 0.0)
    floor_body.collision_layer = 1
    interior_root.add_child(floor_body)
    var fshape := CollisionShape3D.new()
    var fbox := BoxShape3D.new()
    fbox.size = Vector3(10.0, 0.5, 8.0)
    fshape.shape = fbox
    floor_body.add_child(fshape)
    add_box_tex(floor_body, Vector3(10.0, 0.5, 8.0), Vector3.ZERO, floor_mat)

    add_box(interior_root, Vector3(10.0, 0.2, 8.0), Vector3(0.0, 3.5, 0.0), Color(0.79, 0.73, 0.6))

    _interior_wall(Vector3(0.0, 1.7, -4.0), Vector3(10.0, 3.4, 0.24), wall_mat)
    _interior_wall(Vector3(0.0, 1.7, 4.0), Vector3(10.0, 3.4, 0.24), wall_mat)
    _interior_wall(Vector3(-5.0, 1.7, 0.0), Vector3(0.24, 3.4, 8.0), wall_mat)
    _interior_wall(Vector3(5.0, 1.7, 0.0), Vector3(0.24, 3.4, 8.0), wall_mat)
    _interior_wall(Vector3(2.4, 1.7, -2.3), Vector3(0.18, 3.4, 3.4), wall_mat)
    _interior_wall(Vector3(2.95, 1.7, -0.6), Vector3(1.1, 3.4, 0.18), wall_mat)
    _interior_wall(Vector3(4.75, 1.7, -0.6), Vector3(0.5, 3.4, 0.18), wall_mat)

    var lamp := OmniLight3D.new()
    lamp.position = Vector3(0.0, 2.9, 0.0)
    lamp.light_color = Color(1.0, 0.86, 0.62)
    lamp.light_energy = 1.6
    lamp.omni_range = 13.0
    lamp.shadow_enabled = false
    interior_root.add_child(lamp)

    var wood := Color(0.45, 0.3, 0.17)
    add_static_box(interior_root, Vector3(1.9, 0.35, 2.3), Vector3(-3.3, 0.17, -2.4), null, wood)
    add_box(interior_root, Vector3(1.75, 0.22, 2.15), Vector3(-3.3, 0.45, -2.4), Color(0.93, 0.91, 0.85), Vector3.ZERO, 0.95)
    add_box(interior_root, Vector3(1.75, 0.1, 1.25), Vector3(-3.3, 0.56, -1.85), Color(0.55, 0.2, 0.16), Vector3.ZERO, 0.95)
    add_box(interior_root, Vector3(0.95, 0.14, 0.5), Vector3(-3.3, 0.59, -3.15), Color(0.98, 0.96, 0.9))
    add_box(interior_root, Vector3(0.5, 0.5, 0.5), Vector3(-4.5, 0.25, -3.2), wood)
    add_prompt(INTERIOR_ORIGIN + Vector3(-3.3, 0.0, -1.4), 2.0, "نم", "sleep", 1.7)

    var white := Color(0.9, 0.9, 0.88)
    add_static_box(interior_root, Vector3(1.0, 2.0, 0.8), Vector3(1.6, 1.0, -3.5), null, white)
    add_box(interior_root, Vector3(0.07, 0.9, 0.08), Vector3(1.16, 1.15, -3.1), Color(0.35, 0.35, 0.38))
    add_box(interior_root, Vector3(0.9, 0.05, 0.72), Vector3(1.6, 1.55, -3.5), Color(0.75, 0.75, 0.74))
    add_static_box(interior_root, Vector3(1.6, 0.9, 0.7), Vector3(-0.4, 0.45, -3.55), null, Color(0.55, 0.4, 0.26))
    add_box(interior_root, Vector3(1.65, 0.08, 0.75), Vector3(-0.4, 0.94, -3.55), Color(0.78, 0.72, 0.6))
    add_box(interior_root, Vector3(0.5, 0.06, 0.5), Vector3(-0.4, 1.0, -3.55), Color(0.2, 0.2, 0.22))
    add_prompt(INTERIOR_ORIGIN + Vector3(1.6, 0.0, -2.5), 1.8, "افتح التلاجة", "fridge", 2.0)

    add_box(interior_root, Vector3(1.3, 0.08, 1.3), Vector3(4.1, 0.05, -3.2), Color(0.75, 0.78, 0.8), Vector3.ZERO, 0.6)
    add_box(interior_root, Vector3(0.12, 1.9, 0.5), Vector3(4.75, 1.0, -3.3), Color(0.6, 0.65, 0.68))
    add_box(interior_root, Vector3(0.5, 0.3, 0.5), Vector3(4.55, 1.9, -3.25), Color(0.75, 0.78, 0.8))
    add_box(interior_root, Vector3(0.7, 0.18, 0.5), Vector3(2.9, 0.85, -1.2), white)
    add_box(interior_root, Vector3(0.3, 0.8, 0.3), Vector3(2.9, 0.4, -1.2), Color(0.8, 0.8, 0.78))
    add_box(interior_root, Vector3(0.45, 0.6, 0.6), Vector3(2.85, 0.3, -3.3), white)
    add_prompt(INTERIOR_ORIGIN + Vector3(4.1, 0.0, -2.9), 1.5, "اغتسل", "shower", 1.9)

    add_box(interior_root, Vector3(1.3, 2.2, 0.12), Vector3(0.0, 1.1, 3.84), Color(0.36, 0.22, 0.12), Vector3.ZERO, 0.8)
    add_prompt(INTERIOR_ORIGIN + Vector3(0.0, 0.0, 3.2), 1.8, "اخرج", "exit_house", 1.9)

    add_prompt(Vector3(9.0, 0.0, 6.8), 2.6, "دكان", "shop", 2.4)


# ---------------------------------------------------------------- shop UI

func _btn_style(bg: Color, border: Color) -> StyleBoxFlat:
    var sb := StyleBoxFlat.new()
    sb.bg_color = bg
    sb.border_color = border
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(12)
    sb.content_margin_left = 18
    sb.content_margin_right = 18
    sb.content_margin_top = 8
    sb.content_margin_bottom = 8
    return sb


func build_shop_ui() -> void:
    shop_layer = CanvasLayer.new()
    shop_layer.layer = 4
    add_child(shop_layer)
    shop_root = Control.new()
    shop_root.mouse_filter = Control.MOUSE_FILTER_STOP
    shop_root.visible = false
    shop_layer.add_child(shop_root)
    shop_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := ColorRect.new()
    dim.color = Color(0.02, 0.02, 0.02, 0.72)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    shop_root.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var center := CenterContainer.new()
    shop_root.add_child(center)
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var panel := PanelContainer.new()
    var sb := StyleBoxFlat.new()
    sb.bg_color = Color(0.12, 0.09, 0.06, 0.97)
    sb.border_color = Color(0.95, 0.5, 0.12, 0.9)
    sb.set_border_width_all(2)
    sb.set_corner_radius_all(16)
    sb.content_margin_left = 28
    sb.content_margin_right = 28
    sb.content_margin_top = 20
    sb.content_margin_bottom = 20
    panel.add_theme_stylebox_override("panel", sb)
    center.add_child(panel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    panel.add_child(col)

    var title := Label.new()
    title.text = "دكان الحلة"
    title.add_theme_font_override("font", ui_font)
    title.add_theme_font_size_override("font_size", 42)
    title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(title)

    shop_cash_label = Label.new()
    shop_cash_label.text = "معاك: 250 SDG"
    shop_cash_label.add_theme_font_override("font", ui_font)
    shop_cash_label.add_theme_font_size_override("font_size", 28)
    shop_cash_label.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7))
    shop_cash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(shop_cash_label)

    for i in shop_items.size():
        var it: Dictionary = shop_items[i]
        var b := Button.new()
        b.text = "%s — %d SDG" % [str(it["name"]), int(it["price"])]
        b.custom_minimum_size = Vector2(460, 64)
        b.add_theme_font_override("font", ui_font)
        b.add_theme_font_size_override("font_size", 28)
        b.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
        b.add_theme_stylebox_override("normal", _btn_style(Color(0.18, 0.12, 0.07, 0.95), Color(0.8, 0.4, 0.1, 0.8)))
        b.add_theme_stylebox_override("hover", _btn_style(Color(0.3, 0.16, 0.06, 0.98), Color(1.0, 0.65, 0.2, 1.0)))
        b.add_theme_stylebox_override("pressed", _btn_style(Color(0.42, 0.2, 0.06, 1.0), Color(1.0, 0.8, 0.35, 1.0)))
        b.add_theme_stylebox_override("focus", _btn_style(Color(0.3, 0.16, 0.06, 0.98), Color(1.0, 0.65, 0.2, 1.0)))
        b.pressed.connect(_buy_item.bind(i))
        col.add_child(b)

    shop_msg_label = Label.new()
    shop_msg_label.text = ""
    shop_msg_label.add_theme_font_override("font", ui_font)
    shop_msg_label.add_theme_font_size_override("font_size", 24)
    shop_msg_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.4))
    shop_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(shop_msg_label)

    var close_btn := Button.new()
    close_btn.text = "إغلاق"
    close_btn.custom_minimum_size = Vector2(460, 64)
    close_btn.add_theme_font_override("font", ui_font)
    close_btn.add_theme_font_size_override("font_size", 30)
    close_btn.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
    close_btn.add_theme_stylebox_override("normal", _btn_style(Color(0.14, 0.1, 0.08, 0.95), Color(0.7, 0.35, 0.1, 0.8)))
    close_btn.add_theme_stylebox_override("hover", _btn_style(Color(0.26, 0.13, 0.05, 0.98), Color(1.0, 0.62, 0.18, 1.0)))
    close_btn.add_theme_stylebox_override("pressed", _btn_style(Color(0.4, 0.18, 0.05, 1.0), Color(1.0, 0.78, 0.3, 1.0)))
    close_btn.add_theme_stylebox_override("focus", _btn_style(Color(0.26, 0.13, 0.05, 0.98), Color(1.0, 0.62, 0.18, 1.0)))
    close_btn.pressed.connect(_close_shop)
    col.add_child(close_btn)


func _open_shop() -> void:
    state = "shop"
    controls.enabled = false
    controls.visible = false
    controls.show_action = false
    player.input_move = Vector2.ZERO
    player.input_run = false
    shop_cash_label.text = "معاك: %d SDG" % cash
    shop_msg_label.text = ""
    shop_root.visible = true


func _close_shop() -> void:
    shop_root.visible = false
    state = "walk"
    controls.enabled = true
    controls.visible = true
    controls.set_mode("walk")
    play_ui_sound()


func _buy_item(index: int) -> void:
    if index < 0 or index >= shop_items.size():
        return
    var it: Dictionary = shop_items[index]
    var price: int = int(it["price"])
    var nm: String = str(it["name"])
    if cash >= price:
        cash -= price
        inventory[nm] = int(inventory.get(nm, 0)) + 1
        shop_msg_label.text = "اشتريت %s — فضل %d SDG" % [nm, cash]
        play_ui_sound()
    else:
        shop_msg_label.text = "ما عندك قروش كفاية"
    shop_cash_label.text = "معاك: %d SDG" % cash


# ---------------------------------------------------------------- audio

func play_ui_sound() -> void:
    if ui_player != null and ui_player.stream != null:
        ui_player.play()


func build_audio() -> void:
    ambient_player = AudioStreamPlayer.new()
    ambient_player.stream = audio_bank.stream("ambient_street", audio_gen.ambient_wind(), true)
    ambient_player.volume_db = -16.0
    ambient_player.autoplay = true
    add_child(ambient_player)
    footstep_player = AudioStreamPlayer.new()
    footstep_player.stream = audio_bank.stream("footstep", audio_gen.footstep(), false)
    footstep_player.volume_db = -9.0
    add_child(footstep_player)
    ui_player = AudioStreamPlayer.new()
    var ui_stream = audio_bank.stream("ui_click", null, false)
    if ui_stream != null:
        ui_player.stream = ui_stream
        ui_player.volume_db = -8.0
        add_child(ui_player)
    var adhan_stream = audio_bank.stream("adhan", null, true)
    if adhan_stream != null:
        var adhan_player := AudioStreamPlayer3D.new()
        adhan_player.stream = adhan_stream
        adhan_player.position = Vector3(-3.0, 8.0, 56.0)
        adhan_player.unit_size = 12.0
        adhan_player.max_distance = 60.0
        adhan_player.volume_db = -8.0
        adhan_player.autoplay = true
        add_child(adhan_player)
    var market_stream = audio_bank.stream("market", null, true)
    if market_stream != null:
        var market_player := AudioStreamPlayer3D.new()
        market_player.stream = market_stream
        market_player.position = Vector3(0.0, 2.0, 7.0)
        market_player.unit_size = 8.0
        market_player.max_distance = 34.0
        market_player.volume_db = -8.0
        market_player.autoplay = true
        add_child(market_player)


# ---------------------------------------------------------------- people / vehicles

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
    ep.stream = audio_bank.stream("engine", audio_gen.engine_loop(), true)
    ep.volume_db = -28.0
    ep.autoplay = true
    v.add_child(ep)
    v.engine_player = ep


func build_vehicles() -> void:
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
    add_box(root, Vector3(1.66, 0.4, 1.5), Vector3(0.0, 1.4, 0.1), glass, Vector3.ZERO, 0.1)
    add_box(root, Vector3(1.4, 0.4, 0.08), Vector3(0.0, 1.4, -0.88), glass, Vector3.ZERO, 0.1)
    add_box(root, Vector3(1.4, 0.4, 0.08), Vector3(0.0, 1.4, 1.08), glass, Vector3.ZERO, 0.1)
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
    add_box(root, Vector3(1.1, 0.38, 0.06), Vector3(0.0, 1.5, -0.82), glass, Vector3.ZERO, 0.1)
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
        [Vector3(-7.0, 0.0, -42.0), Vector3(-7.0, 0.0, 12.5)],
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


# ---------------------------------------------------------------- UI

func build_ui() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 1
    add_child(layer)
    cash_label = Label.new()
    cash_label.text = "Cash: 250 SDG"
    cash_label.position = Vector2(26.0, 16.0)
    if ui_font != null:
        cash_label.add_theme_font_override("font", ui_font)
    cash_label.add_theme_font_size_override("font_size", 30)
    cash_label.add_theme_color_override("font_color", Color(1, 1, 1))
    cash_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
    cash_label.add_theme_constant_override("outline_size", 8)
    layer.add_child(cash_label)

    day_label = Label.new()
    day_label.text = "اليوم 1"
    day_label.position = Vector2(26.0, 56.0)
    if ui_font != null:
        day_label.add_theme_font_override("font", ui_font)
    day_label.add_theme_font_size_override("font_size", 24)
    day_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.7))
    day_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
    day_label.add_theme_constant_override("outline_size", 7)
    layer.add_child(day_label)

    hint_label = Label.new()
    hint_label.text = ""
    hint_label.position = Vector2(26.0, 98.0)
    if ui_font != null:
        hint_label.add_theme_font_override("font", ui_font)
    hint_label.add_theme_font_size_override("font_size", 22)
    hint_label.add_theme_color_override("font_color", Color(1, 1, 1))
    hint_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
    hint_label.add_theme_constant_override("outline_size", 7)
    layer.add_child(hint_label)

    toast_label = Label.new()
    toast_label.text = ""
    toast_label.visible = false
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if ui_font != null:
        toast_label.add_theme_font_override("font", ui_font)
    toast_label.add_theme_font_size_override("font_size", 28)
    toast_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.7))
    toast_label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
    toast_label.add_theme_constant_override("outline_size", 8)
    toast_label.anchor_left = 0.0
    toast_label.anchor_right = 1.0
    toast_label.offset_left = 0.0
    toast_label.offset_right = 0.0
    toast_label.offset_top = 110.0
    toast_label.offset_bottom = 160.0
    layer.add_child(toast_label)

    speed_label = Label.new()
    speed_label.text = ""
    if ui_font != null:
        speed_label.add_theme_font_override("font", ui_font)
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

    var fade_layer := CanvasLayer.new()
    fade_layer.layer = 5
    add_child(fade_layer)
    fade_rect = ColorRect.new()
    fade_rect.color = Color(0.0, 0.0, 0.0, 1.0)
    fade_rect.modulate = Color(1, 1, 1, 0)
    fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    fade_layer.add_child(fade_rect)
    fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var controls_layer := CanvasLayer.new()
    controls_layer.layer = 2
    add_child(controls_layer)
    controls = Control.new()
    controls.set_script(TouchControls)
    controls_layer.add_child(controls)
    controls.font_override = ui_font


func build_menu() -> void:
    var layer := CanvasLayer.new()
    layer.layer = 6
    add_child(layer)
    menu = MenuScript.new()
    layer.add_child(menu)
    menu.play_pressed.connect(_on_menu_play)
    menu.shadows_changed.connect(_on_menu_shadows)
    menu.sound_changed.connect(_on_menu_sound)
    menu.apply_settings(bool(settings["sound"]), bool(settings["shadows"]))


# ---------------------------------------------------------------- state / settings

func load_settings() -> void:
    var cfg := ConfigFile.new()
    if cfg.load("user://settings.cfg") == OK:
        settings["sound"] = bool(cfg.get_value("game", "sound", true))
        settings["shadows"] = bool(cfg.get_value("game", "shadows", true))


func save_settings() -> void:
    var cfg := ConfigFile.new()
    cfg.set_value("game", "sound", bool(settings["sound"]))
    cfg.set_value("game", "shadows", bool(settings["shadows"]))
    cfg.save("user://settings.cfg")


func apply_settings() -> void:
    var sound_on: bool = bool(settings["sound"])
    var shadows_on: bool = bool(settings["shadows"])
    if sun_light != null:
        sun_light.shadow_enabled = shadows_on
    var master_idx := AudioServer.get_bus_index("Master")
    if master_idx >= 0:
        AudioServer.set_bus_mute(master_idx, not sound_on)


func enter_menu() -> void:
    state = "menu"
    controls.enabled = false
    controls.visible = false
    player.set_physics_process(false)
    player.input_move = Vector2.ZERO
    player.input_run = false
    camera_rig.global_position = Vector3(-2.0, 1.7, 14.0)
    camera_rig.rotation.y = 0.4


func _on_menu_play() -> void:
    if state != "menu":
        return
    play_ui_sound()
    menu.visible = false
    state = "walk"
    time_alive = 0.0
    player.set_physics_process(true)
    controls.enabled = true
    controls.visible = true
    controls.set_mode("walk")
    camera_rig.rotation.y = player.rotation.y
    flash_message("مرحبا في الخرطوم! امش لبيتك أو دكان السوق")


func _on_menu_shadows(on: bool) -> void:
    settings["shadows"] = on
    apply_settings()
    save_settings()


func _on_menu_sound(on: bool) -> void:
    settings["sound"] = on
    apply_settings()
    save_settings()
    if on:
        play_ui_sound()


func flash_message(text: String) -> void:
    toast_label.text = text
    toast_label.visible = true
    toast_timer = 3.2


# ---------------------------------------------------------------- actions

func _find_near_interactable():
    var best = null
    var best_d := 999.0
    for it in interactables:
        var p: Vector3 = it["pos"]
        var d: float = Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
        if d <= float(it["radius"]) and d < best_d:
            best_d = d
            best = it
    return best


func _handle_walk_action() -> void:
    if near_interactable != null:
        _do_interact(str(near_interactable["action"]))
        return
    if state == "walk" and near_vehicle != null:
        _toggle_vehicle()


func _do_interact(action_id: String) -> void:
    play_ui_sound()
    if action_id == "enter_house":
        _enter_house()
    elif action_id == "exit_house":
        _exit_house()
    elif action_id == "sleep":
        _do_sleep()
    elif action_id == "fridge":
        _open_fridge()
    elif action_id == "shower":
        flash_message("انتعشت")
    elif action_id == "shop":
        _open_shop()


func _enter_house() -> void:
    inside_house = true
    state = "inside"
    player.global_position = INTERIOR_ORIGIN + Vector3(0.0, 0.6, 1.6)
    player.velocity = Vector3.ZERO
    player.rotation.y = 0.0
    minimap.visible = false
    _snap_camera()
    flash_message("في البيت: نم على السرير، افتح التلاجة، أو اخرج")


func _exit_house() -> void:
    inside_house = false
    state = "walk"
    player.global_position = Vector3(-3.6, 0.6, 18.0)
    player.velocity = Vector3.ZERO
    player.rotation.y = -PI * 0.5
    minimap.visible = true
    _snap_camera()


func _do_sleep() -> void:
    var tw := create_tween()
    tw.tween_property(fade_rect, "modulate:a", 1.0, 0.3)
    tw.tween_callback(_wake_up)
    tw.tween_property(fade_rect, "modulate:a", 0.0, 0.5)


func _wake_up() -> void:
    day += 1
    day_label.text = "اليوم %d" % day
    flash_message("اليوم %d — صحيت نشيط" % day)


func _open_fridge() -> void:
    inventory["عصير"] = int(inventory.get("عصير", 0)) + 1
    flash_message("فتحت التلاجة: عصير (معاك %d)" % int(inventory["عصير"]))


func _snap_camera() -> void:
    var focus = active_vehicle if active_vehicle != null else player
    var height := 2.3 if active_vehicle != null else 1.7
    camera_rig.global_position = focus.global_position + Vector3(0.0, height, 0.0)
    camera_rig.rotation.y = focus.rotation.y


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
    time_alive += delta
    var screen := get_viewport().get_visible_rect().size
    minimap.position = Vector2(screen.x - 216.0, 16.0)
    speed_label.position = Vector2(screen.x * 0.5 - 110.0, screen.y - 82.0)

    if toast_timer > 0.0:
        toast_timer -= delta
        if toast_timer <= 0.0:
            toast_label.visible = false

    if state == "menu":
        _update_menu_camera(delta)
        return

    if state == "shop":
        player.input_move = Vector2.ZERO
        player.input_run = false
        return

    if state == "drive":
        if controls.action_pressed:
            controls.action_pressed = false
            _toggle_vehicle()
            return
        active_vehicle.input_steer = controls.steer
        active_vehicle.input_gas = controls.gas_pressed
        active_vehicle.input_brake = controls.brake_pressed
        _update_camera(delta)
        cash_label.text = "Cash: %d SDG" % cash
        var kmh := int(round(absf(active_vehicle.speed) * 3.6))
        speed_label.text = "%d km/h  -  %s" % [kmh, active_vehicle.vehicle_title]
        speed_label.position = Vector2(screen.x * 0.5 - 190.0, screen.y - 82.0)
        hint_label.text = "LEFT / RIGHT to steer, GAS to go, BRAKE to stop"
        minimap.player_pos = active_vehicle.global_position
        minimap.player_yaw = active_vehicle.rotation.y
        var blips: Array = []
        for v in vehicles:
            if v != active_vehicle:
                blips.append({"pos": v.global_position, "color": Color(1.0, 0.85, 0.2)})
        minimap.blips = blips
        minimap.queue_redraw()
        return

    if controls.action_pressed:
        controls.action_pressed = false
        _handle_walk_action()
        if state == "drive" or state == "shop":
            return
    controls.set_mode("walk")
    player.input_move = controls.move
    player.input_run = controls.run_pressed
    _update_prompts()
    _update_camera(delta)
    cash_label.text = "Cash: %d SDG" % cash
    speed_label.text = ""
    if time_alive < 10.0 and state == "walk":
        hint_label.text = "اليسار: مشي - RUN: جري - امش جنب عربية واضغط ENTER"
    else:
        hint_label.text = ""
    minimap.player_pos = player.global_position
    minimap.player_yaw = player.rotation.y
    minimap.queue_redraw()


func _update_prompts() -> void:
    near_interactable = _find_near_interactable()
    for it in interactables:
        var n: Label3D = it["node"]
        n.visible = (it == near_interactable)
    if state == "walk":
        near_vehicle = _find_near_vehicle()
    else:
        near_vehicle = null
    for v in vehicles:
        if v.prompt_label != null:
            v.prompt_label.visible = (v == near_vehicle) and near_interactable == null
    if near_interactable != null:
        controls.show_action = true
        controls.action_label = str(near_interactable["label"])
    elif near_vehicle != null:
        controls.show_action = true
        controls.action_label = "ENTER"
    else:
        controls.show_action = false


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
        if near_vehicle == null or state != "walk":
            return
        active_vehicle = near_vehicle
        near_vehicle = null
        active_vehicle.occupied = true
        state = "drive"
        player.input_move = Vector2.ZERO
        player.input_run = false
        player.velocity = Vector3.ZERO
        player.visible = false
        player.set_physics_process(false)
        controls.set_mode("drive")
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
        state = "walk"
        controls.set_mode("walk")
        _snap_camera()


func _update_menu_camera(delta: float) -> void:
    var target := Vector3(-2.0, 1.7, 14.0)
    var k := 1.0 - exp(-4.0 * delta)
    camera_rig.global_position = camera_rig.global_position.lerp(target, k)
    camera_rig.rotation.y += 0.12 * delta
    var s_k := 1.0 - exp(-2.0 * delta)
    spring.spring_length = lerpf(spring.spring_length, 7.5, s_k)
    spring.rotation_degrees.x = lerpf(spring.rotation_degrees.x, -12.0, s_k)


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
