extends CharacterBody3D
# Arcade car / rickshaw. Entered and exited by game.gd.

var input_steer: float = 0.0
var input_gas: bool = false
var input_brake: bool = false
var occupied: bool = false
var vehicle_title: String = "Taxi"
var max_speed: float = 15.0
var reverse_speed: float = 5.0
var accel: float = 7.0
var brake_power: float = 16.0
var drag: float = 3.0
var turn_rate: float = 1.6
var speed: float = 0.0
var gravity: float = 20.0
var engine_player: AudioStreamPlayer
var prompt_label: Label3D


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5

	if occupied:
		if input_gas:
			speed = move_toward(speed, max_speed, accel * delta)
		elif input_brake:
			if speed > 0.2:
				speed = move_toward(speed, 0.0, brake_power * delta)
			else:
				speed = move_toward(speed, -reverse_speed, accel * delta)
		else:
			speed = move_toward(speed, 0.0, drag * delta)
		if absf(input_steer) > 0.05:
			var grip := clampf(absf(speed) / 5.0, 0.0, 1.0)
			var dir_sign := 1.0 if speed >= 0.0 else -1.0
			rotation.y -= input_steer * turn_rate * grip * dir_sign * delta
	else:
		speed = move_toward(speed, 0.0, brake_power * delta)

	var fwd := -global_transform.basis.z
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	move_and_slide()

	if engine_player != null:
		var ratio := clampf(absf(speed) / max_speed, 0.0, 1.0)
		engine_player.pitch_scale = 0.75 + ratio * 1.4
		var target_db := -9.0 if occupied else -28.0
		engine_player.volume_db = lerpf(engine_player.volume_db, target_db, clampf(delta * 4.0, 0.0, 1.0))
