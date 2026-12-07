class_name EvilBird extends Enemy

@onready var fly_to_roost_state: BirdFlyToRoostState = $EnemyStateMachine/FlyToRoost

func extra_ready_functions() -> void:
	animation_player = $Sprite2D/AnimationPlayer
	state_machine.Initialize(self)
	
## Faster than this is a bug (a runaway knockback or speed stat), not movement.
const MAX_SANE_SPEED: float = 5000.0

var _bad_motion_reported: bool = false

func _physics_process(_delta: float) -> void:
	# move_and_slide normalizes internally; a non-finite or overflowing motion spams warnings
	# every frame, so skip the step and report the cause once.
	var bad_velocity: bool = not velocity.is_finite() or velocity.length() > MAX_SANE_SPEED
	if bad_velocity or not global_transform.is_finite():
		if not _bad_motion_reported:
			_bad_motion_reported = true
			push_error("EvilBird %s bad motion in state %s | velocity %s | knockback %s | move_speed %s | transform %s" % [
				name, state_machine.curr_state.name, velocity, knockback_velocity,
				stats.move_speed.value() if stats else -1.0, global_transform])
		velocity = Vector2.ZERO
		knockback_velocity = Vector2.ZERO
		if not global_transform.is_finite():
			return
	move_and_slide()

func fly_to_roost(_position: Vector2) -> void:
	fly_to_roost_state.roost_target = _position
	state_machine.ChangeState(fly_to_roost_state)
	pass

func bullet_set_up() -> Node2D:
	if stats.bullet != null:
		var new_bullet: EnemyBullet = stats.bullet.instantiate()
		tag_attack(new_bullet)
		new_bullet.global_position = global_position
		new_bullet.scale *= 0.7
		new_bullet.data.damage = stats.touch_damage
		new_bullet.data.knockback = stats.knockback
		new_bullet.set_texture(stats.bullet_sprite)
		return new_bullet
	return null
