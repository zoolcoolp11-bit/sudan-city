extends Control
# Small minimap drawn in code: roads, buildings, vehicles and the player.

var half: float = 50.0
var roads: Array = []       # Rect2 in world XZ (x, z, w, d)
var buildings: Array = []   # Rect2 in world XZ
var player_pos := Vector3.ZERO
var player_yaw: float = 0.0
var blips: Array = []       # [{ "pos": Vector3, "color": Color }]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _to_map(p: Vector3) -> Vector2:
	var u := (p.x + half) / (half * 2.0)
	var v := (p.z + half) / (half * 2.0)
	return Vector2(u * size.x, v * size.y)


func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.07, 0.8))
	var sx := size.x / (half * 2.0)
	var sz := size.y / (half * 2.0)
	for r in roads:
		var rr: Rect2 = r
		draw_rect(Rect2(Vector2((rr.position.x + half) * sx, (rr.position.y + half) * sz), Vector2(rr.size.x * sx, rr.size.y * sz)), Color(0.46, 0.43, 0.38, 0.95))
	for b in buildings:
		var br: Rect2 = b
		draw_rect(Rect2(Vector2((br.position.x + half) * sx, (br.position.y + half) * sz), Vector2(br.size.x * sx, br.size.y * sz)), Color(0.8, 0.56, 0.33, 0.95))
	for bl in blips:
		var bp: Vector2 = _to_map(bl["pos"])
		var bc: Color = bl["color"]
		draw_circle(bp, 4.5, bc)
	var pp := _to_map(player_pos)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
	draw_line(pp, pp + fwd * 14.0, Color(1, 1, 1, 0.95), 3.0)
	draw_circle(pp, 5.0, Color(0.2, 0.9, 1.0, 1.0))
	draw_rect(Rect2(Vector2(1.5, 1.5), size - Vector2(3.0, 3.0)), Color(0.95, 0.8, 0.35, 0.9), false, 3.0)
	draw_string(font, Vector2(8.0, size.y - 8.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.75))
