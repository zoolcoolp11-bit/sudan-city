extends CharacterBody3D
# Third-person walker. Input comes from the on-screen joystick via game.gd.

var input_move := Vector2.ZERO
var input_run := false
var walk_speed: float = 4.4
var run_speed: float = 8.0
var turn_speed: float = 2.7
var gravity: float = 18.0
var step_timer: float = 0.0
var footstep_player: AudioStreamPlayer


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5
	rotation.y -= input_move.x * turn_speed * delta
	var fwd := -input_move.y
	var spd := run_speed if input_run else walk_speed
	if fwd < 0.0:
		spd *= 0.55
	var dir := -global_transform.basis.z
	velocity.x = dir.x * fwd * spd
	velocity.z = dir.z * fwd * spd
	move_and_slide()
	var moving := absf(fwd) > 0.15 and is_on_floor()
	if moving:
		step_timer -= delta * (1.5 if input_run else 1.0)
		if step_timer <= 0.0:
			step_timer = 0.5
			if footstep_player != null:
				footstep_player.play()
	else:
		step_timer = 0.0
