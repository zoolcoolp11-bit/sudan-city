extends Node3D
# Simple wandering NPC: walks back and forth along a list of waypoints.

var waypoints: Array = []
var wp_index: int = 0
var direction: int = 1
var speed: float = 1.25
var wait_time: float = 0.0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


func _process(delta: float) -> void:
	if waypoints.is_empty():
		return
	if wait_time > 0.0:
		wait_time -= delta
		return
	var target: Vector3 = waypoints[wp_index]
	var to := target - global_position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.35:
		wp_index = posmod(wp_index + direction, waypoints.size())
		if rng.randf() < 0.3:
			wait_time = rng.randf_range(0.8, 2.5)
		return
	var dir := to / dist
	global_position += dir * speed * delta
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-7.0 * delta))
