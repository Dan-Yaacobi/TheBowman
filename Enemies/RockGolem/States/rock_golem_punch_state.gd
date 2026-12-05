class_name RockGolemPunchState extends EnemyState
## Plants its feet and punches. The Punch animation switches the fist's hurtbox on
## only during the impact frames, so the wind-up is a fair warning.

@export var idle_state: EnemyState
@export var animation_name: StringName = &"Punch"

var golem: RockGolem
var _finished: bool = false
var _time: float = 0.0


func init() -> void:
	golem = enemy as RockGolem
	golem.animation_player.animation_finished.connect(_on_animation_player_animation_finished)


func Enter() -> void:
	_finished = false
	_time = 0.0
	golem.move_x = 0.0
	golem.face_the_player()
	golem.update_animation(animation_name)


func Exit() -> void:
	golem.move_x = 0.0
	# In case the punch was cut short (stun, capture) while the fist was live
	golem.punch_hurt_box.set_deferred("monitoring", false)
	golem.punch_cooldown_left = golem.golem_data.punch_cooldown


func Physics(delta: float) -> EnemyState:
	if _finished:
		return idle_state
	_time += delta
	golem.move_x = _lunge_speed()
	return null


## Slides forward (never back, never turning) toward the spot beside the player during
## the lunge window, staying on its island.
func _lunge_speed() -> float:
	var data: RockGolemData = golem.golem_data
	if _time < data.punch_lunge_start or _time > data.punch_lunge_end \
			or golem.current_island == null or not golem.is_on_floor():
		return 0.0
	# Player slipped behind it: commit to the punch where it stands
	if (PlayerManager.player.global_position.x - golem.global_position.x) * golem.facing_sign() <= 0.0:
		return 0.0
	var step: float = (golem.get_punch_spot_x(golem.current_island) - golem.global_position.x) * golem.facing_sign()
	if step <= 1.0:
		return 0.0
	return golem.facing_sign() * data.punch_lunge_speed


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == animation_name:
		_finished = true
